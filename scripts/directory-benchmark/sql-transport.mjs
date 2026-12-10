import assert from "node:assert/strict";

const relations = {
	annuncio: {
		key: "uuid_annuncio",
		tables: "annuncio_giocatore annuncio_squadra_cerca_giocatore annuncio_squadra_cerca_staff annuncio_squadra_cerca_partita annuncio_squadra_cerca_sponsor annuncio_staff_sportivo annuncio_arbitro annuncio_torneo_evento annuncio_campo_impianto annuncio_servizi_consulenze annuncio_creator localita_annuncio",
	},
	profilo: {
		key: "uuid_profilo",
		tables: "profile_type_state profilo_giocatore profilo_squadra profilo_staff_sportivo profilo_servizi_consulenze profilo_arbitro profilo_creator profilo_torneo_evento profilo_campi_impianti localita_profilo",
	},
};
const tables = new Set(["annuncio", "profilo", "profilo_giocatore", "profilo_squadra", "localita_profilo", "media_profilo"]);

function identifier(value) {
	assert.match(value, /^[a-z][a-z_0-9]*$/u);
	return `"${value}"`;
}

function relationKey(parent, name) {
	assert(relations[parent]?.tables.split(" ").includes(name), `Unsupported relation ${parent}.${name}`);
	return name === "profile_type_state" ? "profile_id" : relations[parent].key;
}

function fields(columns, alias, parent) {
	const tokens = columns.replace(/\s/gu, "").match(/[a-z_0-9]+(?:\([a-z_0-9,]+\))?/gu) ?? [];
	assert.equal(tokens.join(","), columns.replace(/\s/gu, ""));
	return tokens.flatMap(token => {
		const [name, nested] = token.replace(/\)$/u, "").split("(");
		const column = identifier(name);
		if (!nested) return [`'${name}', ${alias}.${column}`];
		const nestedFields = fields(nested, "child", name);
		const key = identifier(relationKey(parent, name));
		const nestedObject = `json_build_object(${nestedFields})`;
		// Detail tables have uuid_annuncio as primary key. PostgREST embeds them as objects.
		const projection = parent === "annuncio" && name !== "localita_annuncio"
			? nestedObject : `coalesce(json_agg(${nestedObject}), '[]')`;
		return [`'${name}', (select ${projection} from public.${column} child
			where child.${key} = ${alias}.uuid)`];
	}).join(", ");
}

