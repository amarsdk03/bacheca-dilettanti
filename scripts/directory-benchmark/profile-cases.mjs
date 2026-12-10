import assert from "node:assert/strict";
import {publicContactProjection} from "../../packages/announcements/src/features/annunci/public-contact-text.ts";
import {isLinkAnnuncioValid} from "../../packages/announcements/src/features/pubblica-annuncio/types/announcementExtras.ts";

export async function checkProfileCases(db, loadSql, loadLegacy, fixture) {
	await db.exec("reset role");
	await db.exec(fixture);
	await db.exec("set role service_role");
	const {parseProfileDirectoryQuery:parse} = loadSql("profili/profile-directory-model");
	const sql = loadSql("profili/server/queries").getProfileDirectory;
	const legacy = loadLegacy("profili/server/queries").getProfileDirectory;
	const {PLAYER_NATIONALITIES} = loadLegacy("profilo/player-nationalities");
	const {TEAM_CATEGORY_OPTIONS} = loadLegacy("profilo/team-category-catalog");
	const {currentCategoryLabel} = loadLegacy("profilo/current-team");
	const {CATEGORIE_CALCIO_GROUPS, OTHER_CATEGORY_GROUPS} = loadLegacy("pubblica-annuncio/types/category-catalog");
	const {rows: labels} = await db.query("select kind,source,label from private.profile_directory_labels_v1");
	const labelsFor = kind => new Map(labels.filter(row => row.kind === kind).map(row => [row.source,row.label]));
	assert.deepEqual(labelsFor("country"), new Map(PLAYER_NATIONALITIES.map(({code,label}) => [code,label])));
	assert.deepEqual(labelsFor("team"), new Map(TEAM_CATEGORY_OPTIONS.map(({value,label}) => [value,label])));
	const categories = [...CATEGORIE_CALCIO_GROUPS, ...OTHER_CATEGORY_GROUPS].flatMap(({gruppo,opzioni}) =>
		opzioni.flatMap(value => [value, gruppo + "::" + value]));
	const {rows: categoryFacts} = await db.query(`select source, private.pdir_content_v1('squadra',
		jsonb_build_object('categoria_attuale',source),'[]','2026-12-01') #>> '{factValues,category}' label
		from unnest($1::text[]) source`, [[...new Set([...categories, ...labelsFor("category").keys(),
			"Calcio 11 (Femminile)::Serie A Femminile", "Calcio 7 (Maschile)::Open A", "Squadra storica"])]]);
	for (const {source,label} of categoryFacts) assert.equal(label,currentCategoryLabel(source),source);
	for (const [q,total,filters] of [
		["caffe_%",2],["identità riservata",0],["statoassente",0],["istanzaerrata",0],
		["storica",1,{type:"arbitro",regione:"Lazio"}],["élite Verona",1],["giudice gara",1],
		["torneo [recapito privato]",1,{type:"torneo-evento"}],["segreteria [recapito",1],
		["example.test",0,{type:"arbitro"}],["393331234567",0],["calcio 7",1,{type:"torneo-evento"}],
		["a\0b",0],["a".repeat(99)+"🌍",0],
		["porta brasile difensore centrale",1,{type:"giocatore",tipologia:"Calcio a 11",disponibilita:"svincolato"}],
	]) {
		const query = {...parse({q,...filters,page:"999"}),sortSeed:"🌍è"};
		const actual = await sql(query);
		assert.equal(actual.error,false,q);
		assert.deepEqual(actual,await legacy(query),q);
		assert.equal(actual.total,total,q);
		if (q === "caffe_%") assert.deepEqual(actual.profiles.map(p => p.id),[
			"b1500000-0000-4000-8000-0000416f463a","b1500000-0000-4000-8000-0000971554d2",
		]);
	}
	const {directoryHash} = loadLegacy("profili/profile-directory-ranking");
	const ids = ["b1500000-0000-4000-8000-0000416f463a","b1500000-0000-4000-8000-0000971554d2"];
	for (const seed of ["🌍è","e\u0301","a".repeat(32)]) {
		const {rows} = await db.query("select private.pdir_hash_v1($1,id,'squadra') h from unnest($2::uuid[]) id",[directoryHash(seed),ids]);
		assert.deepEqual(rows.map(row => Number(row.h)),ids.map(id => directoryHash(seed+":"+id+":squadra")));
		if (seed === "🌍è") assert.equal(rows[0].h,rows[1].h);
	}
	assert.equal(parse({seed:"🌍è"}).sortSeed,null);

	const scopedActivity = {...parse({q:"Graduatoria B15"}), sortSeed:"attivita"};
	for (const firstType of ["arbitro", "torneo-evento"]) {
		if (firstType === "torneo-evento") {
			await db.exec("reset role");
			await db.exec(`update private.profile_activity set last_activity='2026-04-01'
				where profile_id='b1300000-0000-4000-8000-000000000002' and profile_type='torneo-evento'`);
			await db.exec("set role service_role");
		}
		const result = await sql(scopedActivity);
		assert.deepEqual(result,await legacy(scopedActivity));
		assert.equal(result.total,2);
		assert.equal(result.profiles[0].type,firstType);
		assert.equal(result.profiles[0].id,result.profiles[1].id);
	}

	const samples = ["test@esempio.it","I contatti: Élite@esempio.it e 333 123 4567.", "sms:+393331234567",
		"/immagine?data=2026-03-14","/risorsa?to=mail%2540example.test","/malformata?x=%C3%28",
		"richiesta https://example.test/wa%252Eme%252F123?x e data 2026-11-01",
		"https://wa.me/gruppo","b1500000-0000-4000-8000-0000416f463a","2026-11-01T10:00:00Z",
		"ref 2026-11-01 +39 3331234567","esito 123-456-7890","⛳ partita"];
	const {rows:safe} = await db.query("select raw,private.pdir_public_text_v1(raw) safe from unnest($1::text[]) raw",[samples]);
	for (const row of safe) assert.equal(row.safe,publicContactProjection(row.raw),row.raw);
	const delegated = ["http://0x7f.1", "http://127.0.0.999", "http://[::1]:8080/x", "http://bad host",
		"https://%65xample.test", "https://xn--", "https://xn--bcher-kva.example", "https://bücher.example"];
	const urls = ["", "ftp://example.test", "https://", "https://port:99999", "http:example.test", "https://example.test/è",
		"https://user:pass@example.test", "https://example.test/"+"🌍".repeat(1020), ...delegated];
	const {rows:links} = await db.query("select raw, private.pdir_highlight_v1(raw) ok from unnest($1::text[]) raw",[urls]);
	for (const row of links) {
		const expected = delegated.includes(row.raw) ? null : Boolean(row.raw.trim()) && isLinkAnnuncioValid(row.raw);
		assert.equal(row.ok,expected,row.raw);
	}

	const {createProfileDrafts,createProfileLocations} = loadLegacy("profilo/profile-model");
	const {getProfileCompletion} = loadLegacy("profilo/profile-completion");
	const {rows:scores} = await db.query(`select c.kind,c.detail,c.profile_id,loc.places,v.video,
		private.pdir_score_v1(c.kind,c.detail,loc.places is not null,v.video,'2026-12-01',exists(select from
		  private.profile_directory_labels_v1 l where (l.kind,l.source)=
		  (case c.kind when 'giocatore' then 'country' when 'squadra' then 'team' end,
		   case c.kind when 'giocatore' then c.detail->>'nazionalita' else c.detail->>'categoria_attuale' end))) score
		from private.pdir_children_v1 c left join lateral (select json_agg(json_build_object('regione',regione,'citta',citta)) places
			from public.localita_profilo where uuid_profilo=c.profile_id and sottoprofilo=c.kind
			and (id_sottoprofilo=c.child_id or id_sottoprofilo is null)) loc on true
		left join lateral (select link_media video from public.media_profilo where uuid_profilo=c.profile_id
			and formato_media='video_highlights' order by id desc limit 1) v on true`);
	for (const row of scores) {
		const drafts=createProfileDrafts(), locations=createProfileLocations();
		Object.assign(drafts[row.kind],row.detail);
		locations[row.kind]=row.places ?? [];
		if (row.kind==="giocatore") {
			drafts.giocatore.video_highlights=row.video ?? "";
			if (["svincolato","disponibile-subito"].includes(drafts.giocatore.disponibilita)) drafts.giocatore.categoria_attuale="";
		}
		assert.equal(row.score,getProfileCompletion(row.kind,drafts,locations,{includePrivateContacts:false}).percentage,row.profile_id+":"+row.kind);
	}
	const {rows:[wire]} = await db.query(`select public.profile_directory_v1(array['arbitro','squadra'], '{}','{}','{}',1,0,'2026-12-01') page`);
	assert.doesNotMatch(JSON.stringify(wire.page),/Identità riservata|prova@example|giorno_nascita|mese_nascita|anno_nascita|content_hash|qualifiche_licenze|email_utente/iu);

	// When the newest link needs the Web URL parser, compare every card on
	// the first and last player pages for valid and invalid IDNA hosts.
	for (const url of ["https://bücher.example", "https://xn--"]) {
		await db.exec("reset role");
		await db.query(`update public.media_profilo set link_media=$1 where id=(select max(id) from public.media_profilo
			where uuid_profilo='b1300000-0000-4000-8000-000000000005' and formato_media='video_highlights')`,[url]);
		await db.exec("set role service_role");
		const {rows:[result]} = await db.query("select public.profile_directory_v1(array['giocatore'],'{}','{}','{}',1,0,'2026-12-01') page");
		assert.deepEqual(result.page,{useLegacy:true});
		for (const page of ["1","999"]) {
			const query = {...parse({type:"giocatore",page}),sortSeed:"idna"};
			const expected = await legacy(query);
			assert.equal(expected.error,false);
			assert.deepEqual(await sql(query),expected);
		}
	}
}