// Translate only the operations used by these readers. New operations fail the benchmark.
export function directorySqlTransport(db) {
	const samples = [];
	const statements = new Map();
	const failures = [];

	async function respond(source, statement, params, count = null) {
		try {
			const {rows: [row]} = await db.query(statement, params);
			const data = JSON.parse(row.payload);
			const rows = Array.isArray(data) ? data.length
				: data.useLegacy === true ? 0 : data.rows.length + Object.keys(data.regionCounts).length;
			samples.push({source, rows, bytes: Buffer.byteLength(row.payload), dbMs: row.db_ms});
			transport.observe?.();
			return {data, count: count ? row.total : null, error: null};
		} catch (error) {
			failures.push(error);
			throw error;
		}
	}

	function timed(source, query, params, total) {
		const statement = `with started as materialized (select clock_timestamp() as at),
			reply as materialized (${query})
			select reply.*, 1000 * extract(epoch from clock_timestamp() - started.at)::float8 as db_ms
			from started cross join reply`;
		const key = source.endsWith("_directory_v1") ? query + JSON.stringify(params) : query;
		statements.set(key, {query,params});
		return respond(source, statement, params, total);
	}

	class Query {
		constructor(table) {
			assert(tables.has(table), `Unsupported table ${table}`);
			this.table = table;
			this.params = [];
			this.conditions = [];
			this.orders = [];
			this.offset = 0;
			this.limitRows = 1000;
		}
		arg(value) {
			return `$${this.params.push(value)}`;
		}
		select(columns, options) {
			this.projection = fields(columns, "r", this.table);
			assert(!options || (options.count === "exact" && !options.head));
			this.exact = options?.count === "exact";
			return this;
		}
		eq(column, value) {
			this.conditions.push(`r.${identifier(column)} = ${this.arg(value)}`);
			return this;
		}
		in(column, values) {
			this.conditions.push(`r.${identifier(column)} = any(${this.arg(values)})`);
			return this;
		}
		is(column, value) {
			assert.equal(value, null);
			this.conditions.push(`r.${identifier(column)} is null`);
			return this;
		}
		not(column, op, value) {
			assert.equal(op, "is");
			assert.equal(value, null);
			this.conditions.push(`r.${identifier(column)} is not null`);
			return this;
		}
		or(expression) {
			assert.equal(expression, "tipologia_annuncio.neq.annuncio_servizi_consulenze,localita_annuncio.not.is.null");
			this.conditions.push(`(r.tipologia_annuncio <> 'annuncio_servizi_consulenze' or exists
				(select from public.localita_annuncio l where l.uuid_annuncio = r.uuid))`);
			return this;
		}
		order(column, {ascending = true, nullsFirst} = {}) {
			this.orders.push(`r.${identifier(column)} ${ascending ? "asc" : "desc"} nulls ${nullsFirst ? "first" : "last"}`);
			return this;
		}
		limit(value) {
			this.limitRows = value;
			return this;
		}
		range(from, to) {
			this.offset = from;
			return this.limit(to - from + 1);
		}
		then(resolve, reject) {
			const filters = this.conditions.length ? "where " + this.conditions.join(" and ") : "";
			const source = `public.${identifier(this.table)} r cross join started ${filters}`;
			const order = this.orders.length ? "order by " + this.orders.join(", ") : "";
			const query = `select coalesce(json_agg(row_data), '[]')::text as payload
				${this.exact ? `, (select count(*)::int from ${source}) as total` : ""}
				from (select json_build_object(${this.projection}) as row_data from ${source}
					${order} limit ${this.arg(this.limitRows)} offset ${this.arg(this.offset)}) page`;
			return timed(this.table, query, this.params, this.exact).then(resolve, reject);
		}
	}

	const client = {
		from: table => new Query(table),
		rpc(name, args) {
			if (name === "profile_directory_v1") {
				return timed(name,`select public.profile_directory_v1($1,$2,$3,$4,$5,$6,$7)::text payload from started`,
					[args.p_types,args.p_tokens,JSON.stringify(args.p_filters),args.p_regions,args.p_page,args.p_seed,args.p_today]);
			}
			if (name === "announcement_directory_v1") {
				return timed(name, `select public.announcement_directory_v1($1,$2,$3,$4,$5,$6,$7)::text payload from started`,
					[args.p_types,args.p_tokens,JSON.stringify(args.p_filters),args.p_regions,args.p_page,args.p_last_year,JSON.stringify(args.p_labels)]);
			}
			assert.equal(name, "get_profile_activity_v1");
			return timed(name, `select coalesce(json_agg(a), '[]')::text as payload
				from started cross join lateral public.get_profile_activity_v1($1::uuid[]) a`, [args.p_ids]);
		},
	};
	const transport = {
		client, samples, failures,
		async explain() {
			const plans = [];
			for (const {query, params} of statements.values()) {
				const {rows} = await db.query(`explain (analyze, buffers, format json)
					with started as materialized (select clock_timestamp()) ${query}`, params);
				plans.push({sql: query, plan: rows[0]["QUERY PLAN"][0]});
				const name = query.match(/public\.(announcement_directory_v1|profile_directory_v1)\(/)?.[1];
				if (name) {
					const types = ["text[]","text[]","jsonb","text[]",...(name === "profile_directory_v1" ? ["integer","bigint","date"] : ["bigint","integer","jsonb"])];
					const {rows:[fn]} = await db.query("select prosrc,proargnames from pg_proc where oid=$1::regprocedure",
						[`public.${name}(${types.join(",")})`]);
					const body = fn.proargnames.reduce((sql, arg, i) =>
						sql.replaceAll(new RegExp(`\\b${arg}\\b`, "gu"),() => `($${i+1}::${types[i]})`),fn.prosrc);
					const internal = await db.query(`explain (analyze, buffers, format json) ${body}`, params);
					plans.push({sql: name+" body", plan: internal.rows[0]["QUERY PLAN"][0]});
				}
			}
			return plans;
		},
	};
	return transport;
}
