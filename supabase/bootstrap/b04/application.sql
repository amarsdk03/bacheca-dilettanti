-- B04 / 20261116194901. Schema-only snapshot. Disposable database only.
SET search_path = '';
SET check_function_bodies = false;
SET default_tablespace = '';
SET default_table_access_method = heap;

-- SCHEMA: -.private
CREATE SCHEMA private;


ALTER SCHEMA private OWNER TO postgres;

-- FUNCTION: private.active_subprofile_instance_v1(uuid, text)
CREATE FUNCTION private.active_subprofile_instance_v1(p_profile uuid, p_type text) RETURNS bigint
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
  select id from (
    select id,'giocatore' t,uuid_profilo from public.profilo_giocatore union all
    select id,'squadra',uuid_profilo from public.profilo_squadra union all
    select id,'staff-sportivo',uuid_profilo from public.profilo_staff_sportivo union all
    select id,'arbitro',uuid_profilo from public.profilo_arbitro union all
    select id,'torneo-evento',uuid_profilo from public.profilo_torneo_evento union all
    select id,'campi-impianti-sportivi',uuid_profilo from public.profilo_campi_impianti union all
    select id,'servizi-consulenze',uuid_profilo from public.profilo_servizi_consulenze union all
    select id,'creators',uuid_profilo from public.profilo_creator
  ) p where p.uuid_profilo=p_profile and p.t=p_type;
$$;


ALTER FUNCTION private.active_subprofile_instance_v1(p_profile uuid, p_type text) OWNER TO postgres;

-- FUNCTION: private.admin_announcement_author_v1(uuid, text)
CREATE FUNCTION private.admin_announcement_author_v1(p_id uuid, p_type text) RETURNS jsonb
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
  select pg_catalog.jsonb_build_object('profileId',p_id,'userId',p.uuid_utente,
    'displayName',coalesce(nullif(pg_catalog.btrim(display.name),''),'Profilo non disponibile'),
    'anonymous',display.anonymous,'available',nullif(pg_catalog.btrim(display.name),'') is not null)
  from (values(1)) seed(n)
  left join public.profilo p on p.uuid=p_id and p.nascosto is false
  left join lateral (
    select names.name,names.anonymous from (
      select g.id,case when g.nominativo_anonimo is true then 'Giocatore' when g.nominativo_anonimo is false then pg_catalog.btrim(pg_catalog.concat_ws(' ',g.nome,g.cognome)) end as name,g.nominativo_anonimo as anonymous
        from public.profilo_giocatore g where g.uuid_profilo=p.uuid and g.nascosto is false and p_type collate "C"='annuncio_giocatore'
      union all
      select s.id,case when s.nominativo_anonimo is true then 'Squadra' when s.nominativo_anonimo is false then s.nome_societa end,s.nominativo_anonimo
        from public.profilo_squadra s where s.uuid_profilo=p.uuid and s.nascosto is false and p_type collate "C" in ('annuncio_squadra_cerca_giocatore','annuncio_squadra_cerca_staff','annuncio_squadra_cerca_partita','annuncio_squadra_cerca_sponsor')
      union all
      select s.id,case when s.nominativo_anonimo is true then 'Staff sportivo' when s.nominativo_anonimo is false then pg_catalog.btrim(pg_catalog.concat_ws(' ',s.nome,s.cognome)) end,s.nominativo_anonimo
        from public.profilo_staff_sportivo s where s.uuid_profilo=p.uuid and s.nascosto is false and p_type collate "C"='annuncio_staff_sportivo'
      union all
      select r.id,case when r.nominativo_anonimo is true then 'Arbitro' when r.nominativo_anonimo is false then pg_catalog.btrim(pg_catalog.concat_ws(' ',r.nome,r.cognome)) end,r.nominativo_anonimo
        from public.profilo_arbitro r where r.uuid_profilo=p.uuid and r.nascosto is false and p_type collate "C"='annuncio_arbitro'
      union all
      select s.id,s.nome,false from public.profilo_servizi_consulenze s where s.uuid_profilo=p.uuid and s.nascosto is false and p_type collate "C"='annuncio_servizi_consulenze'
      union all
      select c.id,c.nome_creator,false from public.profilo_creator c where c.uuid_profilo=p.uuid and c.nascosto is false and p_type collate "C"='annuncio_creators'
      union all
      select e.id,e.nome_organizzazione,false from public.profilo_torneo_evento e where e.uuid_profilo=p.uuid and e.nascosto is false and p_type collate "C"='annuncio_torneo_evento'
      union all
      select c.id,c.nome_organizzazione,false from public.profilo_campi_impianti c where c.uuid_profilo=p.uuid and c.nascosto is false and p_type collate "C"='annuncio_campo_impianto'
    ) names order by names.id limit 1
  ) display on true;
$$;


ALTER FUNCTION private.admin_announcement_author_v1(p_id uuid, p_type text) OWNER TO postgres;

-- FUNCTION: private.admin_announcement_detail_spec_v1(text)
CREATE FUNCTION private.admin_announcement_detail_spec_v1(p_type text) RETURNS jsonb
    LANGUAGE sql IMMUTABLE
    SET search_path TO ''
    AS $$
  select case p_type collate "C"
    when 'annuncio_giocatore' then '{"tipologie_sport":"strings","ruoli_principali":"strings","ruoli_secondari":"strings","categorie_ricercate":"strings","descrizione_aggiuntiva":"text"}'::jsonb
    when 'annuncio_squadra_cerca_giocatore' then '{"gruppo_squadra":"text","tipologie_sport":"strings","ruoli_principali":"strings","ruoli_secondari":"strings","annata_da":"number","annata_a":"number","annate_ricercate":"strings","stagione":"text","descrizione_aggiuntiva":"text"}'::jsonb
    when 'annuncio_squadra_cerca_staff' then '{"figura_ricercata":"text","figure_ricercate":"strings","settore":"text","compenso_mensile":"number","requisiti":"text","stagione":"text","periodo_dal":"text","periodo_al":"text","descrizione_aggiuntiva":"text"}'::jsonb
    when 'annuncio_squadra_cerca_partita' then '{"gruppo_squadra":"text","categorie_avversario":"strings","disponibilita_trasferta":"text","periodo_dal":"text","periodo_al":"text","orario_dalle":"text","orario_alle":"text","descrizione_aggiuntiva":"text"}'::jsonb
    when 'annuncio_squadra_cerca_sponsor' then '{"categoria_settore":"text","supporto_cercato":"text","offerta_fornita":"text","descrizione_aggiuntiva":"text"}'::jsonb
    when 'annuncio_staff_sportivo' then '{"figure_professionali":"strings","tipologie_sport":"strings","categorie_ricercate":"strings","disponibilita_occupazione":"text","disponibilita_spostamento":"text","disponibile_remoto":"boolean","descrizione_aggiuntiva":"text","lista_esperienze":"history","qualifiche_licenze":"history"}'::jsonb
    when 'annuncio_arbitro' then '{"tipologie_sport":"strings","categorie_ricercate":"strings","disponibilita_occupazione":"text","disponibilita_spostamento":"text","automunito":"text","descrizione_aggiuntiva":"text","lista_esperienze":"history","qualifiche_licenze":"history"}'::jsonb
    when 'annuncio_torneo_evento' then '{"nome_evento":"text","modalita_iscrizione":"text","annate_ammesse_da":"text","annate_ammesse_a":"text","numero_squadre":"number","costo_partecipazione":"number","tipo_partecipazione":"text","tipologie_sport":"strings","lista_premi_trofei":"prizes","descrizione_aggiuntiva":"text"}'::jsonb
    when 'annuncio_campo_impianto' then '{"tipologie_sport":"strings","orari":"schedule","costo_partenza":"number","servizi_inclusi":"text","indirizzo":"text","descrizione_aggiuntiva":"text"}'::jsonb
    when 'annuncio_servizi_consulenze' then '{"figura_professionale":"strings","specializzazione":"text","presentazione_servizi":"text","tipologie_sport":"strings","automunito":"text","lista_esperienze":"history","qualifiche_licenze":"history","descrizione_aggiuntiva":"text"}'::jsonb
    when 'annuncio_creators' then '{"titolo_post":"text","descrizione_post":"text","contenuto_post":"text","descrizione_aggiuntiva":"text"}'::jsonb
  end;
$$;


ALTER FUNCTION private.admin_announcement_detail_spec_v1(p_type text) OWNER TO postgres;

-- FUNCTION: private.admin_announcement_display_title_v1(text, text, jsonb)
CREATE FUNCTION private.admin_announcement_display_title_v1(p_type text, p_title text, p_detail jsonb) RETURNS text
    LANGUAGE plpgsql IMMUTABLE
    SET search_path TO ''
    AS $$
declare custom_title text; primary_roles text[]; specific_roles text[]; figures text[]; role text;
begin
  custom_title:=private.admin_announcement_title_text_v1(p_title,50);
  if custom_title is not null then return custom_title; end if;
  case p_type
    when 'annuncio_giocatore', 'annuncio_staff_sportivo', 'annuncio_arbitro' then return 'Ricerca opportunità';
    when 'annuncio_squadra_cerca_giocatore' then
      primary_roles:=private.admin_announcement_title_values_v1(p_detail->'ruoli_principali','primary');
      specific_roles:=private.admin_announcement_title_values_v1(p_detail->'ruoli_secondari','specific');
      if cardinality(primary_roles)=1 and cardinality(specific_roles)=1 then role:=specific_roles[1];
      elsif cardinality(primary_roles)+cardinality(specific_roles)=1 then role:=coalesce(primary_roles[1],specific_roles[1]); end if;
      return case when role is not null then 'Ricerca '||role else 'Ricerca giocatori' end;
    when 'annuncio_squadra_cerca_staff' then
      figures:=private.admin_announcement_title_values_v1(p_detail->'figure_ricercate','figure');
      return case when cardinality(figures)=1 then 'Ricerca '||figures[1] else 'Ricerca staff sportivo' end;
    when 'annuncio_squadra_cerca_partita' then return 'Ricerca partite/amichevoli';
    when 'annuncio_squadra_cerca_sponsor' then return 'Ricerca sponsor';
    when 'annuncio_torneo_evento' then return coalesce(private.admin_announcement_title_text_v1(p_detail->>'nome_evento',160),'Ricerca opportunità');
    when 'annuncio_campo_impianto' then return 'CAMPO DISPONIBILE';
    when 'annuncio_servizi_consulenze' then
      figures:=private.admin_announcement_title_values_v1(p_detail->'figura_professionale','plain');
      return case when cardinality(figures)>0 then 'Servizi di '||figures[1] else 'Servizi e professionisti' end;
    when 'annuncio_creators' then return 'Contenuto creator';
    else return 'Annuncio senza titolo';
  end case;
end $$;


ALTER FUNCTION private.admin_announcement_display_title_v1(p_type text, p_title text, p_detail jsonb) OWNER TO postgres;

-- FUNCTION: private.admin_announcement_field_v1(jsonb, text, text)
CREATE FUNCTION private.admin_announcement_field_v1(p_value jsonb, p_kind text, p_name_field text) RETURNS jsonb
    LANGUAGE plpgsql STABLE
    SET search_path TO ''
    AS $_$
declare v_out jsonb := 'null'; v_bad boolean := false; v_entry jsonb; v_item jsonb;
  v_key text; v_keys text[]; v_max integer; v_count integer := 0; v_ref text; v_instance text; v_name text; v_original text; v_teams jsonb;
begin
  if p_value is null or p_value='null'::jsonb then return pg_catalog.jsonb_build_object('value',null,'invalid',false); end if;
  if p_kind in ('text','number','boolean') then
    if pg_catalog.jsonb_typeof(p_value) <> (case when p_kind='text' then 'string' else p_kind end) then v_bad:=true;
    else
      v_out:=p_value; if p_kind='number' and abs((p_value#>>'{}')::numeric)>1.7976931348623157e308::numeric then v_out:='null'::jsonb; v_bad:=true; end if;
      if p_kind='text' and private.admin_utf16_length_v1(p_value#>>'{}')>5000 then
        v_out:='null'::jsonb; v_bad:=true;
      end if;
    end if;
  elsif pg_catalog.jsonb_typeof(p_value)<>'array' then v_bad:=true;
  else
    v_out:='[]';
    v_max:=case p_kind when 'strings' then 32 when 'history' then 60 when 'schedule' then 7 when 'prizes' then 20 else 0 end;
    if p_kind='history' then
      -- One set-based lookup for this history, not one PL/pgSQL query per entry.
      select coalesce(pg_catalog.jsonb_object_agg(e.n::text,coalesce(team.name,'Squadra')),'{}'::jsonb) into v_teams
      from pg_catalog.jsonb_array_elements(p_value) with ordinality e(item,n)
      left join lateral (
        select case when s.nominativo_anonimo is false then nullif(pg_catalog.btrim(s.nome_societa),'') else 'Squadra' end as name
        from public.profilo p join public.profilo_squadra s on s.uuid_profilo=p.uuid
        where p.uuid=(case when pg_catalog.jsonb_typeof(e.item->'squadraProfiloId')='string'
          and (e.item->>'squadraProfiloId') ~* '^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$' then (e.item->>'squadraProfiloId')::uuid end)
          and p.nascosto is false and p.uuid_utente is not null and s.nascosto is false
          and (nullif(e.item->>'squadraIstanzaId','') is null or s.id::text=e.item->>'squadraIstanzaId')
        order by s.id limit 1
      ) team on true where e.n<=v_max and pg_catalog.jsonb_typeof(e.item)='object';
    end if;
    for v_entry in select value from pg_catalog.jsonb_array_elements(p_value) loop
      v_count:=v_count+1;
      if v_count>v_max then v_bad:=true; exit; end if;
      if p_kind='strings' then
        if pg_catalog.jsonb_typeof(v_entry)='string' and private.admin_utf16_length_v1(v_entry#>>'{}')<=160 then v_out:=v_out||pg_catalog.jsonb_build_array(v_entry);
        else v_bad:=true; end if;
        continue;
      end if;
      if pg_catalog.jsonb_typeof(v_entry)<>'object' then v_bad:=true; continue; end if;
      v_keys:=case p_kind
        when 'history' then array['id','titolo','ente','periodoDa','periodoA','descrizione','stato']
        when 'schedule' then array['giorno','attivo','dalle','alle']
        when 'prizes' then array['id','posto','titoloPremio'] end;
      v_item:='{}';
      if exists (select 1 from pg_catalog.jsonb_object_keys(v_entry) k where not(k=any(v_keys)) and not(p_kind='history' and k in ('squadraProfiloId','squadraIstanzaId'))) then v_bad:=true; end if;
      foreach v_key in array v_keys loop
        if v_entry->v_key is null or v_entry->v_key='null'::jsonb then v_item:=v_item||pg_catalog.jsonb_build_object(v_key,null);
        elsif pg_catalog.jsonb_typeof(v_entry->v_key)=(case when v_key='attivo' then 'boolean' else 'string' end)
          and private.admin_utf16_length_v1(v_entry->>v_key)<=5000 then v_item:=v_item||pg_catalog.jsonb_build_object(v_key,v_entry->v_key);
        else v_item:=v_item||pg_catalog.jsonb_build_object(v_key,null); v_bad:=true; end if;
      end loop;
      if p_kind='history' then
        v_ref:=nullif(v_entry->>'squadraProfiloId',''); v_instance:=nullif(v_entry->>'squadraIstanzaId','');
        v_name:=null; v_original:=v_entry->>p_name_field;
        if v_ref is not null then
          if pg_catalog.jsonb_typeof(v_entry->'squadraProfiloId')='string' and v_ref ~* '^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$' then
            if v_instance is not null and (v_instance !~ '^[0-9]{1,19}$' or pg_catalog.jsonb_typeof(v_entry->'squadraIstanzaId') not in ('number','string')) then v_bad:=true;
            else
              v_name:=v_teams->>v_count::text;
            end if;
            v_item:=v_item||pg_catalog.jsonb_build_object('squadraProfiloId',pg_catalog.lower(v_ref));
          else v_bad:=true; v_item:=v_item||pg_catalog.jsonb_build_object('squadraProfiloId',null); end if;
          v_name:=coalesce(v_name,'Squadra');
          v_item:=v_item||pg_catalog.jsonb_build_object(p_name_field,v_name);
          if v_entry->>'ente'=v_original then v_item:=v_item||pg_catalog.jsonb_build_object('ente',v_name); end if;
          if v_entry->>'titolo'=v_original then v_item:=v_item||pg_catalog.jsonb_build_object('titolo',v_name); end if;
        else v_item:=v_item||pg_catalog.jsonb_build_object('squadraProfiloId',null); end if;
        v_item:=v_item||pg_catalog.jsonb_build_object('squadraIstanzaId',case when v_instance ~ '^[0-9]{1,19}$' then v_instance else null end);
      end if;
      v_out:=v_out||pg_catalog.jsonb_build_array(v_item);
    end loop;
  end if;
  return pg_catalog.jsonb_build_object('value',v_out,'invalid',v_bad);
end;
$_$;


ALTER FUNCTION private.admin_announcement_field_v1(p_value jsonb, p_kind text, p_name_field text) OWNER TO postgres;

-- FUNCTION: private.admin_announcement_image_path_valid_v1(text, text)
CREATE FUNCTION private.admin_announcement_image_path_valid_v1(p_value text, p_mime text) RETURNS boolean
    LANGUAGE sql IMMUTABLE
    SET search_path TO ''
    AS $_$
  select coalesce(length(p_value) = case p_mime when 'image/jpeg' then 142 when 'image/png' then 142 when 'image/webp' then 143 end
    and p_value ~ ('^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}/[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}/[0-9a-f]{64}\.' ||
    case p_mime when 'image/jpeg' then 'jpg' when 'image/png' then 'png' when 'image/webp' then 'webp' end || '$'), false);
$_$;


ALTER FUNCTION private.admin_announcement_image_path_valid_v1(p_value text, p_mime text) OWNER TO postgres;

-- FUNCTION: private.admin_announcement_list_title_v1(uuid, text, text)
CREATE FUNCTION private.admin_announcement_list_title_v1(p_id uuid, p_type text, p_title text) RETURNS text
    LANGUAGE plpgsql STABLE
    SET search_path TO ''
    AS $$
declare detail jsonb;
begin
  if private.admin_announcement_title_text_v1(p_title,50) is null then
    case p_type
      when 'annuncio_squadra_cerca_giocatore' then
        select jsonb_build_object('ruoli_principali',d.ruoli_principali,'ruoli_secondari',d.ruoli_secondari) into detail from public.annuncio_squadra_cerca_giocatore d where d.uuid_annuncio=p_id;
      when 'annuncio_squadra_cerca_staff' then
        select jsonb_build_object('figure_ricercate',d.figure_ricercate) into detail from public.annuncio_squadra_cerca_staff d where d.uuid_annuncio=p_id;
      when 'annuncio_torneo_evento' then
        select jsonb_build_object('nome_evento',d.nome_evento) into detail from public.annuncio_torneo_evento d where d.uuid_annuncio=p_id;
      when 'annuncio_servizi_consulenze' then
        select jsonb_build_object('figura_professionale',d.figura_professionale) into detail from public.annuncio_servizi_consulenze d where d.uuid_annuncio=p_id;
      else null;
    end case;
  end if;
  return private.admin_announcement_display_title_v1(p_type,p_title,detail);
end $$;


ALTER FUNCTION private.admin_announcement_list_title_v1(p_id uuid, p_type text, p_title text) OWNER TO postgres;

-- FUNCTION: private.admin_announcement_snapshot_v1(uuid)
CREATE FUNCTION private.admin_announcement_snapshot_v1(p_id uuid) RETURNS jsonb
    LANGUAGE plpgsql STABLE
    SET search_path TO ''
    SET "TimeZone" TO 'UTC'
    AS $_$
declare v_base jsonb; v_detail jsonb; v_type text; v_table text;
begin
  select pg_catalog.to_jsonb(a) into v_base from public.annuncio a where a.uuid=p_id;
  if v_base is null then return null; end if;
  v_type := v_base->>'tipologia_annuncio';
  if private.admin_announcement_detail_spec_v1(v_type) is not null then
    v_table := case when v_type='annuncio_creators' then 'annuncio_creator' else v_type end;
    -- Identifier comes only from the closed spec above, never directly from input.
    execute pg_catalog.format('select to_jsonb(d) from public.%I d where d.uuid_annuncio=$1',v_table) into v_detail using p_id;
  end if;
  return pg_catalog.jsonb_build_object('base',v_base,'detail',v_detail,
    'locations',coalesce((select pg_catalog.jsonb_agg(pg_catalog.to_jsonb(r) order by r.id) from public.localita_annuncio r where r.uuid_annuncio=p_id),'[]'::jsonb),
    'contacts',coalesce((select pg_catalog.jsonb_agg(pg_catalog.to_jsonb(r) order by r.id) from public.contatto_annuncio r where r.uuid_annuncio=p_id),'[]'::jsonb),
    'links',coalesce((select pg_catalog.jsonb_agg(pg_catalog.to_jsonb(r) order by r.id) from public.link_social_annuncio r where r.uuid_annuncio=p_id),'[]'::jsonb),
    'media',coalesce((select pg_catalog.jsonb_agg(pg_catalog.to_jsonb(r) order by r.id) from public.media_annuncio r where r.uuid_annuncio=p_id),'[]'::jsonb));
end;
$_$;


ALTER FUNCTION private.admin_announcement_snapshot_v1(p_id uuid) OWNER TO postgres;

-- FUNCTION: private.admin_announcement_title_text_v1(text, integer)
CREATE FUNCTION private.admin_announcement_title_text_v1(p_value text, p_limit integer) RETURNS text
    LANGUAGE sql IMMUTABLE
    SET search_path TO ''
    AS $_$
  select case when v is null or v ~* '^vedi (il )?profilo[.!]?$' then null else left(v,p_limit) end
  from (select nullif(btrim(regexp_replace(p_value,'\s+',' ','g')),'') v) normalized;
$_$;


ALTER FUNCTION private.admin_announcement_title_text_v1(p_value text, p_limit integer) OWNER TO postgres;

-- FUNCTION: private.admin_announcement_title_values_v1(jsonb, text)
CREATE FUNCTION private.admin_announcement_title_values_v1(p_values jsonb, p_kind text) RETURNS text[]
    LANGUAGE plpgsql IMMUTABLE
    SET search_path TO ''
    AS $$
declare result text[]:='{}'; entry jsonb; v text;
  aliases jsonb:='{"Libero":"Difensore centrale","Esterno sinistro a tutta fascia":"Esterno sinistro","Centrocampista sinistro":"Esterno sinistro","Centrale":"Centrocampista Centrale","Centrocampista centrale":"Centrocampista Centrale","Centrocampista destro":"Esterno destro","Esterno destro a tutta fascia":"Esterno destro","Attaccante sinistro / Seconda punta sinistra":"Ala sinistra","Attaccante destro / Seconda punta destra":"Ala destra","Centravanti":"Punta centrale","Seconda punta":"Seconda Punta"}';
begin
  if jsonb_typeof(p_values) is distinct from 'array' then return result; end if;
  for entry in select value from jsonb_array_elements(p_values) loop
    if jsonb_typeof(entry) is distinct from 'string' then continue; end if;
    v:=private.admin_announcement_title_text_v1(entry#>>'{}',160);
    if v is null then continue; end if;
    if p_kind='primary' and not(v=any(array['Portiere','Difensore','Centrocampista','Attaccante'])) then continue;
    elsif p_kind='specific' then
      v:=coalesce(aliases->>v,v);
      if not(v=any(array['Terzino destro','Difensore centrale','Terzino sinistro','Mediano','Esterno sinistro','Centrocampista Centrale','Esterno destro','Trequartista','Ala sinistra','Seconda Punta','Ala destra','Punta centrale'])) then continue; end if;
    elsif p_kind='figure' then
      v:=case v when 'Fisioterapia/Medicina sportiva' then 'Fisioterapia / Medicina sportiva'
        when 'Commerciale/Business' then 'Commerciale / Business' else v end;
    end if;
    if not(v=any(result)) then result:=array_append(result,v); end if;
  end loop;
  return result;
end $$;


ALTER FUNCTION private.admin_announcement_title_values_v1(p_values jsonb, p_kind text) OWNER TO postgres;

-- FUNCTION: private.admin_apply_anonymous_profile_v1(text, uuid, jsonb)
CREATE FUNCTION private.admin_apply_anonymous_profile_v1(p_type text, p_id uuid, p_draft jsonb) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $_$
declare tab text; cols text;
begin
  tab:=case p_type when 'giocatore' then 'profilo_giocatore' when 'squadra' then 'profilo_squadra'
    when 'staff-sportivo' then 'profilo_staff_sportivo' when 'arbitro' then 'profilo_arbitro'
    when 'torneo-evento' then 'profilo_torneo_evento' when 'campi-impianti-sportivi' then 'profilo_campi_impianti' end;
  if tab is null or not exists(select 1 from public.profilo where uuid=p_id and uuid_utente is null) then raise exception 'ADMIN_CREATION_AUTHOR_INVALID' using errcode='22023'; end if;
  select string_agg(quote_ident(attname),',' order by attnum) into cols from pg_attribute
    where attrelid=to_regclass('public.'||tab) and attnum>0 and not attisdropped and p_draft ? attname
      and attname=any(array['nome','cognome','nome_societa','nome_organizzazione','sport_principale','anno_nascita','mese_nascita','giorno_nascita','genere','nazionalita',
      'nominativo_anonimo','disponibilita','presentazione','tipologie_sport','ruoli_sport','piede_principale','altezza','peso','storico_carriera','video_highlights',
      'highlights_privati','richiede_caricamento_highlights','categoria_attuale','torneo_attuale_nome','squadra_attuale_nome','squadra_attuale_id','squadra_attuale_profilo_id','squadra_attuale_categoria','squadra_attuale_torneo','squadra_attuale_dal',
      'figure_professionali','lista_esperienze','qualifiche_licenze','disponibile_remoto','sede_principale','indirizzo','costo_partenza','info_aggiuntive']);
  if cols is null then raise exception 'INVALID_PROFILE_PAYLOAD' using errcode='22023'; end if;
  execute format('update public.%1$I set (%2$s)=(select %2$s from jsonb_populate_record(null::public.%1$I,$1)) where uuid_profilo=$2 and not nascosto',tab,cols) using p_draft,p_id;
end $_$;


ALTER FUNCTION private.admin_apply_anonymous_profile_v1(p_type text, p_id uuid, p_draft jsonb) OWNER TO postgres;

-- FUNCTION: private.admin_audit_payload_before_create_v1(text, text, text, text, jsonb, jsonb)
CREATE FUNCTION private.admin_audit_payload_before_create_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb) RETURNS boolean
    LANGUAGE plpgsql IMMUTABLE
    SET search_path TO ''
    AS $_$
declare v_key text; v_value jsonb; v_before jsonb; v_after jsonb;
begin
  if p_action is null or p_outcome is null
    or p_action collate "C" not in ('auth.login','auth.logout','auth.access_denied',
      'announcement.approve','announcement.reject','announcement.hide','announcement.show',
      'announcement.trash','announcement.restore','announcement.export')
    or p_outcome collate "C" not in ('success','failure')
    or pg_catalog.jsonb_typeof(p_changes) is distinct from 'object'
    or pg_catalog.jsonb_typeof(p_details) is distinct from 'object' then return false; end if;
  if pg_catalog.octet_length(p_changes::text) + pg_catalog.octet_length(p_details::text) > 16384 then return false; end if;
  if p_reason is not null and (pg_catalog.char_length(p_reason) > 1000
    or p_reason !~ '[^[:space:]]') then return false; end if;

  if p_outcome collate "C" = 'failure' then
    -- Never store an exception message, attempted email, credential or payload.
    return p_reason is null and p_changes = '{}'::jsonb and p_details = '{}'::jsonb
      and p_failure_code is not null and p_failure_code collate "C" in (
        'INVALID_CREDENTIALS','ACCESS_DENIED','SESSION_INVALID','AUTH_UNAVAILABLE',
        'VALIDATION_FAILED','RESOURCE_NOT_FOUND','STATE_CONFLICT','OPERATION_FAILED',
        'AUDIT_UNAVAILABLE','EXPORT_FAILED','LOGOUT_FAILED');
  end if;
  if p_failure_code is not null or p_action collate "C" = 'auth.access_denied' then return false; end if;

  if p_action collate "C" in ('auth.login','auth.logout') then
    return p_reason is null and p_changes = '{}'::jsonb and p_details = '{}'::jsonb;
  end if;
  if p_action collate "C" = 'announcement.export' then
    if p_reason is not null or p_changes <> '{}'::jsonb or not (p_details ? 'row_count')
      or pg_catalog.jsonb_typeof(p_details -> 'row_count') is distinct from 'number' then return false; end if;
    if (p_details ->> 'row_count') !~ '^(0|[1-9][0-9]?)$' then return false; end if;
    if (p_details ->> 'row_count')::integer > 30 then return false; end if;
    for v_key, v_value in select key,value from pg_catalog.jsonb_each(p_details) loop
      if v_key collate "C" = 'columns' then
        if pg_catalog.jsonb_typeof(v_value) is distinct from 'array' then return false; end if;
        if pg_catalog.jsonb_array_length(v_value) not between 1 and 7 then return false; end if;
        if exists(select 1 from pg_catalog.jsonb_array_elements(v_value) c
          where pg_catalog.jsonb_typeof(c) <> 'string' or (c #>> '{}') collate "C"
            not in ('title','author','type','status','visibility','created_at','from_whatsapp')) then return false; end if;
      elsif v_key collate "C" = 'announcement_ids' then
        if jsonb_typeof(v_value) is distinct from 'array' then return false; end if;
        if jsonb_array_length(v_value) <> (p_details->>'row_count')::integer then return false; end if;
        if exists(select 1 from jsonb_array_elements(v_value) x where jsonb_typeof(x) is distinct from 'string'
          or (x#>>'{}') !~ '^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$') then return false; end if;
        if (select count(distinct x) from jsonb_array_elements(v_value) x) <> jsonb_array_length(v_value) then return false; end if;
      elsif v_key collate "C" <> 'row_count' then return false; end if;
    end loop;
    return true;
  end if;

  if p_details <> '{}'::jsonb or p_changes = '{}'::jsonb then return false; end if;
  if p_action collate "C" in ('announcement.reject','announcement.hide','announcement.trash')
    and p_reason is null then return false; end if;
  for v_key, v_value in select key,value from pg_catalog.jsonb_each(p_changes) loop
    if v_key collate "C" not in ('status','hidden','trashed')
      or pg_catalog.jsonb_typeof(v_value) is distinct from 'object' then return false; end if;
    if not (v_value ?& array['before','after'])
      or exists(select 1 from pg_catalog.jsonb_object_keys(v_value) k
        where k collate "C" not in ('before','after')) then return false; end if;
    v_before := v_value -> 'before'; v_after := v_value -> 'after';
    if v_before = v_after then return false; end if;
    if v_key collate "C" = 'status' then
      if pg_catalog.jsonb_typeof(v_after) is distinct from 'string'
        or (v_after #>> '{}') !~ '^[a-z][a-z0-9_]{0,63}$' then return false; end if;
      if pg_catalog.jsonb_typeof(v_before) <> 'null' and (
        pg_catalog.jsonb_typeof(v_before) <> 'string'
        or (v_before #>> '{}') !~ '^[a-z][a-z0-9_]{0,63}$') then return false; end if;
    elsif pg_catalog.jsonb_typeof(v_after) is distinct from 'boolean'
      or pg_catalog.jsonb_typeof(v_before) not in ('boolean','null') then return false;
    end if;
  end loop;
  -- Describe the actual semantic change, not a complete record snapshot.
  return case p_action collate "C"
    when 'announcement.approve' then p_changes #> '{status,after}' = '"pubblicato"'::jsonb
    when 'announcement.reject' then p_changes #> '{status,after}' = '"rifiutato"'::jsonb
    when 'announcement.hide' then p_changes #> '{hidden,after}' = 'true'::jsonb
    when 'announcement.show' then p_changes #> '{hidden,after}' = 'false'::jsonb
    when 'announcement.trash' then p_changes #> '{trashed,after}' = 'true'::jsonb
    when 'announcement.restore' then p_changes #> '{trashed,after}' = 'false'::jsonb
    else false end is true;
end;
$_$;


ALTER FUNCTION private.admin_audit_payload_before_create_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb) OWNER TO postgres;

-- FUNCTION: private.admin_audit_payload_before_distribution_v1(text, text, text, text, jsonb, jsonb)
CREATE FUNCTION private.admin_audit_payload_before_distribution_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb) RETURNS boolean
    LANGUAGE plpgsql IMMUTABLE
    SET search_path TO ''
    AS $$ declare k text; begin
  if p_action not in ('profile.verify','profile.unverify','profile.hide','profile.show') then return private.admin_audit_payload_before_profiles_v1(p_action,p_outcome,p_reason,p_failure_code,p_changes,p_details); end if;
  if p_outcome='failure' then return private.admin_audit_payload_before_profiles_v1('announcement.approve',p_outcome,p_reason,p_failure_code,p_changes,p_details); end if;
  k:=case when p_action in ('profile.verify','profile.unverify') then 'verified' else 'hidden' end;
  return p_outcome='success' and p_failure_code is null and (case when p_action in ('profile.hide','profile.unverify') then length(btrim(p_reason)) between 1 and 1000 else p_reason is null end)
    and jsonb_typeof(p_changes)='object' and (select count(*) from jsonb_object_keys(p_changes))=1 and jsonb_typeof(p_changes->k)='object'
    and (select count(*) from jsonb_object_keys(p_changes->k))=2 and jsonb_typeof(p_changes#>array[k,'before'])='boolean' and jsonb_typeof(p_changes#>array[k,'after'])='boolean'
    and p_changes#>array[k,'before']<>p_changes#>array[k,'after']
    and jsonb_typeof(p_details)='object' and (select count(*) from jsonb_object_keys(p_details))=1
    and p_details->>'profile_type' in ('giocatore','squadra','staff-sportivo','arbitro','torneo-evento','campi-impianti-sportivi','servizi-consulenze','creators');
end $$;


ALTER FUNCTION private.admin_audit_payload_before_distribution_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb) OWNER TO postgres;

-- FUNCTION: private.admin_audit_payload_before_invites_v1(text, text, text, text, jsonb, jsonb)
CREATE FUNCTION private.admin_audit_payload_before_invites_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb) RETURNS boolean
    LANGUAGE plpgsql IMMUTABLE
    SET search_path TO ''
    AS $$ begin
  if p_action is distinct from 'report.update' then
    return private.admin_audit_payload_before_reports_v1(p_action,p_outcome,p_reason,p_failure_code,p_changes,p_details);
  end if;
  if p_outcome='failure' then return private.admin_audit_payload_before_reports_v1('announcement.approve',p_outcome,p_reason,p_failure_code,p_changes,p_details); end if;
  return p_outcome='success' and p_reason is null and p_failure_code is null and jsonb_typeof(p_changes)='object'
    and (select count(*) from jsonb_object_keys(p_changes))=1
    and jsonb_typeof(p_changes->'status')='object' and (select count(*) from jsonb_object_keys(p_changes->'status'))=2
    and p_changes#>>'{status,before}' in ('open','working','resolved','archived')
    and p_changes#>>'{status,after}' in ('open','working','resolved','archived')
    and jsonb_typeof(p_details)='object' and (select count(*) from jsonb_object_keys(p_details))=1
    and jsonb_typeof(p_details->'note_changed')='boolean';
end $$;


ALTER FUNCTION private.admin_audit_payload_before_invites_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb) OWNER TO postgres;

-- FUNCTION: private.admin_audit_payload_before_profiles_v1(text, text, text, text, jsonb, jsonb)
CREATE FUNCTION private.admin_audit_payload_before_profiles_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb) RETURNS boolean
    LANGUAGE plpgsql IMMUTABLE
    SET search_path TO ''
    AS $$ begin
  if p_action is distinct from 'invitation.consider' then return private.admin_audit_payload_before_invites_v1(p_action,p_outcome,p_reason,p_failure_code,p_changes,p_details); end if;
  if p_outcome='failure' then return private.admin_audit_payload_before_invites_v1('announcement.approve',p_outcome,p_reason,p_failure_code,p_changes,p_details); end if;
  return p_outcome='success' and p_reason is null and p_failure_code is null and p_details='{}'::jsonb
    and jsonb_typeof(p_changes)='object' and (select count(*) from jsonb_object_keys(p_changes))=1
    and jsonb_typeof(p_changes->'considered')='object' and (select count(*) from jsonb_object_keys(p_changes->'considered'))=2
    and jsonb_typeof(p_changes#>'{considered,before}')='boolean' and jsonb_typeof(p_changes#>'{considered,after}')='boolean'
    and p_changes#>'{considered,before}'<>p_changes#>'{considered,after}';
end $$;


ALTER FUNCTION private.admin_audit_payload_before_profiles_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb) OWNER TO postgres;

-- FUNCTION: private.admin_audit_payload_before_reports_v1(text, text, text, text, jsonb, jsonb)
CREATE FUNCTION private.admin_audit_payload_before_reports_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb) RETURNS boolean
    LANGUAGE plpgsql IMMUTABLE
    SET search_path TO ''
    AS $$ begin
  if p_action is distinct from 'announcement.whatsapp_export' then
    return private.admin_audit_payload_before_whatsapp_v1(p_action,p_outcome,p_reason,p_failure_code,p_changes,p_details);
  end if;
  if p_outcome='failure' then return private.admin_audit_payload_before_whatsapp_v1('announcement.approve',p_outcome,p_reason,p_failure_code,p_changes,p_details); end if;
  return p_outcome='success' and p_reason is null and p_failure_code is null and p_changes='{}'::jsonb
    and jsonb_typeof(p_details)='object' and p_details ? 'confirmed'
    and jsonb_typeof(p_details->'confirmed')='boolean' and (select count(*) from jsonb_object_keys(p_details))=1;
end $$;


ALTER FUNCTION private.admin_audit_payload_before_reports_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb) OWNER TO postgres;

-- FUNCTION: private.admin_audit_payload_before_whatsapp_v1(text, text, text, text, jsonb, jsonb)
CREATE FUNCTION private.admin_audit_payload_before_whatsapp_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb) RETURNS boolean
    LANGUAGE plpgsql IMMUTABLE
    SET search_path TO ''
    AS $_$
begin
  if p_action is distinct from 'announcement.create' then
    return private.admin_audit_payload_before_create_v1(p_action,p_outcome,p_reason,p_failure_code,p_changes,p_details);
  end if;
  if p_outcome='failure' then
    return private.admin_audit_payload_before_create_v1('announcement.approve',p_outcome,p_reason,p_failure_code,p_changes,p_details);
  end if;
  return p_outcome='success' and p_reason is null and p_failure_code is null and p_changes='{}'::jsonb
    and jsonb_typeof(p_details)='object' and p_details ?& array['publication_id','announcement_count','authorized']
    and not exists(select 1 from jsonb_object_keys(p_details) k where k not in ('publication_id','announcement_count','authorized'))
    and coalesce(p_details->>'publication_id','') ~ '^[a-f0-9]{8}(-[a-f0-9]{4}){3}-[a-f0-9]{12}$'
    and coalesce(p_details->>'announcement_count','') ~ '^([1-9]|1[0-9]|20)$' and p_details->'authorized'='true'::jsonb;
end $_$;


ALTER FUNCTION private.admin_audit_payload_before_whatsapp_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb) OWNER TO postgres;

-- FUNCTION: private.admin_audit_payload_valid_v1(text, text, text, text, jsonb, jsonb)
CREATE FUNCTION private.admin_audit_payload_valid_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb) RETURNS boolean
    LANGUAGE plpgsql IMMUTABLE
    SET search_path TO ''
    AS $$ begin
  if p_action not in ('distribution.save','distribution.channel_save') then return private.admin_audit_payload_before_distribution_v1(p_action,p_outcome,p_reason,p_failure_code,p_changes,p_details); end if;
  if p_outcome='failure' then return private.admin_audit_payload_before_distribution_v1('announcement.approve',p_outcome,p_reason,p_failure_code,p_changes,p_details); end if;
  return p_outcome='success' and p_reason is null and p_failure_code is null and p_changes='{}'::jsonb and p_details='{}'::jsonb;
end $$;


ALTER FUNCTION private.admin_audit_payload_valid_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb) OWNER TO postgres;

-- FUNCTION: private.admin_audit_retention_cutoff_v1(timestamp with time zone)
CREATE FUNCTION private.admin_audit_retention_cutoff_v1(p_reference timestamp with time zone) RETURNS timestamp with time zone
    LANGUAGE sql IMMUTABLE STRICT
    SET search_path TO ''
    AS $$
  select ((p_reference at time zone 'UTC') - interval '12 months') at time zone 'UTC';
$$;


ALTER FUNCTION private.admin_audit_retention_cutoff_v1(p_reference timestamp with time zone) OWNER TO postgres;

-- FUNCTION: private.admin_author_profiles_v1(uuid)
CREATE FUNCTION private.admin_author_profiles_v1(p_user uuid) RETURNS jsonb
    LANGUAGE plpgsql STABLE
    SET search_path TO ''
    AS $_$
declare p public.profilo; entry record; d jsonb; list jsonb:='[]'; loc jsonb; allowed jsonb; name text;
begin
  select * into p from public.profilo where uuid_utente=p_user and not nascosto;
  if not found then return list; end if;
  for entry in select * from (values
    ('giocatore','profilo_giocatore'),('squadra','profilo_squadra'),('staff-sportivo','profilo_staff_sportivo'),('arbitro','profilo_arbitro'),
    ('torneo-evento','profilo_torneo_evento'),('campi-impianti-sportivi','profilo_campi_impianti'),('servizi-consulenze','profilo_servizi_consulenze'),('creators','profilo_creator')) t(kind,tab) loop
    execute format('select to_jsonb(s) from public.%I s where uuid_profilo=$1 and nascosto is false',entry.tab) into d using p.uuid;
    if d is null then continue; end if;
    allowed:=null;
    if entry.kind in ('servizi-consulenze','creators') then
      select to_jsonb(allowed_regions) into allowed from public.restricted_profile_access where profile_id=p.uuid and profile_type=entry.kind;
      if not found then continue; end if;
    end if;
    select coalesce(jsonb_agg(jsonb_build_object('regione',regione,'citta',citta) order by id),'[]') into loc
      from public.localita_profilo where uuid_profilo=p.uuid and sottoprofilo=entry.kind and (id_sottoprofilo is null or id_sottoprofilo=(d->>'id')::bigint);
    name:=coalesce(d->>'nome_societa',d->>'nome_organizzazione',d->>'nome_creator',nullif(btrim(concat_ws(' ',d->>'nome',d->>'cognome')),''),'Profilo');
    list:=list||jsonb_build_array(jsonb_build_object('id',p.uuid::text||':'||entry.kind,'type',entry.kind,'name',name,
      'region',coalesce(loc->0->>'regione',''),'city',coalesce(loc->0->>'citta',''),'facts',entry.kind,
      'sports',coalesce(d->'tipologie_sport','[]'),'draft',d,'locations',loc,'allowedRegions',allowed));
  end loop;
  return list;
end $_$;


ALTER FUNCTION private.admin_author_profiles_v1(p_user uuid) OWNER TO postgres;

-- FUNCTION: private.admin_community_query_v1(jsonb, text)
CREATE FUNCTION private.admin_community_query_v1(p_query jsonb, p_kind text) RETURNS jsonb
    LANGUAGE plpgsql IMMUTABLE
    SET search_path TO ''
    AS $_$
declare q jsonb:=coalesce(p_query,'{}'); k text; v text; n integer; begin
  if jsonb_typeof(q) is distinct from 'object' then raise exception 'INVALID_QUERY' using errcode='22023'; end if;
  for k in select jsonb_object_keys(q) loop
    if k not in ('search','status','target','from','to','offset','pending') or
      (k='pending' and p_kind<>'invitations') or (k in ('status','target','from','to') and p_kind<>'reports') then
      raise exception 'INVALID_QUERY' using errcode='22023'; end if;
    if k='offset' then
      if jsonb_typeof(q->k)<>'number' or (q->>k)!~'^(0|[1-9][0-9]{0,6})$' then raise exception 'INVALID_QUERY' using errcode='22023'; end if;
    elsif k='pending' then
      if jsonb_typeof(q->k)<>'boolean' then raise exception 'INVALID_QUERY' using errcode='22023'; end if;
    elsif jsonb_typeof(q->k)<>'string' then raise exception 'INVALID_QUERY' using errcode='22023'; end if;
  end loop;
  n:=coalesce((q->>'offset')::integer,0);
  if n>1000000 or char_length(coalesce(q->>'search',''))>200 or
    coalesce(q->>'status','all') not in ('active','all','open','working','resolved','archived') or
    coalesce(q->>'target','all') not in ('all','annuncio','profilo') then raise exception 'INVALID_QUERY' using errcode='22023'; end if;
  foreach k in array array['from','to'] loop
    v:=coalesce(q->>k,'');
    if v<>'' then
      begin
        if v!~'^[0-9]{4}-[0-9]{2}-[0-9]{2}$' or v<'0001-01-01' or to_char(v::date,'YYYY-MM-DD')<>v then raise exception 'date'; end if;
      exception when others then raise exception 'INVALID_QUERY' using errcode='22023'; end;
    end if;
  end loop;
  if coalesce(q->>'from','')<>'' and coalesce(q->>'to','')<>'' and q->>'from'>q->>'to' then raise exception 'INVALID_QUERY' using errcode='22023'; end if;
  return q||jsonb_build_object('search',lower(btrim(coalesce(q->>'search',''))),'offset',n);
end $_$;


ALTER FUNCTION private.admin_community_query_v1(p_query jsonb, p_kind text) OWNER TO postgres;

-- FUNCTION: private.admin_consider_invitation_v1(uuid, boolean, boolean)
CREATE FUNCTION private.admin_consider_invitation_v1(p_id uuid, p_considered boolean, p_expected boolean) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare actor record; i public.invito; event_id uuid; begin
  if current_setting('role',true) is distinct from 'authenticated' then raise exception 'ADMIN_ACCESS_DENIED' using errcode='42501'; end if;
  select * into strict actor from private.require_admin_context_v1();
  if p_considered is null or p_expected is null then raise exception 'INVALID_INPUT' using errcode='22023'; end if;
  select * into i from public.invito where invito_uuid=p_id for update;
  if not found or i.confermato_il is null then return jsonb_build_object('status','not_found'); end if;
  if i.considerato=p_considered then return jsonb_build_object('status','ok','id',p_id,'changed',false); end if;
  if i.considerato<>p_expected then return jsonb_build_object('status','conflict'); end if;
  update public.invito set considerato=p_considered where invito_uuid=p_id;
  event_id:=private.append_admin_audit_event_v1(actor.auth_user_uuid,actor.utente_uuid,'invitation.consider','invitation',p_id,'success',gen_random_uuid(),null,null,
    jsonb_build_object('considered',jsonb_build_object('before',i.considerato,'after',p_considered)),'{}');
  return jsonb_build_object('status','ok','id',p_id,'changed',true,'eventId',event_id);
end $$;


ALTER FUNCTION private.admin_consider_invitation_v1(p_id uuid, p_considered boolean, p_expected boolean) OWNER TO postgres;

-- FUNCTION: private.admin_creation_origin_v1(uuid)
CREATE FUNCTION private.admin_creation_origin_v1(p_id uuid) RETURNS jsonb
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
  select jsonb_build_object('kind',s.source,'messageUrl',s.message_url,'rawText',s.original_text)
  from private.regional_publication_item i join private.admin_creation_submission_v1 s on s.publication_uuid=i.publication_id where i.announcement_id=p_id;
$$;


ALTER FUNCTION private.admin_creation_origin_v1(p_id uuid) OWNER TO postgres;

-- FUNCTION: private.admin_distribution_read_v1(text, jsonb)
CREATE FUNCTION private.admin_distribution_read_v1(p_op text, q jsonb) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $_$
declare items jsonb; more boolean; n integer; d jsonb; v_record private.distribution_record_v1; c uuid; a uuid; k text; begin
  if current_setting('role',true) is distinct from 'authenticated' then raise exception 'ADMIN_ACCESS_DENIED' using errcode='42501'; end if;
  perform private.require_admin_context_v1();
  if jsonb_typeof(q) is distinct from 'object' or length(q::text)>4000 then raise exception 'INVALID_QUERY' using errcode='22023'; end if;
  if p_op='detail' then
    if exists(select 1 from jsonb_each(q) x where x.key not in ('announcementId','channelId','recordId') or jsonb_typeof(x.value)<>'string')
      or coalesce(q->>'announcementId',q->>'recordId') is null then raise exception 'INVALID_QUERY' using errcode='22023'; end if;
    a:=(q->>'announcementId')::uuid; c:=nullif(q->>'channelId','')::uuid;
    if q->>'recordId' is not null then select * into v_record from private.distribution_record_v1 where id=(q->>'recordId')::uuid; if not found then return null; end if; a:=v_record.announcement_id; c:=coalesce(c,v_record.channel_id); end if;
    if v_record.channel_id is not null and c<>v_record.channel_id then raise exception 'INVALID_QUERY' using errcode='22023'; end if;
    k:=private.distribution_key_v1(a);
    if c is null and v_record.id is null then
      select r.* into v_record from private.distribution_record_v1 r where r.publication_key=k and not r.superseded
        and exists(select 1 from private.regional_publication_item i join private.admin_creation_submission_v1 s on s.publication_uuid=i.publication_id
          where i.announcement_id=a and s.source_channel_id=r.channel_id)
        order by r.created_at,r.id limit 1;
      if found then c:=v_record.channel_id; end if;
    end if;
  
    if c is not null and not exists(select 1 from private.distribution_channel_v1 where id=c) then raise exception 'INVALID_QUERY' using errcode='22023'; end if;
    if v_record.id is null and c is not null then select * into v_record from private.distribution_record_v1 where publication_key=k and channel_id=c and not superseded; end if;
    if v_record.id is null then select * into v_record from private.distribution_record_v1 where publication_key=k and channel_id is null order by updated_at desc,id limit 1; end if;
    d:=private.distribution_detail_v1(a,c);
    if d is null and v_record.id is null then return null; end if;
    return jsonb_build_object('detail',d,'sourceHash',private.distribution_hash_v1(d),'record',case when v_record.id is not null then private.distribution_record_item_v1(v_record.id) else null end,
      'sourceHere',private.distribution_source_v1(a,c),'history',coalesce((select jsonb_agg(jsonb_build_object('version',version,'createdAt',created_at,'text',snapshot->>'message_text','url',snapshot->>'message_url','confirmed',snapshot->'confirmed','manual',snapshot->'manual') order by version desc) from (select * from private.distribution_revision_v1 where record_id=v_record.id order by version desc limit 30) h),'[]'));
  end if;
  if p_op='choices' then
    if exists(select 1 from jsonb_each(q) x where x.key<>'announcementId' or jsonb_typeof(x.value)<>'string') then raise exception 'INVALID_QUERY' using errcode='22023'; end if;
    a:=(q->>'announcementId')::uuid;
    return coalesce((select jsonb_agg(private.distribution_channel_item_v1(c.id) order by c.region nulls first,c.name,c.id) from private.distribution_channel_v1 c where c.active
      and (a is null or exists(select 1 from public.annuncio ad where private.distribution_key_v1(ad.uuid)=private.distribution_key_v1(a) and private.distribution_public_v1(ad.uuid)
        and (c.region is null or exists(select 1 from public.localita_annuncio l where l.uuid_annuncio=ad.uuid and l.regione=c.region))))),'[]');
  end if;
  for k in select jsonb_object_keys(q) loop
    if k not in ('view','search','channel','region','type','state','from','to','offset') then raise exception 'INVALID_QUERY' using errcode='22023'; end if;
  end loop;
  if coalesce(q->>'offset','0')!~'^(0|[1-9][0-9]{0,5})$' or length(coalesce(q->>'search',''))>200 then raise exception 'INVALID_QUERY' using errcode='22023'; end if;
  n:=coalesce((q->>'offset')::integer,0); if n%30<>0 then raise exception 'INVALID_QUERY' using errcode='22023'; end if;
  if coalesce(q->>'from','')<>'' and coalesce(q->>'to','')<>'' and q->>'from'>q->>'to' then raise exception 'INVALID_QUERY' using errcode='22023'; end if;
  if p_op='channels' then
    with rows as (select id,row_number() over(order by active desc,name,id) pos from private.distribution_channel_v1
      where (coalesce(q->>'search','')='' or position(lower(q->>'search') in lower(name))>0 or id::text=q->>'search')
      and (coalesce(q->>'region','')='' or region=q->>'region')
      and (coalesce(q->>'state','all')='all' or active=(q->>'state'='active')) order by active desc,name,id limit 31 offset n)
    select coalesce(jsonb_agg(private.distribution_channel_item_v1(id) order by pos) filter(where pos<=n+30),'[]'),coalesce(bool_or(pos>n+30),false) into items,more from rows;
  elsif p_op='publications' then
    with rows as (select r.id,row_number() over(order by r.updated_at desc,r.id desc) pos from private.distribution_record_v1 r left join private.distribution_channel_v1 c on c.id=r.channel_id
      where (coalesce(q->>'search','')='' or position(lower(q->>'search') in lower(r.title))>0 or r.announcement_id::text=q->>'search' or r.id::text=q->>'search')
        and (coalesce(q->>'channel','')='' or r.channel_id::text=q->>'channel') and (coalesce(q->>'region','')='' or c.region=q->>'region')
        and (coalesce(q->>'state','all')='all' or private.distribution_state_v1(r.announcement_id,r.channel_id,r.id)=q->>'state')
        and (coalesce(q->>'from','')='' or r.updated_at>=((q->>'from')::date::timestamp at time zone 'Europe/Rome'))
        and (coalesce(q->>'to','')='' or r.updated_at<(((q->>'to')::date+1)::timestamp at time zone 'Europe/Rome'))
      order by r.updated_at desc,r.id desc limit 31 offset n)
    select coalesce(jsonb_agg(private.distribution_record_item_v1(id) order by pos) filter(where pos<=n+30),'[]'),coalesce(bool_or(pos>n+30),false) into items,more from rows;
  elsif p_op='queue' then
    with pubs as materialized (
      select distinct on(private.distribution_key_v1(a.uuid)) a.uuid,a.creato_il,private.distribution_key_v1(a.uuid) pk,a.tipologia_annuncio,a.titolo_annuncio
      from public.annuncio a where private.distribution_public_v1(a.uuid)
        and (coalesce(q->>'search','')='' or a.uuid::text=q->>'search' or position(lower(q->>'search') in lower(coalesce(a.titolo_annuncio,'')))>0)
        and (coalesce(q->>'type','')='' or a.tipologia_annuncio=q->>'type')
      order by private.distribution_key_v1(a.uuid),a.creato_il asc nulls last,a.uuid
    ), pairs as materialized (
      select p.*,c.id cid,c.name cname,c.region,r.id rid,private.distribution_state_v1(p.uuid,c.id,r.id) state
      from pubs p join private.distribution_channel_v1 c on c.active left join private.distribution_record_v1 r on r.publication_key=p.pk and r.channel_id=c.id and not r.superseded
      where (coalesce(q->>'channel','')='' or c.id::text=q->>'channel')
        and (coalesce(q->>'region','')='' or exists(select 1 from public.localita_annuncio l join public.annuncio a on a.uuid=l.uuid_annuncio where private.distribution_key_v1(a.uuid)=p.pk and private.distribution_public_v1(a.uuid) and l.regione=q->>'region'))
        and (c.region is null or exists(select 1 from public.localita_annuncio l join public.annuncio a on a.uuid=l.uuid_annuncio where private.distribution_key_v1(a.uuid)=p.pk and private.distribution_public_v1(a.uuid) and l.regione=c.region))
    ), grouped as (
      select pk,min(uuid::text)::uuid aid,min(creato_il) created,jsonb_agg(jsonb_build_object('channelId',cid,'name',cname,'state',state,'recordId',rid) order by cname,cid) destinations
      from pairs where (coalesce(q->>'state','pending')='all' or (coalesce(q->>'state','pending')='pending' and state in ('unprepared','draft','stale')) or state=q->>'state') group by pk
    ), bounded as (select *,row_number() over(order by created asc nulls last,pk) pos from grouped order by created asc nulls last,pk limit 31 offset n)
    select coalesce(jsonb_agg(jsonb_build_object('id',pk,'announcementId',aid,'title',coalesce(private.get_admin_announcement_v1(aid)#>>'{summary,displayTitle}',nullif(private.get_admin_announcement_v1(aid)#>>'{summary,title}',''),'Annuncio senza titolo'),
      'type',private.get_admin_announcement_v1(aid)#>>'{summary,type}','createdAt',created,
      'origin',private.announcement_whatsapp_status_v1(aid),'destinations',destinations,
      'regions',coalesce((select jsonb_agg(distinct l.regione) from public.annuncio a join public.localita_annuncio l on l.uuid_annuncio=a.uuid where private.distribution_key_v1(a.uuid)=pk and private.distribution_public_v1(a.uuid)),'[]'),
      'unassigned',exists(select 1 from private.distribution_record_v1 r where r.publication_key=pk and r.channel_id is null)) order by pos) filter(where pos<=n+30),'[]'),coalesce(bool_or(pos>n+30),false) into items,more from bounded;
  else raise exception 'INVALID_QUERY' using errcode='22023'; end if;
  return jsonb_build_object('items',items,'hasMore',more);
end $_$;


ALTER FUNCTION private.admin_distribution_read_v1(p_op text, q jsonb) OWNER TO postgres;

-- FUNCTION: private.admin_distribution_write_v1(text, jsonb)
CREATE FUNCTION private.admin_distribution_write_v1(p_op text, q jsonb) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $_$
<<dist_write>>
declare actor record; request_id uuid; ih text; receipt private.distribution_receipt_v1; ch private.distribution_channel_v1; r private.distribution_record_v1;
  rid uuid; aid uuid; cid uuid; pk text; d jsonb; sh text; txt text; link text; manual boolean; confirmed boolean; result jsonb; title text; before_r jsonb; channel_key text;
begin
  if current_setting('role',true) is distinct from 'authenticated' then raise exception 'ADMIN_ACCESS_DENIED' using errcode='42501'; end if;
  select * into strict actor from private.require_admin_context_v1();
  if jsonb_typeof(q) is distinct from 'object' or length(q::text)>60000 then raise exception 'INVALID_INPUT' using errcode='22023'; end if;
  if exists(select 1 from jsonb_each(q) x where
    (p_op='channel_save' and x.key not in ('requestId','id','name','url','region','active','version'))
    or (p_op='save' and x.key not in ('requestId','announcementId','channelId','recordId','text','url','manual','templateVersion','sourceHash','version','repost','revoke'))
    or (x.key in ('manual','repost','revoke','active') and jsonb_typeof(x.value)<>'boolean')
    or (x.key='version' and (jsonb_typeof(x.value)<>'number' or x.value::text!~'^(0|[1-9][0-9]{0,9})$'))
    or (x.key not in ('manual','repost','revoke','active','version','region') and jsonb_typeof(x.value)<>'string')
    or (x.key='region' and jsonb_typeof(x.value) not in ('string','null')))
    then raise exception 'INVALID_INPUT' using errcode='22023'; end if;
  request_id:=(q->>'requestId')::uuid; if request_id is null then raise exception 'INVALID_INPUT' using errcode='22023'; end if;
  ih:=encode(sha256(convert_to(p_op||q::text,'UTF8')),'hex');
  perform pg_advisory_xact_lock(hashtextextended(request_id::text,1));
  select * into receipt from private.distribution_receipt_v1 where distribution_receipt_v1.request_id=dist_write.request_id;
  if found then if receipt.actor_id<>actor.auth_user_uuid or receipt.input_hash<>ih then return jsonb_build_object('status','conflict'); end if; return receipt.result; end if;
  if p_op='channel_save' then
    cid:=nullif(q->>'id','')::uuid;
    title:=btrim(q->>'name'); link:=q->>'url';
    channel_key:=substring(link from '^https://(?:www\.)?whatsapp\.com/channel/([A-Za-z0-9_-]{5,200})/?$');
    if title is null or length(title) not between 1 and 120 or channel_key is null or jsonb_typeof(q->'active') is distinct from 'boolean'
      or (q->>'region' is not null and q->>'region' not in ('Abruzzo','Basilicata','Calabria','Campania','Emilia-Romagna','Friuli-Venezia Giulia','Lazio','Liguria','Lombardia','Marche','Molise','Piemonte','Puglia','Sardegna','Sicilia','Toscana','Trentino-Alto Adige','Umbria','Valle d''Aosta','Veneto')) then raise exception 'INVALID_INPUT' using errcode='22023'; end if;
    perform pg_advisory_xact_lock(hashtextextended('distribution-channels',1));
    if exists(select 1 from private.distribution_channel_v1 c where c.channel_key=dist_write.channel_key and c.id is distinct from cid) then return jsonb_build_object('status','conflict'); end if;
    if (q->>'active')::boolean and (select count(*) from private.distribution_channel_v1 where active and id is distinct from cid)>=200 then raise exception 'INVALID_INPUT' using errcode='22023'; end if;
    if cid is null then
      insert into private.distribution_channel_v1(name,url,channel_key,region,active) values(title,'https://www.whatsapp.com/channel/'||channel_key,channel_key,q->>'region',(q->>'active')::boolean) returning id into cid;
    else
      select * into ch from private.distribution_channel_v1 where id=cid for update;
      if not found then return jsonb_build_object('status','not_found'); end if;
      if ch.version is distinct from (q->>'version')::integer then return jsonb_build_object('status','conflict'); end if;
      if ch.channel_key<>channel_key and exists(select 1 from private.distribution_record_v1 where channel_id=cid) then raise exception 'INVALID_INPUT' using errcode='22023'; end if;
      update private.distribution_channel_v1 set name=title,url='https://www.whatsapp.com/channel/'||dist_write.channel_key,channel_key=dist_write.channel_key,region=q->>'region',active=(q->>'active')::boolean,version=version+1,updated_at=statement_timestamp() where id=cid;
    end if;
    perform private.append_admin_audit_event_v1(actor.auth_user_uuid,actor.utente_uuid,'distribution.channel_save','distribution_channel',cid,'success',request_id,null,null,'{}','{}');
    result:=jsonb_build_object('status','ok','id',cid);
  elsif p_op='save' then
    aid:=(q->>'announcementId')::uuid; cid:=(q->>'channelId')::uuid; rid:=nullif(q->>'recordId','')::uuid;
    if rid is not null then select * into r from private.distribution_record_v1 where id=rid; if not found then return jsonb_build_object('status','not_found'); end if; aid:=r.announcement_id; end if;
    pk:=private.distribution_key_v1(aid); if pk is null then return jsonb_build_object('status','not_found'); end if;
    perform pg_advisory_xact_lock(hashtextextended(pk,1));
    -- Child writers lock their parent through admin_lock_parent_v1. Lock every
    -- regional copy before checking public availability and message inputs.
    perform 1 from public.annuncio a where private.distribution_key_v1(a.uuid)=pk order by a.uuid for update nowait;
    select * into ch from private.distribution_channel_v1 where id=cid for share;
    if not found or not ch.active then return jsonb_build_object('status','not_allowed'); end if;
    if rid is not null then
      select * into r from private.distribution_record_v1 where id=rid for update;
      if r.version is distinct from (q->>'version')::integer or r.superseded or r.publication_key<>pk or (r.channel_id is not null and r.channel_id<>cid) then return jsonb_build_object('status','conflict'); end if;
    elsif exists(select 1 from private.distribution_record_v1 where publication_key=pk and channel_id=cid and not superseded) then return jsonb_build_object('status','conflict'); end if;
    d:=private.distribution_detail_v1(aid,cid); sh:=private.distribution_hash_v1(d);
    if d is null then return jsonb_build_object('status','not_allowed'); end if;
    if sh is distinct from q->>'sourceHash' then return jsonb_build_object('status','conflict'); end if;
    if private.distribution_source_v1(aid,cid) and r.id is null and coalesce(q->>'repost','false')<>'true' then return jsonb_build_object('status','source_exists'); end if;
    txt:=q->>'text'; manual:=coalesce((q->>'manual')::boolean,false); link:=case when manual then null else nullif(btrim(q->>'url'),'') end;
    confirmed:=manual or link is not null;
    if txt is null or length(btrim(txt))=0 or length(txt)>50000 or coalesce(q->>'templateVersion','')!~'^[0-9]{4}-[0-9]{2}-v[0-9]{1,4}$'
      or (link is not null and (length(link)>2048 or link !~ ('^https://(www\.)?whatsapp\.com/channel/'||ch.channel_key||'/[A-Za-z0-9_-]+/?$'))) then raise exception 'INVALID_INPUT' using errcode='22023'; end if;
    if r.id is not null and r.confirmed and not confirmed and coalesce(q->>'repost','false')<>'true' and coalesce(q->>'revoke','false')<>'true' then return jsonb_build_object('status','confirmation_required'); end if;
    if r.id is not null and r.channel_id is null and exists(select 1 from private.distribution_record_v1 where publication_key=pk and channel_id=cid and not superseded) then return jsonb_build_object('status','conflict'); end if;
    if r.id is not null and coalesce(q->>'repost','false')='true' then
      update private.distribution_record_v1 set superseded=true,version=version+1,updated_at=statement_timestamp(),updated_by=actor.auth_user_uuid where id=r.id;
      insert into private.distribution_revision_v1(record_id,version,snapshot) select id,version,to_jsonb(old_record) from private.distribution_record_v1 old_record where id=r.id;
      rid:=null;
    end if;
    if rid is null then
      insert into private.distribution_record_v1(publication_key,announcement_id,channel_id,title) values(pk,(d#>>'{summary,id}')::uuid,cid,coalesce(d#>>'{summary,displayTitle}',d#>>'{summary,title}','Annuncio')) returning id into rid;
    end if;
    update private.distribution_record_v1 set channel_id=cid,message_text=txt,message_url=link,template_version=q->>'templateVersion',source_hash=sh,
      title=coalesce(d#>>'{summary,displayTitle}',nullif(d#>>'{summary,title}',''),'Annuncio senza titolo'), confirmed=dist_write.confirmed,manual=dist_write.manual,
      posted_at=case when dist_write.confirmed then coalesce(case when r.confirmed and coalesce(q->>'repost','false')<>'true' then r.posted_at end,statement_timestamp()) end,
      version=version+1,updated_at=statement_timestamp(),updated_by=actor.auth_user_uuid where id=rid;
    insert into private.distribution_revision_v1(record_id,version,snapshot) select id,version,to_jsonb(x) from private.distribution_record_v1 x where id=rid;
    perform private.append_admin_audit_event_v1(actor.auth_user_uuid,actor.utente_uuid,'distribution.save','distribution',rid,'success',request_id,null,null,'{}','{}');
    result:=jsonb_build_object('status','ok','id',rid);
  else raise exception 'INVALID_INPUT' using errcode='22023'; end if;
  insert into private.distribution_receipt_v1(request_id,actor_id,input_hash,result) values(request_id,actor.auth_user_uuid,ih,result);
  return result;
end $_$;


ALTER FUNCTION private.admin_distribution_write_v1(p_op text, q jsonb) OWNER TO postgres;

-- FUNCTION: private.admin_get_audit_event_bridge_v1(uuid)
CREATE FUNCTION private.admin_get_audit_event_bridge_v1(p_id uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare v_result jsonb;
begin
  if current_setting('role',true) is distinct from 'authenticated' then
    raise exception using errcode = '42501', message = 'ADMIN_ACCESS_DENIED';
  end if;
  perform private.require_admin_context_v1();
  if p_id is null then raise exception using errcode = '22023', message = 'INVALID_EVENT_ID'; end if;
  select jsonb_build_object(
    'id',e.event_uuid,'occurredAt',to_char(e.occurred_at at time zone 'UTC','YYYY-MM-DD"T"HH24:MI:SS.US"Z"'),
    'action',e.action,'outcome',e.outcome,'actor',jsonb_build_object('authId',e.actor_auth_user_uuid,'userId',e.actor_utente_uuid,'email',u.email),
    'resourceType',e.resource_type,'resourceId',e.resource_uuid,'correlationId',e.correlation_uuid,
    'noteChanged',case when e.action='report.update' and e.outcome='success' then e.details->'note_changed' else null end,'profileType',case when e.resource_type='profile' then e.details->'profile_type' else null end,'reason',e.reason,'failureCode',e.failure_code,
    'changes',coalesce((select jsonb_object_agg(c.key,jsonb_build_object('before',c.value->'before','after',c.value->'after'))
      from jsonb_each(e.changes) c where c.key in ('status','hidden','trashed','considered','verified')),'{}'::jsonb),
    'export',case when e.action = 'announcement.export' and e.outcome = 'success' then
      jsonb_build_object('rowCount',e.details->'row_count','columns',e.details->'columns','announcementIds',e.details->'announcement_ids') else null end
  ) into v_result from private.admin_audit_event_v1 e left join auth.users u on u.id = e.actor_auth_user_uuid where e.event_uuid = p_id;
  return v_result;
end;
$$;


ALTER FUNCTION private.admin_get_audit_event_bridge_v1(p_id uuid) OWNER TO postgres;

-- FUNCTION: private.admin_get_home_chart_bridge_v1(text)
CREATE FUNCTION private.admin_get_home_chart_bridge_v1(p_metric text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_now timestamptz:=statement_timestamp(); v_month timestamp; v_first timestamp;
  v_population bigint; v_missing bigint; v_future bigint; v_distribution_total bigint;
  v_breakdown jsonb; v_series jsonb; v_distribution jsonb; v_age jsonb; v_result jsonb;
  v_profile_types text[]:=array['giocatore','squadra','staff-sportivo','arbitro','torneo-evento','campi-impianti-sportivi','servizi-consulenze','creators'];
  v_announcement_types text[]:=array['annuncio_giocatore','annuncio_squadra_cerca_giocatore','annuncio_squadra_cerca_staff',
    'annuncio_squadra_cerca_partita','annuncio_squadra_cerca_sponsor','annuncio_staff_sportivo','annuncio_arbitro',
    'annuncio_torneo_evento','annuncio_campo_impianto','annuncio_servizi_consulenze','annuncio_creators'];
begin
  if current_setting('role',true) is distinct from 'authenticated' then
    raise exception using errcode='42501',message='ADMIN_ACCESS_DENIED';
  end if;
  perform private.require_admin_context_v1();
  if p_metric is null or p_metric collate "C" not in ('users','announcements','pending','profits') then
    raise exception using errcode='22023',message='INVALID_METRIC';
  end if;
  v_result:=jsonb_build_object('metric',p_metric,'asOf',to_char(v_now at time zone 'UTC','YYYY-MM-DD"T"HH24:MI:SS.US"Z"'),'timezone','Europe/Rome');
  -- Even this unavailable result requires a current human Admin session.
  if p_metric='profits' then return v_result||jsonb_build_object('available',false); end if;
  v_month:=date_trunc('month',v_now at time zone 'Europe/Rome');
  v_first:=v_month-interval '11 months';

  if p_metric='users' then
    select count(*),count(*) filter(where not isfinite(registrato_il)),
      count(*) filter(where isfinite(registrato_il) and registrato_il>v_now)
      into v_population,v_missing,v_future from public.utente
      where tipologia_utente collate "C"='Utente' and registrato_il is not null;

    with months as (select generate_series(v_first,v_month,interval '1 month') m), monthly as (
      select date_trunc('month',registrato_il at time zone 'Europe/Rome') m,count(*) n from public.utente
      where tipologia_utente collate "C"='Utente' and registrato_il is not null and isfinite(registrato_il)
        and registrato_il >= (v_first at time zone 'Europe/Rome') and registrato_il<=v_now group by 1
    ) select jsonb_agg(jsonb_build_object('month',to_char(months.m,'YYYY-MM'),'count',coalesce(monthly.n,0)) order by months.m)
      into v_series from months left join monthly using(m);

    -- One base profile per row, regardless of how many subprofiles it has.
    with grouped as (
      select case when p.tipologia_principale is null or btrim(p.tipologia_principale)='' then 'unspecified'
        when p.tipologia_principale collate "C"=any(v_profile_types) then p.tipologia_principale else 'other' end key,count(*) n
      from public.profilo p join public.utente u on u.utente_uuid=p.uuid_utente
      where p.nascosto is false and u.tipologia_utente collate "C"='Utente' and u.registrato_il is not null group by 1
    ) select coalesce(jsonb_agg(jsonb_build_object('key',key,'count',n) order by key collate "C"),'[]'::jsonb),coalesce(sum(n),0)
      into v_distribution,v_distribution_total from grouped;
  else
    select count(*),count(*) filter(where creato_il is null or not isfinite(creato_il)),
      count(*) filter(where isfinite(creato_il) and creato_il>v_now)
      into v_population,v_missing,v_future from public.annuncio
      where eliminato_il is null and (p_metric='announcements' or stato_annuncio collate "C"='in_revisione');
    v_distribution_total:=v_population;
    if p_metric='announcements' then
      with months as (select generate_series(v_first,v_month,interval '1 month') m), monthly as (
        select date_trunc('month',creato_il at time zone 'Europe/Rome') m,count(*) n from public.annuncio
        where eliminato_il is null and isfinite(creato_il) and creato_il >= (v_first at time zone 'Europe/Rome') and creato_il<=v_now group by 1
      ) select jsonb_agg(jsonb_build_object('month',to_char(months.m,'YYYY-MM'),'count',coalesce(monthly.n,0)) order by months.m)
        into v_series from months left join monthly using(m);
      with grouped as (
        select case when stato_annuncio is null or btrim(stato_annuncio)='' then 'unspecified'
          when stato_annuncio collate "C" in ('pubblicato','in_revisione','rifiutato','in_attesa_pagamento') then stato_annuncio else 'other' end key,count(*) n
        from public.annuncio where eliminato_il is null group by 1
      ) select coalesce(jsonb_agg(jsonb_build_object('key',key,'count',n) order by key collate "C"),'[]'::jsonb) into v_distribution from grouped;
    else
      with buckets as (select * from (values ('0_2',1),('3_7',2),('8_30',3),('over_30',4),('unknown',5)) b(key,position)),
      grouped as (
        select case when creato_il is null or not isfinite(creato_il) or creato_il>v_now then 'unknown'
          when (v_now at time zone 'Europe/Rome')::date-(creato_il at time zone 'Europe/Rome')::date<=2 then '0_2'
          when (v_now at time zone 'Europe/Rome')::date-(creato_il at time zone 'Europe/Rome')::date<=7 then '3_7'
          when (v_now at time zone 'Europe/Rome')::date-(creato_il at time zone 'Europe/Rome')::date<=30 then '8_30'
          else 'over_30' end key,count(*) n from public.annuncio
        where eliminato_il is null and stato_annuncio collate "C"='in_revisione' group by 1
      ) select jsonb_agg(jsonb_build_object('key',b.key,'count',coalesce(g.n,0)) order by b.position)
        into v_age from buckets b left join grouped g using(key);
      with grouped as (
        select case when tipologia_annuncio is null or btrim(tipologia_annuncio)='' then 'unspecified'
          when tipologia_annuncio collate "C"=any(v_announcement_types) then tipologia_annuncio else 'other' end key,count(*) n
        from public.annuncio where eliminato_il is null and stato_annuncio collate "C"='in_revisione' group by 1
      ) select coalesce(jsonb_agg(jsonb_build_object('key',key,'count',n) order by key collate "C"),'[]'::jsonb) into v_distribution from grouped;
    end if;
  end if;
  if p_metric = 'users' then
    with grouped as (
      select to_char(u.registrato_il at time zone 'Europe/Rome','YYYY-MM') bucket,
        case when p.tipologia_principale is null or btrim(p.tipologia_principale)='' then 'unspecified'
          when p.tipologia_principale collate "C"=any(v_profile_types) then p.tipologia_principale else 'other' end category,
        count(*) n
      from public.utente u left join public.profilo p on p.uuid_utente=u.utente_uuid
      where u.tipologia_utente collate "C"='Utente' and u.registrato_il is not null and isfinite(u.registrato_il)
        and u.registrato_il >= (v_first at time zone 'Europe/Rome') and u.registrato_il<=v_now
      group by 1,2
    ), buckets as (
      select value->>'month' key,ordinality position from jsonb_array_elements(v_series) with ordinality
    ) select jsonb_agg(jsonb_build_object('key',b.key,'counts',coalesce(g.counts,'[]'::jsonb)) order by b.position)
      into v_breakdown from buckets b left join (
        select bucket,jsonb_agg(jsonb_build_object('key',category,'count',n) order by category collate "C") counts
        from grouped group by bucket
      ) g on g.bucket=b.key;
    v_result:=v_result||jsonb_build_object('breakdown',v_breakdown);
  end if;
  if p_metric in ('announcements','pending') then
    with source as (
      select case when p_metric='announcements' then to_char(creato_il at time zone 'Europe/Rome','YYYY-MM')
        when creato_il is null or not isfinite(creato_il) or creato_il>v_now then 'unknown'
        when (v_now at time zone 'Europe/Rome')::date-(creato_il at time zone 'Europe/Rome')::date<=2 then '0_2'
        when (v_now at time zone 'Europe/Rome')::date-(creato_il at time zone 'Europe/Rome')::date<=7 then '3_7'
        when (v_now at time zone 'Europe/Rome')::date-(creato_il at time zone 'Europe/Rome')::date<=30 then '8_30'
        else 'over_30' end bucket,
        case when p_metric='announcements' then
          case when stato_annuncio is null or btrim(stato_annuncio)='' then 'unspecified'
            when stato_annuncio collate "C" in ('pubblicato','in_revisione','rifiutato','in_attesa_pagamento') then stato_annuncio else 'other' end
        else case when tipologia_annuncio is null or btrim(tipologia_annuncio)='' then 'unspecified'
          when tipologia_annuncio collate "C"=any(v_announcement_types) then tipologia_annuncio else 'other' end end category
      from public.annuncio where eliminato_il is null and
        ((p_metric='announcements' and isfinite(creato_il) and creato_il >= (v_first at time zone 'Europe/Rome') and creato_il<=v_now)
          or (p_metric='pending' and stato_annuncio collate "C"='in_revisione'))
    ), grouped as (select bucket,category,count(*) n from source group by bucket,category),
    buckets as (select coalesce(value->>'month',value->>'key') key,ordinality position
      from jsonb_array_elements(case when p_metric='announcements' then v_series else v_age end) with ordinality)
    select jsonb_agg(jsonb_build_object('key',b.key,'counts',coalesce(g.counts,'[]'::jsonb)) order by b.position)
      into v_breakdown from buckets b left join (
        select bucket,jsonb_agg(jsonb_build_object('key',category,'count',n) order by category collate "C") counts
        from grouped group by bucket
      ) g on g.bucket=b.key;
    v_result:=v_result||jsonb_build_object('breakdown',v_breakdown);
  end if;
  v_result:=v_result||jsonb_build_object('available',true,'population',v_population,
    'excludedDates',jsonb_build_object('missingOrNonFinite',v_missing,'future',v_future),
    'distributionTotal',v_distribution_total,'distribution',v_distribution);
  if p_metric='pending' then return v_result||jsonb_build_object('age',v_age); end if;
  return v_result||jsonb_build_object('series',v_series,'period',jsonb_build_object(
    'from',to_char(v_first at time zone 'Europe/Rome' at time zone 'UTC','YYYY-MM-DD"T"HH24:MI:SS.US"Z"'),
    'to',to_char(v_now at time zone 'UTC','YYYY-MM-DD"T"HH24:MI:SS.US"Z"')));
end $$;


ALTER FUNCTION private.admin_get_home_chart_bridge_v1(p_metric text) OWNER TO postgres;

-- FUNCTION: private.admin_get_home_summary_bridge_v1()
CREATE FUNCTION private.admin_get_home_summary_bridge_v1() RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare v_users bigint; v_announcements bigint; v_pending bigint;
begin
  if current_setting('role',true) is distinct from 'authenticated' then
    raise exception using errcode='42501',message='ADMIN_ACCESS_DENIED';
  end if;
  perform private.require_admin_context_v1();
  select count(*) into v_users from public.utente
    where tipologia_utente collate "C"='Utente' and registrato_il is not null;
  select count(*),count(*) filter(where stato_annuncio collate "C"='in_revisione') into v_announcements,v_pending
    from public.annuncio where eliminato_il is null;
  return jsonb_build_object('asOf',to_char(statement_timestamp() at time zone 'UTC','YYYY-MM-DD"T"HH24:MI:SS.US"Z"'),
    'users',v_users,'announcements',v_announcements,'pending',v_pending,'profits',jsonb_build_object('available',false));
end $$;


ALTER FUNCTION private.admin_get_home_summary_bridge_v1() OWNER TO postgres;

-- FUNCTION: private.admin_insert_announcement_detail_v1(text, jsonb)
CREATE FUNCTION private.admin_insert_announcement_detail_v1(p_table text, p_values jsonb) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $_$
declare cols text;
begin
  if p_table<>all(array['annuncio_giocatore','annuncio_squadra_cerca_giocatore','annuncio_squadra_cerca_staff','annuncio_squadra_cerca_partita','annuncio_squadra_cerca_sponsor','annuncio_staff_sportivo','annuncio_arbitro','annuncio_torneo_evento','annuncio_campo_impianto','annuncio_servizi_consulenze','annuncio_creator']) then raise exception 'INVALID_DETAIL_TABLE'; end if;
  select string_agg(quote_ident(attname),',' order by attnum) into cols from pg_attribute
    where attrelid=to_regclass('public.'||p_table) and attnum>0 and not attisdropped and attidentity='' and attgenerated='' and p_values ? attname;
  if cols is null then raise exception 'DETAIL_MISSING'; end if;
  execute format('insert into public.%1$I(%2$s) select %2$s from jsonb_populate_record(null::public.%1$I,$1)',p_table,cols) using p_values;
end $_$;


ALTER FUNCTION private.admin_insert_announcement_detail_v1(p_table text, p_values jsonb) OWNER TO postgres;

-- FUNCTION: private.admin_invitations_v1(jsonb, uuid)
CREATE FUNCTION private.admin_invitations_v1(p_query jsonb, p_id uuid DEFAULT NULL::uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare q jsonb; items jsonb; more boolean; owner_row jsonb; begin
  if current_setting('role',true) is distinct from 'authenticated' then raise exception 'ADMIN_ACCESS_DENIED' using errcode='42501'; end if;
  perform private.require_admin_context_v1();
  q:=private.admin_community_query_v1(p_query,'invitations');
  if p_id is not null then
    select jsonb_build_object('id',u.utente_uuid,'email',u.indirizzo_email,'code',u.codice_invito,'total',count(i.invito_uuid),'pending',count(i.invito_uuid) filter(where not i.considerato))
    into owner_row from public.utente u left join public.invito i on i.uuid_invitante=u.utente_uuid and i.confermato_il is not null
    where u.utente_uuid=p_id and u.registrato_il is not null and u.codice_invito is not null group by u.utente_uuid;
    if owner_row is null then return null; end if;
    with candidates as materialized (
      select i.*,u.indirizzo_email from public.invito i join public.utente u on u.utente_uuid=i.uuid_invitato
      where i.uuid_invitante=p_id and i.confermato_il is not null
      order by i.confermato_il desc,i.invito_uuid desc limit 31 offset (q->>'offset')::integer
    ), projected as (
      select row_number() over(order by confermato_il desc,invito_uuid desc) n,jsonb_build_object('id',invito_uuid,'email',indirizzo_email,'registeredAt',registrato_il,'confirmedAt',confermato_il,'considered',considerato) item from candidates
    ) select coalesce(jsonb_agg(item order by n) filter(where n<=30),'[]'),coalesce(bool_or(n>30),false) into items,more from projected;
    return jsonb_build_object('owner',owner_row,'items',items,'hasMore',more);
  end if;
  with candidates as materialized (
    select u.utente_uuid,u.indirizzo_email,u.codice_invito,count(i.invito_uuid)::integer total,count(i.invito_uuid) filter(where not i.considerato)::integer pending
    from public.utente u left join public.invito i on i.uuid_invitante=u.utente_uuid and i.confermato_il is not null
    where u.registrato_il is not null and u.codice_invito is not null and
      (q->>'search'='' or position(q->>'search' in lower(coalesce(u.indirizzo_email,'')))>0 or lower(u.codice_invito)=q->>'search' or u.utente_uuid::text=q->>'search')
    group by u.utente_uuid having not coalesce((q->>'pending')::boolean,false) or count(i.invito_uuid) filter(where not i.considerato)>0
    order by lower(u.indirizzo_email) nulls last,u.utente_uuid limit 31 offset (q->>'offset')::integer
  ), projected as (
    select row_number() over(order by lower(indirizzo_email) nulls last,utente_uuid) n,jsonb_build_object('id',utente_uuid,'email',indirizzo_email,'code',codice_invito,'total',total,'pending',pending) item from candidates
  ) select coalesce(jsonb_agg(item order by n) filter(where n<=30),'[]'),coalesce(bool_or(n>30),false) into items,more from projected;
  return jsonb_build_object('items',items,'hasMore',more);
end $$;


ALTER FUNCTION private.admin_invitations_v1(p_query jsonb, p_id uuid) OWNER TO postgres;

-- FUNCTION: private.admin_list_audit_events_bridge_v1(jsonb)
CREATE FUNCTION private.admin_list_audit_events_bridge_v1(p_query jsonb) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $_$
declare
  v_filters jsonb;
  v_from text; v_to text; v_operator text; v_action text; v_outcome text;
  v_start timestamptz; v_end timestamptz;
  v_cursor jsonb; v_time timestamptz; v_id uuid; v_operator_id uuid; v_limit integer := 30;
  v_items jsonb; v_more boolean; v_last jsonb;
begin
  if current_setting('role', true) is distinct from 'authenticated' then
    raise exception using errcode = '42501', message = 'ADMIN_ACCESS_DENIED';
  end if;
  perform private.require_admin_context_v1();
  if p_query is null or jsonb_typeof(p_query) <> 'object' or
     exists (select 1 from jsonb_object_keys(p_query) k where k not in ('from','to','operator','action','outcome','limit','cursor')) then
    raise exception using errcode = '22023', message = 'INVALID_QUERY';
  end if;
  if exists (select 1 from jsonb_each(p_query) e where e.key in ('from','to','operator','action','outcome') and jsonb_typeof(e.value) <> 'string') then
    raise exception using errcode = '22023', message = 'INVALID_QUERY';
  end if;
  v_from := coalesce(p_query->>'from',''); v_to := coalesce(p_query->>'to','');
  v_operator := lower(btrim(coalesce(p_query->>'operator','')));
  v_action := coalesce(p_query->>'action',''); v_outcome := coalesce(p_query->>'outcome','');
  if v_operator <> '' and v_operator <> 'unknown' and
     v_operator !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' and
     (length(v_operator)>254 or v_operator !~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$') then
    raise exception using errcode = '22023', message = 'INVALID_QUERY';
  end if;
  if v_action <> '' and v_action not in ('auth.login','auth.logout','auth.access_denied','announcement.approve','announcement.reject','announcement.hide','announcement.show','announcement.trash','announcement.restore','announcement.export','report.update','invitation.consider','profile.verify','profile.unverify','profile.hide','profile.show','distribution.save','distribution.channel_save','announcement.create','announcement.whatsapp_export') or
     v_outcome not in ('','success','failure') then
    raise exception using errcode = '22023', message = 'INVALID_QUERY';
  end if;
  if v_operator ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then
    v_operator_id := v_operator::uuid;
  end if;
  begin
    if v_from <> '' then
      if v_from !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' or v_from < '0001-01-01' or to_char(v_from::date,'YYYY-MM-DD') <> v_from then raise exception 'date'; end if;
      v_start := v_from::date::timestamp at time zone 'Europe/Rome';
    end if;
    if v_to <> '' then
      if v_to !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' or v_to < '0001-01-01' or to_char(v_to::date,'YYYY-MM-DD') <> v_to then raise exception 'date'; end if;
      v_end := (v_to::date + 1)::timestamp at time zone 'Europe/Rome';
    end if;
    if v_from <> '' and v_to <> '' and v_from > v_to then raise exception 'date'; end if;
    if p_query ? 'limit' then
      if jsonb_typeof(p_query->'limit') <> 'number' or (p_query->>'limit') !~ '^[0-9]+$' then raise exception 'limit'; end if;
      v_limit := (p_query->>'limit')::integer;
      if v_limit < 1 or v_limit > 30 then raise exception 'limit'; end if;
    end if;
  exception when others then raise exception using errcode = '22023', message = 'INVALID_QUERY'; end;
  v_filters := jsonb_build_object('from',v_from,'to',v_to,'operator',v_operator,'action',v_action,'outcome',v_outcome);
  v_cursor := p_query->'cursor';
  if v_cursor is not null and v_cursor <> 'null'::jsonb then
    begin
      if jsonb_typeof(v_cursor) <> 'object' or
         (select count(*) from jsonb_object_keys(v_cursor)) <> 4 or
         v_cursor->'v' is distinct from '1'::jsonb or v_cursor->'filters' is distinct from v_filters or
         jsonb_typeof(v_cursor->'id') is distinct from 'string' or
         jsonb_typeof(v_cursor->'occurredAt') is distinct from 'string' or
         (v_cursor->>'id') !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' or
         (v_cursor->>'occurredAt') !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}\.[0-9]{6}Z$' then raise exception 'cursor'; end if;
      v_time := (v_cursor->>'occurredAt')::timestamptz; v_id := (v_cursor->>'id')::uuid;
      if to_char(v_time at time zone 'UTC','YYYY-MM-DD"T"HH24:MI:SS.US"Z"') <> v_cursor->>'occurredAt' then raise exception 'cursor'; end if;
    exception when others then raise exception using errcode = '22023', message = 'INVALID_QUERY'; end;
  end if;
  -- A single bounded query, including identity resolution. Never one query per row.
  with candidates as materialized (
    select e.event_uuid, e.occurred_at, e.action, e.outcome, e.actor_auth_user_uuid, e.actor_utente_uuid, u.email
    from private.admin_audit_event_v1 e left join auth.users u on u.id = e.actor_auth_user_uuid
    where (v_start is null or e.occurred_at >= v_start) and (v_end is null or e.occurred_at < v_end)
      and (v_action = '' or e.action = v_action) and (v_outcome = '' or e.outcome = v_outcome)
      and (v_operator = '' or
        (v_operator = 'unknown' and e.actor_auth_user_uuid is null and e.actor_utente_uuid is null) or
        e.actor_auth_user_uuid = v_operator_id or e.actor_utente_uuid = v_operator_id or lower(u.email) = v_operator)
      and (v_time is null or (e.occurred_at,e.event_uuid) < (v_time,v_id))
    order by e.occurred_at desc, e.event_uuid desc limit v_limit + 1
  ), numbered as (
    select *, row_number() over(order by occurred_at desc,event_uuid desc) n from candidates
  ) select coalesce(jsonb_agg(jsonb_build_object(
      'id',event_uuid,'occurredAt',to_char(occurred_at at time zone 'UTC','YYYY-MM-DD"T"HH24:MI:SS.US"Z"'),
      'action',action,'outcome',outcome,'actor',jsonb_build_object('authId',actor_auth_user_uuid,'userId',actor_utente_uuid,'email',email)
    ) order by occurred_at desc,event_uuid desc) filter(where n <= v_limit),'[]'::jsonb), coalesce(bool_or(n > v_limit),false)
    into v_items,v_more from numbered;
  v_last := v_items->(jsonb_array_length(v_items)-1);
  return jsonb_build_object('items',v_items,'hasMore',v_more,'nextCursor',case when v_more then
    jsonb_build_object('v',1,'filters',v_filters,'id',v_last->'id','occurredAt',v_last->'occurredAt') else null end);
end;
$_$;


ALTER FUNCTION private.admin_list_audit_events_bridge_v1(p_query jsonb) OWNER TO postgres;

-- FUNCTION: private.admin_moderate_profile_v1(uuid, text, text, integer, text)
CREATE FUNCTION private.admin_moderate_profile_v1(p_id uuid, p_type text, p_operation text, p_version integer, p_reason text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare actor record; s public.profile_type_state; event_id uuid; k text; before_value boolean; after_value boolean; reason text:=nullif(btrim(p_reason),''); begin
  if current_setting('role',true) is distinct from 'authenticated' then raise exception 'ADMIN_ACCESS_DENIED' using errcode='42501'; end if;
  select * into strict actor from private.require_admin_context_v1();
  if p_operation is null or p_operation not in ('verify','unverify','hide','show') or p_version is null or p_version<0
    or (p_operation in ('hide','unverify') and reason is null) or length(reason)>1000 or (p_operation in ('verify','show') and reason is not null) then raise exception 'INVALID_INPUT' using errcode='22023'; end if;
  select * into s from public.profile_type_state where profile_id=p_id and profile_type=p_type for update;
  if not found or private.admin_profile_item_v1(p_id,p_type) is null then return jsonb_build_object('status','not_found'); end if;
  if s.version<>p_version then return jsonb_build_object('status','conflict'); end if;
  k:=case when p_operation in ('verify','unverify') then 'verified' else 'hidden' end;
  before_value:=case when k='verified' then s.verified_at is not null else s.admin_hidden end;
  after_value:=p_operation in ('verify','hide');
  if before_value=after_value then return jsonb_build_object('status','ok','id',p_id,'changed',false); end if;
  update public.profile_type_state set verified_at=case when k='verified' then case when after_value then statement_timestamp() end else verified_at end,
    verification_revoked=case when k='verified' then not after_value else verification_revoked end,
    admin_hidden=case when k='hidden' then after_value else admin_hidden end,version=version+1,updated_at=statement_timestamp() where profile_id=p_id and profile_type=p_type;
  event_id:=private.append_admin_audit_event_v1(actor.auth_user_uuid,actor.utente_uuid,'profile.'||p_operation,'profile',p_id,'success',gen_random_uuid(),reason,null,
    jsonb_build_object(k,jsonb_build_object('before',before_value,'after',after_value)),jsonb_build_object('profile_type',p_type));
  return jsonb_build_object('status','ok','id',p_id,'changed',true,'eventId',event_id);
end $$;


ALTER FUNCTION private.admin_moderate_profile_v1(p_id uuid, p_type text, p_operation text, p_version integer, p_reason text) OWNER TO postgres;

-- FUNCTION: private.admin_moderation_capabilities_v1(jsonb, jsonb)
CREATE FUNCTION private.admin_moderation_capabilities_v1(p_snapshot jsonb, p_detail jsonb) RETURNS jsonb
    LANGUAGE plpgsql STABLE
    SET search_path TO ''
    AS $$
declare b jsonb:=p_snapshot->'base'; status text:=b->>'stato_annuncio'; complete boolean;
  operation text; reason text; caps jsonb:='{}';
begin
  complete:=(p_detail->>'complete')::boolean;
  foreach operation in array array['approve','reject','hide','show','trash','restore'] loop
    reason:=null;
    if operation in ('trash','restore') and not coalesce((select enabled from private.admin_trash_release_v1 where singleton),false) then reason:='TRASH_NOT_ENABLED';
    elsif operation='trash' and b->>'eliminato_il' is not null then reason:='ALREADY_TRASHED';
    elsif operation='restore' and b->>'eliminato_il' is null then reason:='NOT_TRASHED';
    elsif operation not in ('trash','restore') and b->>'eliminato_il' is not null then reason:='IN_TRASH';
    elsif operation in ('approve','reject') and status is distinct from 'in_revisione' then reason:='REVIEW_REQUIRED';
    elsif operation='hide' and b->'nascosto'='true'::jsonb then reason:='ALREADY_HIDDEN';
    elsif operation='show' and b->'nascosto' is distinct from 'true'::jsonb then reason:='NOT_HIDDEN';
    elsif operation='show' and (status is null or status not in ('in_revisione','pubblicato','rifiutato')) then reason:='PAYMENT_OR_STATE_PENDING';
    elsif operation in ('approve','show') then
      if not complete then reason:='INCOMPLETE_CONTENT';
      elsif b->>'tipologia_annuncio'='annuncio_servizi_consulenze' and jsonb_array_length(p_snapshot->'locations')=0 then reason:='REGIONS_REQUIRED';
      elsif b->>'tipologia_annuncio'='annuncio_servizi_consulenze' and exists (
        select 1 from jsonb_array_elements(p_snapshot->'locations') location
        where not exists(select 1 from public.restricted_profile_access access
          where access.profile_id=(b->>'autore_annuncio')::uuid and access.profile_type='servizi-consulenze'
            and location->>'regione'=any(access.allowed_regions))
      ) then reason:='REGIONS_NOT_ALLOWED';
      elsif operation='approve' and b->>'livello_annuncio'='prioritario' and not exists (
        select 1 from private.announcement_submission s where s.announcement_id=(b->>'uuid')::uuid
          and s.requested_visibility='prioritario' and s.paid_at is not null and s.refund_required_at is null and s.refunded_at is null
      ) then reason:='PAYMENT_REQUIRED';
      end if;
    end if;
    caps:=caps||jsonb_build_object(operation,jsonb_build_object('allowed',reason is null,'reason',reason));
  end loop;
  return caps;
end $$;


ALTER FUNCTION private.admin_moderation_capabilities_v1(p_snapshot jsonb, p_detail jsonb) OWNER TO postgres;

-- FUNCTION: private.admin_people_query_v1(jsonb, text)
CREATE FUNCTION private.admin_people_query_v1(p_query jsonb, p_kind text) RETURNS jsonb
    LANGUAGE plpgsql IMMUTABLE
    SET search_path TO ''
    AS $_$
declare q jsonb:=coalesce(p_query,'{}'); k text; v text; n integer; begin
  if jsonb_typeof(q)<>'object' then raise exception 'INVALID_QUERY' using errcode='22023'; end if;
  for k in select jsonb_object_keys(q) loop
    if k<>all(case when p_kind='users' then array['search','offset','registration','confirmation','from','to','excludedDomains'] else array['search','offset','type','region','verification','visibility','ownership','user','sort'] end)
      or (k<>'offset' and jsonb_typeof(q->k)<>'string') or (k='offset' and (jsonb_typeof(q->k)<>'number' or (q->>k)!~'^(0|[1-9][0-9]{0,6})$')) then raise exception 'INVALID_QUERY' using errcode='22023'; end if;
  end loop;
  if p_kind='users' and coalesce(q->>'excludedDomains','')<>'' then
    if length(q->>'excludedDomains')>12700 or cardinality(string_to_array(q->>'excludedDomains',','))>50 then
      raise exception 'INVALID_QUERY' using errcode='22023';
    end if;
    foreach v in array string_to_array(q->>'excludedDomains',',') loop
      if length(v)>253 or v<>lower(btrim(v)) or v!~'^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?(\.[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?)+$' then
        raise exception 'INVALID_QUERY' using errcode='22023';
      end if;
    end loop;
  end if;
  n:=coalesce((q->>'offset')::integer,0);
  if n>999990 or n%30<>0 or length(coalesce(q->>'search',''))>200 or length(coalesce(q->>'region',''))>100
    or coalesce(q->>'registration','all') not in ('all','complete','incomplete') or coalesce(q->>'confirmation','all') not in ('all','confirmed','unconfirmed')
    or coalesce(q->>'verification','all') not in ('all','verified','unverified') or coalesce(q->>'visibility','all') not in ('all','public','private','obscured')
    or coalesce(q->>'sort','newest') not in ('newest','oldest','announcements','followers')
    or coalesce(q->>'ownership','all') not in ('all','linked','unlinked')
    or coalesce(q->>'type','all') not in ('all','giocatore','squadra','staff-sportivo','arbitro','torneo-evento','campi-impianti-sportivi','servizi-consulenze','creators')
    or (coalesce(q->>'user','')<>'' and (q->>'user')!~'^[a-f0-9]{8}(-[a-f0-9]{4}){3}-[a-f0-9]{12}$') then raise exception 'INVALID_QUERY' using errcode='22023'; end if;
  foreach k in array array['from','to'] loop
    v:=coalesce(q->>k,'');
    if v<>'' then begin
      if v!~'^[0-9]{4}-[0-9]{2}-[0-9]{2}$' or v<'0001-01-01' or to_char(v::date,'YYYY-MM-DD')<>v then raise exception 'date'; end if;
    exception when others then raise exception 'INVALID_QUERY' using errcode='22023'; end; end if;
  end loop;
  if coalesce(q->>'from','')<>'' and coalesce(q->>'to','')<>'' and q->>'from'>q->>'to' then raise exception 'INVALID_QUERY' using errcode='22023'; end if;
  return q||jsonb_build_object('search',lower(btrim(coalesce(q->>'search',''))),'offset',n);
end $_$;


ALTER FUNCTION private.admin_people_query_v1(p_query jsonb, p_kind text) OWNER TO postgres;

-- FUNCTION: private.admin_people_read_v1(text, jsonb, uuid, text)
CREATE FUNCTION private.admin_people_read_v1(p_kind text, p_query jsonb, p_id uuid DEFAULT NULL::uuid, p_type text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    SET "TimeZone" TO 'UTC'
    AS $$
declare q jsonb; result jsonb; items jsonb; more boolean; begin
  if current_setting('role',true) is distinct from 'authenticated' then raise exception 'ADMIN_ACCESS_DENIED' using errcode='42501'; end if;
  perform private.require_admin_context_v1();
  q:=private.admin_people_query_v1(p_query,p_kind);
  if p_kind='profiles' then
    if p_id is not null then return private.admin_profile_item_v1(p_id,p_type,true); end if;
    with candidates as materialized (
      select p.uuid,r.profile_type,p.creato_il,
        case q->>'sort' when 'announcements' then (private.admin_profile_metrics_v1(p.uuid,r.profile_type)->>'publicAnnouncementCount')::bigint
          when 'followers' then (private.admin_profile_metrics_v1(p.uuid,r.profile_type)->>'followerCount')::bigint else 0 end score from private.admin_profile_rows_v1() r
      join public.profilo p on p.uuid=r.profile_id join public.profile_type_state s on s.profile_id=r.profile_id and s.profile_type=r.profile_type
      left join public.utente u on u.utente_uuid=p.uuid_utente left join auth.users a on a.id=u.auth_user_uuid
      where (u.utente_uuid is null or u.tipologia_utente='Utente')
        and (coalesce(q->>'type','all')='all' or r.profile_type=q->>'type')
        and (coalesce(q->>'user','')='' or p.uuid_utente::text=q->>'user')
        and (coalesce(q->>'ownership','all')='all' or (q->>'ownership'='linked')=(p.uuid_utente is not null))
        and (coalesce(q->>'verification','all')='all' or (q->>'verification'='verified')=(s.verified_at is not null))
        and (coalesce(q->>'visibility','all')='all' or q->>'visibility'=case when s.admin_hidden then 'obscured' when p.nascosto or coalesce((r.child->>'nascosto')::boolean,true) or p.uuid_utente is null then 'private' else 'public' end)
        and (coalesce(q->>'region','')='' or exists(select 1 from public.localita_profilo l where l.uuid_profilo=p.uuid and l.sottoprofilo=r.profile_type and l.regione=q->>'region'))
        and (q->>'search'='' or p.uuid::text=q->>'search' or p.uuid_utente::text=q->>'search'
          or position(q->>'search' in lower(coalesce(a.email,u.indirizzo_email,'')))>0
          or position(q->>'search' in lower(concat_ws(' ',r.child->>'nome',r.child->>'cognome',r.child->>'nome_societa',r.child->>'nome_organizzazione',r.child->>'nome_creator')))>0)
      order by case when q->>'sort'='oldest' then p.creato_il end asc, score desc,p.creato_il desc,p.uuid desc,r.profile_type limit 31 offset (q->>'offset')::integer
    ), projected as (select row_number() over(order by case when q->>'sort'='oldest' then creato_il end asc,score desc,creato_il desc,uuid desc,profile_type) n,private.admin_profile_item_v1(uuid,profile_type) item from candidates)
    select coalesce(jsonb_agg(item order by n) filter(where n<=30),'[]'),coalesce(bool_or(n>30),false) into items,more from projected;
  else
    with candidates as materialized (
      select u.*,a.email auth_email,a.email_confirmed_at from public.utente u left join auth.users a on a.id=u.auth_user_uuid
      where u.tipologia_utente='Utente' and (p_id is null or u.utente_uuid=p_id) and (p_id is not null or (
        (coalesce(q->>'registration','all')='all' or (q->>'registration'='complete')=(u.registrato_il is not null))
        and (coalesce(q->>'confirmation','all')='all' or (q->>'confirmation'='confirmed')=(a.email_confirmed_at is not null))
        and (coalesce(q->>'excludedDomains','')='' or position('@' in coalesce(a.email,u.indirizzo_email,''))=0 or lower(split_part(coalesce(a.email,u.indirizzo_email,''),'@',2))<>all(string_to_array(q->>'excludedDomains',',')))
        and (coalesce(q->>'from','')='' or u.creato_il>=((q->>'from')::date::timestamp at time zone 'Europe/Rome'))
        and (coalesce(q->>'to','')='' or u.creato_il<(((q->>'to')::date+1)::timestamp at time zone 'Europe/Rome'))
        and (q->>'search'='' or u.utente_uuid::text=q->>'search' or u.auth_user_uuid::text=q->>'search'
          or position(q->>'search' in lower(coalesce(a.email,u.indirizzo_email,'')))>0 or position(q->>'search' in coalesce(u.num_telefono,''))>0)))
      order by u.creato_il desc,u.utente_uuid desc limit 31 offset case when p_id is not null then 0 else (q->>'offset')::integer end
    ), projected as (
      select row_number() over(order by creato_il desc,utente_uuid desc) n,jsonb_build_object('id',utente_uuid,'email',coalesce(auth_email,indirizzo_email),
        'createdAt',creato_il,'registeredAt',registrato_il,'confirmedAt',email_confirmed_at,
        'profileCount',(select count(*) from private.admin_profile_rows_v1() r join public.profilo p on p.uuid=r.profile_id where p.uuid_utente=c.utente_uuid))
        ||case when p_id is not null then jsonb_build_object('authId',auth_user_uuid,'phone',num_telefono,'newsletter',consenso_newsletter,'newsletterUpdatedAt',consenso_newsletter_aggiornato_il,
          'legalAcceptedAt',informative_accettate_il,'termsVersion',versione_termini,'privacyVersion',versione_privacy,'cookieVersion',versione_cookie_policy,
          'profiles',coalesce((select jsonb_agg(private.admin_profile_item_v1(r.profile_id,r.profile_type) order by r.profile_type) from private.admin_profile_rows_v1() r join public.profilo p on p.uuid=r.profile_id where p.uuid_utente=c.utente_uuid),'[]')) else '{}'::jsonb end item
      from candidates c
    ) select coalesce(jsonb_agg(item order by n) filter(where n<=30),'[]'),coalesce(bool_or(n>30),false) into items,more from projected;
    if p_id is not null then return items->0; end if;
  end if;
  return jsonb_build_object('items',items,'hasMore',more);
end $$;


ALTER FUNCTION private.admin_people_read_v1(p_kind text, p_query jsonb, p_id uuid, p_type text) OWNER TO postgres;

-- FUNCTION: private.admin_profile_item_v1(uuid, text, boolean)
CREATE FUNCTION private.admin_profile_item_v1(p_id uuid, p_type text, p_detail boolean DEFAULT false) RETURNS jsonb
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
  select jsonb_build_object('id',p.uuid::text||':'||r.profile_type,'profileId',p.uuid,'type',r.profile_type,
    'name',coalesce(nullif(btrim(coalesce(r.child->>'nome_societa',r.child->>'nome_organizzazione',r.child->>'nome_creator',concat_ws(' ',r.child->>'nome',r.child->>'cognome'))),''),'Profilo senza nome'),
    'userId',p.uuid_utente,'email',coalesce(a.email,u.indirizzo_email),'verifiedAt',s.verified_at,'adminHidden',s.admin_hidden,'version',s.version,
    'visibility',case when s.admin_hidden then 'obscured' when p.nascosto or coalesce((r.child->>'nascosto')::boolean,true) or p.uuid_utente is null then 'private' else 'public' end,
    'locations',coalesce((select jsonb_agg(jsonb_build_object('region',l.regione,'city',l.citta) order by l.id) from public.localita_profilo l where l.uuid_profilo=p.uuid and l.sottoprofilo=r.profile_type and (l.id_sottoprofilo is null or l.id_sottoprofilo=(r.child->>'id')::bigint)),'[]'))
    ||case when p_detail then jsonb_build_object('fields',coalesce((select jsonb_object_agg(key,value) from jsonb_each(r.child) where key=any(array[
      'nome','cognome','nome_societa','nome_organizzazione','nome_creator','nominativo_anonimo','anno_nascita','mese_nascita','giorno_nascita','sport_principale','tipologie_sport','presentazione',
      'disponibilita','ruoli_sport','categoria_attuale','genere','nazionalita','altezza','peso','piede_principale','squadra_attuale_nome','squadra_attuale_categoria','squadra_attuale_torneo','squadra_attuale_dal',
      'storico_carriera','figure_professionali','lista_esperienze','qualifiche_licenze','tipologia_contenuti','specializzazioni','presentazione_servizi','sede_professionista',
      'contatto_email','contatto_telefono','indirizzo','orari','costo_partenza','servizi_inclusi','info_aggiuntive','torneo_attuale_nome'])),'{}'),
      'announcementCount',(select count(*) from public.annuncio x where x.autore_annuncio=p.uuid and private.profile_type_for_announcement_v1(x.tipologia_annuncio)=r.profile_type and x.eliminato_il is null)) ||private.admin_profile_metrics_v1(p_id,p_type) else '{}'::jsonb end
  from private.admin_profile_rows_v1() r join public.profilo p on p.uuid=r.profile_id
  join public.profile_type_state s on s.profile_id=r.profile_id and s.profile_type=r.profile_type
  left join public.utente u on u.utente_uuid=p.uuid_utente left join auth.users a on a.id=u.auth_user_uuid
  where r.profile_id=p_id and r.profile_type=p_type and (u.utente_uuid is null or u.tipologia_utente='Utente');
$$;


ALTER FUNCTION private.admin_profile_item_v1(p_id uuid, p_type text, p_detail boolean) OWNER TO postgres;

-- FUNCTION: private.admin_profile_metrics_v1(uuid, text)
CREATE FUNCTION private.admin_profile_metrics_v1(p_id uuid, p_type text) RETURNS jsonb
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
  select jsonb_build_object(
    'publicAnnouncementCount',(select count(distinct coalesce(x.gruppo_pubblicazione,x.uuid)) from public.annuncio x
      where x.autore_annuncio=p_id and private.profile_type_for_announcement_v1(x.tipologia_annuncio)=p_type
      and x.eliminato_il is null and not x.profile_admin_hidden and x.stato_annuncio='pubblicato' and not x.nascosto and not x.privato
      and (x.tipologia_annuncio<>'annuncio_servizi_consulenze' or exists(select 1 from public.localita_annuncio l where l.uuid_annuncio=x.uuid))),
    'followerCount',(select count(*) from public.profilo_follow f where f.uuid_profilo_seguito=p_id and f.sottoprofilo_seguito=p_type));
$$;


ALTER FUNCTION private.admin_profile_metrics_v1(p_id uuid, p_type text) OWNER TO postgres;

-- FUNCTION: private.admin_profile_rows_v1()
CREATE FUNCTION private.admin_profile_rows_v1() RETURNS TABLE(profile_id uuid, profile_type text, child jsonb)
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$select uuid_profilo,'giocatore'::text,to_jsonb(s) from public.profilo_giocatore s union all select uuid_profilo,'squadra'::text,to_jsonb(s) from public.profilo_squadra s union all select uuid_profilo,'staff-sportivo'::text,to_jsonb(s) from public.profilo_staff_sportivo s union all select uuid_profilo,'arbitro'::text,to_jsonb(s) from public.profilo_arbitro s union all select uuid_profilo,'torneo-evento'::text,to_jsonb(s) from public.profilo_torneo_evento s union all select uuid_profilo,'campi-impianti-sportivi'::text,to_jsonb(s) from public.profilo_campi_impianti s union all select uuid_profilo,'servizi-consulenze'::text,to_jsonb(s) from public.profilo_servizi_consulenze s union all select uuid_profilo,'creators'::text,to_jsonb(s) from public.profilo_creator s$$;


ALTER FUNCTION private.admin_profile_rows_v1() OWNER TO postgres;

-- FUNCTION: private.admin_reports_v1(jsonb, uuid)
CREATE FUNCTION private.admin_reports_v1(p_query jsonb, p_id uuid DEFAULT NULL::uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare q jsonb; items jsonb; more boolean; result jsonb; begin
  if current_setting('role',true) is distinct from 'authenticated' then raise exception 'ADMIN_ACCESS_DENIED' using errcode='42501'; end if;
  perform private.require_admin_context_v1();
  q:=private.admin_community_query_v1(p_query,'reports');
  with candidates as materialized (
    select s.*,u.indirizzo_email reporter_email,editor.indirizzo_email editor_email,
      case when s.uuid_annuncio is not null then 'annuncio' else 'profilo' end target_kind,
      coalesce(s.uuid_annuncio,s.uuid_profilo) target_id,
      case when s.uuid_annuncio is not null then coalesce(nullif(btrim(a.titolo_annuncio),''),'Annuncio senza titolo') else 'Profilo' end target_title
    from private.segnalazioni s left join public.annuncio a on a.uuid=s.uuid_annuncio
      left join public.utente u on u.utente_uuid=s.uuid_utente_segnalatore
      left join public.utente editor on editor.utente_uuid=s.aggiornata_da
    where (p_id is null or s.admin_uuid=p_id) and (p_id is not null or (
      (coalesce(q->>'status','all')='all' or s.stato=q->>'status' or (coalesce(q->>'status','all')='active' and s.stato in ('open','working')))
      and (coalesce(q->>'target','all')='all' or (q->>'target'='annuncio' and s.uuid_annuncio is not null) or (q->>'target'='profilo' and s.uuid_profilo is not null))
      and (coalesce(q->>'from','')='' or s.creato_il >= ((q->>'from')::date::timestamp at time zone 'Europe/Rome'))
      and (coalesce(q->>'to','')='' or s.creato_il < (((q->>'to')::date+1)::timestamp at time zone 'Europe/Rome'))
      and (q->>'search'='' or lower(coalesce(s.uuid_annuncio,s.uuid_profilo)::text)=q->>'search' or s.admin_uuid::text=q->>'search'
        or position(q->>'search' in lower(coalesce(u.indirizzo_email,'')))>0)))
    order by s.creato_il desc,s.admin_uuid desc limit 31 offset case when p_id is null then (q->>'offset')::integer else 0 end
  ), projected as (
    select row_number() over(order by creato_il desc,admin_uuid desc) n,jsonb_build_object(
      'id',admin_uuid,'number',id::text,'createdAt',creato_il,'targetKind',target_kind,'targetId',target_id,'title',target_title,
      'reporterEmail',reporter_email,'reason',motivazione,'status',stato,'version',versione,
      'note',case when p_id is not null then nota_interna else '' end,'updatedAt',aggiornata_il,'updatedBy',coalesce(editor_email,aggiornata_da::text),
      'profileTypes',case when p_id is not null and uuid_profilo is not null then (select coalesce(jsonb_agg(t),'[]') from (
        select 'giocatore' t where exists(select 1 from public.profilo_giocatore where uuid_profilo=candidates.uuid_profilo)
        union all select 'squadra' where exists(select 1 from public.profilo_squadra where uuid_profilo=candidates.uuid_profilo)
        union all select 'staff-sportivo' where exists(select 1 from public.profilo_staff_sportivo where uuid_profilo=candidates.uuid_profilo)
        union all select 'arbitro' where exists(select 1 from public.profilo_arbitro where uuid_profilo=candidates.uuid_profilo)
        union all select 'torneo-evento' where exists(select 1 from public.profilo_torneo_evento where uuid_profilo=candidates.uuid_profilo)
        union all select 'campi-impianti-sportivi' where exists(select 1 from public.profilo_campi_impianti where uuid_profilo=candidates.uuid_profilo)
        union all select 'servizi-consulenze' where exists(select 1 from public.profilo_servizi_consulenze where uuid_profilo=candidates.uuid_profilo)
        union all select 'creators' where exists(select 1 from public.profilo_creator where uuid_profilo=candidates.uuid_profilo)
      ) kinds) else '[]'::jsonb end) item from candidates
  ) select coalesce(jsonb_agg(item order by n) filter(where n<=30),'[]'),coalesce(bool_or(n>30),false) into items,more from projected;
  if p_id is not null then return items->0; end if;
  return jsonb_build_object('items',items,'hasMore',more);
end $$;


ALTER FUNCTION private.admin_reports_v1(p_query jsonb, p_id uuid) OWNER TO postgres;

-- FUNCTION: private.admin_review_issues_v1(jsonb)
CREATE FUNCTION private.admin_review_issues_v1(p_detail jsonb) RETURNS jsonb
    LANGUAGE plpgsql IMMUTABLE
    SET search_path TO ''
    AS $_$
declare issues jsonb:=p_detail->'issues'; row jsonb; field text; kind text; value jsonb;
  s text; days text[]; invalid boolean;
begin
  for row in select x.value from jsonb_array_elements(p_detail->'contacts') x loop
    s:=btrim(row->>'value');
    if not coalesce(case row->>'kind'
      when 'email' then private.admin_utf16_length_v1(s)<=254 and s ~ '^[^@\s?&#]+@[^@\s?&#]+\.[^@\s?&#]+$'
      when 'telefono' then length(s)<=40 and s ~ '^[+0-9().\s-]+$' and length(regexp_replace(s,'[^0-9]','','g')) between 6 and 20
      else false end,false) then issues:=issues||'"INVALID_CONTACT"'::jsonb; end if;
  end loop;
  for row in select x.value from jsonb_array_elements(p_detail->'links') x loop
    if not private.admin_review_url_valid_v1(row->>'value') then issues:=issues||'"UNSAFE_LINK"'::jsonb; end if;
  end loop;
  for row in select x.value from jsonb_array_elements(p_detail->'media') x loop
    if not private.admin_announcement_image_path_valid_v1(row->>'value',row->>'mimeType')
      and not private.admin_review_url_valid_v1(row->>'value') then issues:=issues||'"UNSAFE_MEDIA"'::jsonb; end if;
  end loop;
  for field,kind in select f.key,f.value from jsonb_each_text(coalesce(private.admin_announcement_detail_spec_v1(p_detail#>>'{summary,type}'),'{}')) f loop
    value:=p_detail#>array['content','fields',field]; invalid:=false;
    if value='null'::jsonb then continue; end if;
    if kind='text' then invalid:=char_length(value#>>'{}')>5000;
    elsif kind='history' then
      for row in select x.value from jsonb_array_elements(value) x loop
        invalid:=invalid or coalesce((row->>'periodoDa')<>'' and (row->>'periodoDa') !~ '^(19|20)[0-9]{2}$',false)
          or coalesce((row->>'periodoA')<>'' and (row->>'periodoA')<>'oggi' and (row->>'periodoA') !~ '^(19|20)[0-9]{2}$',false)
          or coalesce((row->>'stato')<>'' and (row->>'stato') not in ('non-specificare','in-corso','conseguito'),false);
      end loop;
    elsif kind='schedule' then
      days:=array[]::text[];
      for row in select x.value from jsonb_array_elements(value) x loop
        s:=row->>'giorno';
        invalid:=invalid or s is null or s not in ('lunedi','martedi','mercoledi','giovedi','venerdi','sabato','domenica')
          or s=any(days) or row->>'attivo' is null
          or coalesce((row->>'dalle')<>'' and (row->>'dalle') !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$',false)
          or coalesce((row->>'alle')<>'' and (row->>'alle') !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$',false);
        days:=array_append(days,s);
      end loop;
    end if;
    if invalid then issues:=issues||jsonb_build_array('INVALID_FIELD:'||field); end if;
  end loop;
  return (select coalesce(jsonb_agg(distinct v),'[]') from jsonb_array_elements(issues) v);
end $_$;


ALTER FUNCTION private.admin_review_issues_v1(p_detail jsonb) OWNER TO postgres;

-- FUNCTION: private.admin_review_url_valid_v1(text)
CREATE FUNCTION private.admin_review_url_valid_v1(p_value text) RETURNS boolean
    LANGUAGE plpgsql IMMUTABLE
    SET search_path TO ''
    AS $_$
declare v text:=btrim(p_value); m text[]; host text; label text; address inet;
begin
  if p_value is null or private.admin_utf16_length_v1(p_value)>2048 or p_value ~ '[[:cntrl:]]'
    or strpos(p_value,chr(92))>0 then return false; end if;
  m:=regexp_match(v,'^https?://(\[[^]]+\]|[A-Za-z0-9_.-]+)(:([0-9]+))?([/?#]|$)','i');
  if m is null then return false; end if;
  if m[3] is not null and (length(m[3])>5 or m[3]::integer>65535) then return false; end if;
  host:=m[1];
  if left(host,1)='[' then
    if substring(host from 2 for length(host)-2) !~ '^[0-9A-Fa-f:.]+$' then return false; end if;
    begin address:=substring(host from 2 for length(host)-2)::inet;
      return family(address)=6;
    exception when invalid_text_representation then return false; end;
  end if;
  if host ~ '(^|\.)([0-9]+|0[xX][0-9A-Fa-f]+)\.?$' then
    begin address:=host::inet;
      return family(address)=4 and host=host(address);
    exception when invalid_text_representation then return false; end;
  end if;
  if length(host)>253 then return false; end if;
  foreach label in array string_to_array(rtrim(host,'.'),'.') loop
    if length(label)=0 or length(label)>63 then return false; end if;
  end loop;
  return true;
end $_$;


ALTER FUNCTION private.admin_review_url_valid_v1(p_value text) OWNER TO postgres;

-- FUNCTION: private.admin_update_report_v1(uuid, text, text, integer)
CREATE FUNCTION private.admin_update_report_v1(p_id uuid, p_status text, p_note text, p_version integer) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare actor record; s private.segnalazioni; correlation uuid:=gen_random_uuid(); event_id uuid; begin
  if current_setting('role',true) is distinct from 'authenticated' then raise exception 'ADMIN_ACCESS_DENIED' using errcode='42501'; end if;
  select * into strict actor from private.require_admin_context_v1();
  if p_status is null or p_status not in ('open','working','resolved','archived') or p_note is null or char_length(p_note)>1000 or p_version is null or p_version<0 then
    raise exception 'INVALID_INPUT' using errcode='22023'; end if;
  select * into s from private.segnalazioni where admin_uuid=p_id for update;
  if not found then return jsonb_build_object('status','not_found'); end if;
  if s.versione<>p_version then return jsonb_build_object('status','conflict'); end if;
  if s.stato=p_status and s.nota_interna=btrim(p_note) then return jsonb_build_object('status','ok','id',p_id,'changed',false); end if;
  update private.segnalazioni set stato=p_status,nota_interna=btrim(p_note),versione=versione+1,aggiornata_il=statement_timestamp(),aggiornata_da=actor.utente_uuid where admin_uuid=p_id;
  event_id:=private.append_admin_audit_event_v1(actor.auth_user_uuid,actor.utente_uuid,'report.update','report',p_id,'success',correlation,null,null,
    jsonb_build_object('status',jsonb_build_object('before',s.stato,'after',p_status)),jsonb_build_object('note_changed',s.nota_interna<>btrim(p_note)));
  return jsonb_build_object('status','ok','id',p_id,'changed',true,'eventId',event_id);
end $$;


ALTER FUNCTION private.admin_update_report_v1(p_id uuid, p_status text, p_note text, p_version integer) OWNER TO postgres;

-- FUNCTION: private.admin_utf16_length_v1(text)
CREATE FUNCTION private.admin_utf16_length_v1(p_value text) RETURNS integer
    LANGUAGE sql IMMUTABLE STRICT
    SET search_path TO ''
    AS $$
  select char_length(p_value)+char_length(regexp_replace(p_value,U&'[^\+010000-\+10FFFF]','','g'));
$$;


ALTER FUNCTION private.admin_utf16_length_v1(p_value text) OWNER TO postgres;

-- FUNCTION: private.announcement_content_snapshot(uuid)
CREATE FUNCTION private.announcement_content_snapshot(p_id uuid) RETURNS jsonb
    LANGUAGE plpgsql STABLE
    SET search_path TO ''
    AS $$
declare v_announcement public.annuncio; v_content jsonb;
begin
  select * into v_announcement from public.annuncio where uuid=p_id;
  if not found then return null; end if;
  case v_announcement.tipologia_annuncio
    when 'annuncio_giocatore' then select to_jsonb(a) into v_content from public.annuncio_giocatore a where uuid_annuncio=p_id;
    when 'annuncio_squadra_cerca_giocatore' then select to_jsonb(a) into v_content from public.annuncio_squadra_cerca_giocatore a where uuid_annuncio=p_id;
    when 'annuncio_squadra_cerca_staff' then select to_jsonb(a) into v_content from public.annuncio_squadra_cerca_staff a where uuid_annuncio=p_id;
    when 'annuncio_squadra_cerca_partita' then select to_jsonb(a) into v_content from public.annuncio_squadra_cerca_partita a where uuid_annuncio=p_id;
    when 'annuncio_squadra_cerca_sponsor' then select to_jsonb(a) into v_content from public.annuncio_squadra_cerca_sponsor a where uuid_annuncio=p_id;
    when 'annuncio_staff_sportivo' then select to_jsonb(a) into v_content from public.annuncio_staff_sportivo a where uuid_annuncio=p_id;
    when 'annuncio_arbitro' then select to_jsonb(a) into v_content from public.annuncio_arbitro a where uuid_annuncio=p_id;
    when 'annuncio_torneo_evento' then select to_jsonb(a) into v_content from public.annuncio_torneo_evento a where uuid_annuncio=p_id;
    when 'annuncio_campo_impianto' then select to_jsonb(a) into v_content from public.annuncio_campo_impianto a where uuid_annuncio=p_id;
    when 'annuncio_servizi_consulenze' then select to_jsonb(a) into v_content from public.annuncio_servizi_consulenze a where uuid_annuncio=p_id;
    when 'annuncio_creators' then select to_jsonb(a) into v_content from public.annuncio_creator a where uuid_annuncio=p_id;
    else return null;
  end case;
  return jsonb_build_object('title',v_announcement.titolo_annuncio,'type',v_announcement.tipologia_annuncio,
    'author',v_announcement.autore_annuncio,'content',v_content-'uuid_annuncio',
    'locations',(select coalesce(jsonb_agg(to_jsonb(a)-array['id','uuid_annuncio'] order by (to_jsonb(a)-array['id','uuid_annuncio'])::text),'[]'::jsonb) from public.localita_annuncio a where uuid_annuncio=p_id),
    'media',(select coalesce(jsonb_agg(jsonb_build_array(formato_media,link_media) order by formato_media,link_media),'[]'::jsonb) from public.media_annuncio where uuid_annuncio=p_id),
    'links',(select coalesce(jsonb_agg(jsonb_build_array(piattaforma,sublink) order by piattaforma,sublink),'[]'::jsonb) from public.link_social_annuncio where uuid_annuncio=p_id));
end;
$$;


ALTER FUNCTION private.announcement_content_snapshot(p_id uuid) OWNER TO postgres;

-- FUNCTION: private.announcement_profile_type(text)
CREATE FUNCTION private.announcement_profile_type(p_type text) RETURNS text
    LANGUAGE sql IMMUTABLE
    SET search_path TO ''
    AS $$
  select case p_type
    when 'annuncio_giocatore' then 'giocatore'
    when 'annuncio_staff_sportivo' then 'staff-sportivo'
    when 'annuncio_arbitro' then 'arbitro'
    when 'annuncio_torneo_evento' then 'torneo-evento'
    when 'annuncio_campo_impianto' then 'campi-impianti-sportivi'
    when 'annuncio_servizi_consulenze' then 'servizi-consulenze'
    when 'annuncio_creators' then 'creators'
    when 'annuncio_squadra' then 'squadra'
    when 'annuncio_squadra_cerca_giocatore' then 'squadra'
    when 'annuncio_squadra_cerca_staff' then 'squadra'
    when 'annuncio_squadra_cerca_partita' then 'squadra'
    when 'annuncio_squadra_cerca_sponsor' then 'squadra' end;
$$;


ALTER FUNCTION private.announcement_profile_type(p_type text) OWNER TO postgres;

-- FUNCTION: private.announcement_whatsapp_eligible_v1(uuid)
CREATE FUNCTION private.announcement_whatsapp_eligible_v1(p_id uuid) RETURNS boolean
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
  select coalesce(a.stato_annuncio in ('pubblicato','in_revisione') and a.nascosto is false and a.privato is false and a.eliminato_il is null,false)
  from public.annuncio a where a.uuid=p_id;
$$;


ALTER FUNCTION private.announcement_whatsapp_eligible_v1(p_id uuid) OWNER TO postgres;

-- FUNCTION: private.announcement_whatsapp_status_v1(uuid)
CREATE FUNCTION private.announcement_whatsapp_status_v1(p_id uuid) RETURNS text
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
  select case when private.admin_creation_origin_v1(p_id)->>'kind'='whatsapp' then 'imported'
    when exists(select 1 from private.distribution_record_v1 r where r.publication_key=private.distribution_key_v1(p_id) and r.confirmed) then 'exported'
    when w.known_website or private.admin_creation_origin_v1(p_id)->>'kind'='manual' then 'website' else 'unknown' end
  from (select 1) seed left join private.announcement_whatsapp_v1 w on w.announcement_id=p_id;
$$;


ALTER FUNCTION private.announcement_whatsapp_status_v1(p_id uuid) OWNER TO postgres;

-- FUNCTION: private.append_admin_audit_event_v1(uuid, uuid, text, text, uuid, text, uuid, text, text, jsonb, jsonb)
CREATE FUNCTION private.append_admin_audit_event_v1(p_actor_auth_user_uuid uuid, p_actor_utente_uuid uuid, p_action text, p_resource_type text, p_resource_uuid uuid, p_outcome text, p_correlation_uuid uuid, p_reason text DEFAULT NULL::text, p_failure_code text DEFAULT NULL::text, p_changes jsonb DEFAULT '{}'::jsonb, p_details jsonb DEFAULT '{}'::jsonb) RETURNS uuid
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare v_event_uuid uuid;
begin
  insert into private.admin_audit_event_v1 (
    actor_auth_user_uuid,actor_utente_uuid,action,resource_type,resource_uuid,
    outcome,correlation_uuid,reason,failure_code,changes,details
  ) values (
    p_actor_auth_user_uuid,p_actor_utente_uuid,p_action,p_resource_type,p_resource_uuid,
    p_outcome,p_correlation_uuid,p_reason,p_failure_code,p_changes,p_details
  ) returning event_uuid into v_event_uuid;
  return v_event_uuid;
end;
$$;


ALTER FUNCTION private.append_admin_audit_event_v1(p_actor_auth_user_uuid uuid, p_actor_utente_uuid uuid, p_action text, p_resource_type text, p_resource_uuid uuid, p_outcome text, p_correlation_uuid uuid, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb) OWNER TO postgres;

-- COMMENT: private.FUNCTION append_admin_audit_event_v1(p_actor_auth_user_uuid uuid, p_actor_utente_uuid uuid, p_action text, p_resource_type text, p_resource_uuid uuid, p_outcome text, p_correlation_uuid uuid, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb)
COMMENT ON FUNCTION private.append_admin_audit_event_v1(p_actor_auth_user_uuid uuid, p_actor_utente_uuid uuid, p_action text, p_resource_type text, p_resource_uuid uuid, p_outcome text, p_correlation_uuid uuid, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb) IS 'Internal INVOKER primitive only. Caller derives actor from verified server/DB context. Success shares the mutation transaction; failure uses a new transaction after rollback. Never grant to API roles.';

-- FUNCTION: private.assert_not_admin_account_v1(uuid)
CREATE FUNCTION private.assert_not_admin_account_v1(p_auth_user_id uuid) RETURNS void
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
begin
  if exists (select 1 from public.utente u where u.auth_user_uuid = p_auth_user_id
    and u.tipologia_utente collate "C" = 'Admin') then
    raise exception using errcode = '42501', message = 'ADMIN_PERSONAL_ACCOUNT_FORBIDDEN';
  end if;
end;
$$;


ALTER FUNCTION private.assert_not_admin_account_v1(p_auth_user_id uuid) OWNER TO postgres;

-- FUNCTION: private.assert_professional_profile_regions_v1(uuid)
CREATE FUNCTION private.assert_professional_profile_regions_v1(p_profile_id uuid) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare
  v_regions text[] := private.lock_professional_regions_v1(p_profile_id);
begin
  if not exists (
    select 1 from public.localita_profilo
    where uuid_profilo = p_profile_id and sottoprofilo = 'servizi-consulenze'
  ) or exists (
    select 1 from public.localita_profilo
    where uuid_profilo = p_profile_id and sottoprofilo = 'servizi-consulenze'
      and not (regione = any(v_regions))
  ) then
    raise exception using errcode = '22023', message = 'PROFESSIONAL_PROFILE_AREA_NOT_ALLOWED';
  end if;
end;
$$;


ALTER FUNCTION private.assert_professional_profile_regions_v1(p_profile_id uuid) OWNER TO postgres;

-- FUNCTION: private.assert_regional_announcement()
CREATE FUNCTION private.assert_regional_announcement() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare v_id uuid; a public.annuncio; count_regions integer; only_region text;
begin
  for v_id in select distinct x from unnest(array[(to_jsonb(new)->>'uuid_annuncio')::uuid,(to_jsonb(new)->>'uuid')::uuid,(to_jsonb(old)->>'uuid_annuncio')::uuid,(to_jsonb(old)->>'uuid')::uuid]) x where x is not null loop
  select * into a from public.annuncio where uuid=v_id;
  if not found then continue; end if;
  select count(distinct btrim(regione)),min(btrim(regione)) into count_regions,only_region from public.localita_annuncio where uuid_annuncio=v_id;
  if a.gruppo_pubblicazione is null or count_regions>1 or (count_regions=1 and a.regione_pubblicazione is distinct from only_region)
    or (count_regions=0 and a.regione_pubblicazione is not null)
    or not exists(select 1 from private.regional_publication_item where publication_id=a.gruppo_pubblicazione and announcement_id=a.uuid and region is not distinct from a.regione_pubblicazione) then
    raise exception 'REGIONAL_ANNOUNCEMENT_INCONSISTENT' using errcode='23514';
  end if;
  if a.tipologia_annuncio='annuncio_servizi_consulenze' and a.regione_pubblicazione is not null
    and a.stato_annuncio='pubblicato' and a.nascosto is false and a.privato is false and a.eliminato_il is null then
    if not exists(select 1 from public.restricted_profile_access r where r.profile_id=a.autore_annuncio
      and r.profile_type='servizi-consulenze' and a.regione_pubblicazione=any(r.allowed_regions)) then
      raise exception 'PROFESSIONAL_ANNOUNCEMENT_AREA_NOT_ALLOWED' using errcode='23514';
    end if;
  end if;
  end loop;
  return null;
end $$;


ALTER FUNCTION private.assert_regional_announcement() OWNER TO postgres;

-- FUNCTION: private.assert_required_subprofile_fields_v1(uuid, text)
CREATE FUNCTION private.assert_required_subprofile_fields_v1(p_profile_id uuid, p_profile_type text) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $_$
declare
  v_draft jsonb;
  v_sports_present boolean;
  v_main_roles_present boolean;
  v_professional_roles_present boolean;
  v_player_birth_year_valid boolean;
  v_team_single_sport boolean;
begin
  case p_profile_type
    when 'giocatore' then
      select pg_catalog.to_jsonb(player) into v_draft
      from public.profilo_giocatore as player
      where player.uuid_profilo = p_profile_id and player.nascosto = false;
    when 'squadra' then
      select pg_catalog.to_jsonb(team) into v_draft
      from public.profilo_squadra as team
      where team.uuid_profilo = p_profile_id and team.nascosto = false;
    when 'staff-sportivo' then
      select pg_catalog.to_jsonb(staff) into v_draft
      from public.profilo_staff_sportivo as staff
      where staff.uuid_profilo = p_profile_id and staff.nascosto = false;
    when 'arbitro' then
      select pg_catalog.to_jsonb(referee) into v_draft
      from public.profilo_arbitro as referee
      where referee.uuid_profilo = p_profile_id and referee.nascosto = false;
    when 'torneo-evento' then
      select pg_catalog.to_jsonb(tournament) into v_draft
      from public.profilo_torneo_evento as tournament
      where tournament.uuid_profilo = p_profile_id and tournament.nascosto = false;
    when 'campi-impianti-sportivi' then
      select pg_catalog.to_jsonb(facility) into v_draft
      from public.profilo_campi_impianti as facility
      where facility.uuid_profilo = p_profile_id and facility.nascosto = false;
    when 'servizi-consulenze' then
      select pg_catalog.to_jsonb(professional) into v_draft
      from public.profilo_servizi_consulenze as professional
      where professional.uuid_profilo = p_profile_id and professional.nascosto = false;
    when 'creators' then
      select pg_catalog.to_jsonb(creator) into v_draft
      from public.profilo_creator as creator
      where creator.uuid_profilo = p_profile_id and creator.nascosto = false;
    else
      raise exception using errcode = '22023', message = 'UNSUPPORTED_PROFILE_TYPE';
  end case;

  if v_draft is null or not exists (
    select 1
    from public.localita_profilo as location
    where location.uuid_profilo = p_profile_id
      and location.sottoprofilo = p_profile_type
      and nullif(pg_catalog.btrim(location.regione), '') is not null
  ) or (
    p_profile_type = 'creators'
    and nullif(pg_catalog.btrim(v_draft ->> 'nome_creator'), '') is null
  ) then
    raise exception using errcode = '22023', message = 'PROFILE_REQUIRED_FIELDS_MISSING';
  end if;

  v_sports_present := case
    when pg_catalog.jsonb_typeof(v_draft -> 'tipologie_sport') = 'array'
      then pg_catalog.jsonb_array_length(v_draft -> 'tipologie_sport') > 0
    else false
  end;
  v_main_roles_present := case
    when pg_catalog.jsonb_typeof(v_draft -> 'ruoli_sport' -> 'principali') = 'array'
      then pg_catalog.jsonb_array_length(v_draft -> 'ruoli_sport' -> 'principali') > 0
    else false
  end;
  v_professional_roles_present := case
    when pg_catalog.jsonb_typeof(v_draft -> 'figure_professionali') = 'array'
      then pg_catalog.jsonb_array_length(v_draft -> 'figure_professionali') > 0
    else false
  end;
  v_player_birth_year_valid := case
    when (v_draft ->> 'anno_nascita') ~ '^[0-9]{4}$'
      then (v_draft ->> 'anno_nascita')::integer between 1900 and pg_catalog.date_part('year', current_date)::integer
    else false
  end;
  v_team_single_sport := case
    when pg_catalog.jsonb_typeof(v_draft -> 'tipologie_sport') = 'array'
      then pg_catalog.jsonb_array_length(v_draft -> 'tipologie_sport') = 1
        and nullif(pg_catalog.btrim(v_draft -> 'tipologie_sport' ->> 0), '') is not null
    else false
  end;

  if (
    p_profile_type = 'giocatore'
    and (
      nullif(pg_catalog.btrim(v_draft ->> 'nome'), '') is null
      or not v_sports_present
      or not v_main_roles_present
      or coalesce(v_draft ->> 'genere' not in ('Uomo', 'Donna'), true)
      or not v_player_birth_year_valid
      or coalesce(v_draft ->> 'disponibilita' not in ('svincolato', 'sotto-contratto'), true)
    )
  ) or (
    p_profile_type = 'squadra'
    and (
      nullif(pg_catalog.btrim(v_draft ->> 'nome_societa'), '') is null
      or not v_team_single_sport
    )
  ) or (
    p_profile_type = 'staff-sportivo'
    and (
      nullif(pg_catalog.btrim(v_draft ->> 'nome'), '') is null
      or not v_professional_roles_present
    )
  ) or (
    p_profile_type = 'arbitro'
    and nullif(pg_catalog.btrim(v_draft ->> 'nome'), '') is null
  ) or (
    p_profile_type = 'torneo-evento'
    and (
      nullif(pg_catalog.btrim(v_draft ->> 'nome_organizzazione'), '') is null
      or not v_sports_present
    )
  ) or (
    p_profile_type = 'campi-impianti-sportivi'
    and (
      nullif(pg_catalog.btrim(v_draft ->> 'nome_organizzazione'), '') is null
      or not v_sports_present
      or not private.facility_step13_location_is_valid(p_profile_id)
    )
  ) or (
    p_profile_type = 'creators'
    and nullif(pg_catalog.btrim(v_draft ->> 'nome_creator'), '') is null
  ) then
    raise exception using errcode = '22023', message = 'PROFILE_REQUIRED_FIELDS_MISSING';
  end if;
end;
$_$;


ALTER FUNCTION private.assert_required_subprofile_fields_v1(p_profile_id uuid, p_profile_type text) OWNER TO postgres;

-- FUNCTION: private.assert_restricted_profile_access_v1()
CREATE FUNCTION private.assert_restricted_profile_access_v1() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare
  v_profile_id uuid;
  v_type text;
begin
  if tg_table_name = 'restricted_profile_access' then
    v_profile_id := new.profile_id;
    v_type := new.profile_type;
  elsif tg_table_name = 'profilo_servizi_consulenze' then
    v_profile_id := new.uuid_profilo;
    v_type := 'servizi-consulenze';
  elsif tg_table_name = 'profilo_creator' then
    v_profile_id := new.uuid_profilo;
    v_type := 'creators';
  else
    select author.autore_annuncio into v_profile_id
    from public.annuncio as author
    where author.uuid = new.uuid_annuncio;
    v_type := case tg_table_name
      when 'annuncio_servizi_consulenze' then 'servizi-consulenze'
      when 'annuncio_creator' then 'creators'
    end;
  end if;

  if v_profile_id is null or v_type is null then
    raise exception using errcode = '42501', message = 'PROFILE_ACCESS_DENIED';
  end if;
  if not exists (
    select 1 from public.profilo as base
    join public.utente as owner on owner.utente_uuid = base.uuid_utente
    where base.uuid = v_profile_id and owner.registrato_il is not null
  ) then
    raise exception using errcode = '42501', message = 'PROFILE_ACCESS_DENIED';
  end if;
  if tg_table_name <> 'restricted_profile_access' and not exists (
    select 1 from public.restricted_profile_access as access
    where access.profile_id = v_profile_id and access.profile_type = v_type
  ) then
    raise exception using errcode = '42501', message = 'PROFILE_ACCESS_DENIED';
  end if;
  return new;
end;
$$;


ALTER FUNCTION private.assert_restricted_profile_access_v1() OWNER TO postgres;

-- FUNCTION: private.assert_updated_profile_fields_v1(uuid, text)
CREATE FUNCTION private.assert_updated_profile_fields_v1(p_profile_id uuid, p_profile_type text) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $_$
declare
  v_name text;
  v_email text;
  v_phone text;
  v_category text;
begin
  if p_profile_type = 'squadra' then
    select categoria_attuale into v_category from public.profilo_squadra
    where uuid_profilo = p_profile_id and nascosto = false;
    if not found or not private.team_category_is_valid_v1(v_category)
      or not exists (
        select 1 from public.profilo_squadra as team
        where team.uuid_profilo = p_profile_id and not team.nascosto
          and pg_catalog.cardinality(team.tipologie_sport) = 1
          and pg_catalog.split_part(v_category, '::', 1) in (
            pg_catalog.replace(team.tipologie_sport[1], 'Calcio ', 'Calcio a ') || ' maschile',
            pg_catalog.replace(team.tipologie_sport[1], 'Calcio ', 'Calcio a ') || ' femminile'
          )
      ) then
      raise exception using errcode = '22023', message = 'TEAM_FIRST_TEAM_CATEGORY_REQUIRED';
    end if;
    return;
  elsif p_profile_type = 'servizi-consulenze' then
    select nome, contatto_email, contatto_telefono into v_name, v_email, v_phone
    from public.profilo_servizi_consulenze where uuid_profilo = p_profile_id and nascosto = false;
    if not found or nullif(pg_catalog.btrim(v_name), '') is null then
      raise exception using errcode = '22023', message = 'PROFESSIONAL_NAME_REQUIRED';
    end if;
    if nullif(pg_catalog.btrim(v_email), '') is null and nullif(pg_catalog.btrim(v_phone), '') is null then
      raise exception using errcode = '22023', message = 'PROFESSIONAL_CONTACT_REQUIRED';
    end if;
  elsif p_profile_type = 'creators' then
    select contatto_email into v_email from public.profilo_creator
    where uuid_profilo = p_profile_id and nascosto = false;
  else
    return;
  end if;
  if nullif(pg_catalog.btrim(v_email), '') is not null and (
    pg_catalog.char_length(v_email) > 254 or v_email !~ '^[^[:space:]@]+@[^[:space:]@]+[.][^[:space:]@]+$'
  ) then
    raise exception using errcode = '22023', message = 'INVALID_PROFILE_EMAIL';
  end if;
  if nullif(pg_catalog.btrim(v_phone), '') is not null and (
    pg_catalog.char_length(v_phone) > 40 or v_phone !~ '^[+0-9().[:space:]-]+$'
    or pg_catalog.char_length(pg_catalog.regexp_replace(v_phone, '[^0-9]', '', 'g')) not between 6 and 20
  ) then
    raise exception using errcode = '22023', message = 'INVALID_PROFILE_PHONE';
  end if;
end;
$_$;


ALTER FUNCTION private.assert_updated_profile_fields_v1(p_profile_id uuid, p_profile_type text) OWNER TO postgres;

-- FUNCTION: private.auto_approve_new_announcement_until_v1()
CREATE FUNCTION private.auto_approve_new_announcement_until_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_cutoff constant timestamptz := timestamptz '2026-10-26 00:00:00 Europe/Rome';
  v_now timestamptz := pg_catalog.clock_timestamp();
begin if exists(select 1 from private.regional_publication_context where transaction_id=txid_current() and mode in ('backfill','admin_create')) then return null; end if;
  -- Usare l'ora effettiva: una transazione iniziata prima della scadenza
  -- non deve approvare se viene completata dopo la scadenza.
  if v_now >= v_cutoff then
    return null;
  end if;

  -- Leggere lo stato corrente, non NEW: il trigger differito riceve la riga
  -- originale, ma il wizard puo' averla aggiornata nella stessa transazione.
  -- Il normale trigger del ciclo di vita continua a verificare i pagamenti.
  update public.annuncio
  set stato_annuncio = 'pubblicato',
      info_stato_annuncio = 'Annuncio approvato automaticamente e pubblicato.',
      ultima_modifica_il = v_now
  where eliminato_il is null and uuid = new.uuid
    and stato_annuncio = 'in_revisione';

  return null;
end;
$$;


ALTER FUNCTION private.auto_approve_new_announcement_until_v1() OWNER TO postgres;

-- COMMENT: private.FUNCTION auto_approve_new_announcement_until_v1()
COMMENT ON FUNCTION private.auto_approve_new_announcement_until_v1() IS 'Approva solo i nuovi annunci ancora in revisione a fine transazione, prima del 26 ottobre 2026 ore 00:00 Europe/Rome. Scadenza automatica senza cron.';

-- FUNCTION: private.clean_subprofile_instance_v1()
CREATE FUNCTION private.clean_subprofile_instance_v1() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare v_type text:=tg_argv[0];
begin
  if tg_op='DELETE' then
    delete from public.localita_profilo where uuid_profilo=old.uuid_profilo and sottoprofilo=v_type;
    delete from public.link_social_profilo where uuid_profilo=old.uuid_profilo and sottoprofilo=v_type;
    delete from public.media_profilo where uuid_profilo=old.uuid_profilo and
      (sottoprofilo=v_type or (v_type='giocatore' and formato_media='video_highlights'));
    return old;
  end if;
  insert into public.media_profilo(uuid_profilo,sottoprofilo,formato_media,link_media)
    values(new.uuid_profilo,v_type,'foto_profilo','') on conflict do nothing;
  return new;
end;
$$;


ALTER FUNCTION private.clean_subprofile_instance_v1() OWNER TO postgres;

-- FUNCTION: private.cleanup_subprofile_follow()
CREATE FUNCTION private.cleanup_subprofile_follow() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
begin
  perform 1 from public.profilo where uuid=old.uuid_profilo for update;
  delete from public.profilo_follow where (uuid_profilo_follower=old.uuid_profilo and sottoprofilo_follower=tg_argv[0])
    or (uuid_profilo_seguito=old.uuid_profilo and sottoprofilo_seguito=tg_argv[0]);
  delete from private.profile_activity where profile_id=old.uuid_profilo and profile_type=tg_argv[0];
  return old;
end;
$$;


ALTER FUNCTION private.cleanup_subprofile_follow() OWNER TO postgres;

-- FUNCTION: private.confirm_registration_invitation()
CREATE FUNCTION private.confirm_registration_invitation() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
begin
  if new.email_confirmed_at is not null
    and old.email_confirmed_at is distinct from new.email_confirmed_at then
    update public.invito as invitation
    set confermato_il = new.email_confirmed_at
    from public.utente as invited
    where invitation.uuid_invitato = invited.utente_uuid
      and invited.auth_user_uuid = new.id
      and invitation.confermato_il is null;
  end if;
  return new;
end;
$$;


ALTER FUNCTION private.confirm_registration_invitation() OWNER TO postgres;

-- FUNCTION: private.create_anonymous_publish_profile(text, jsonb, jsonb)
CREATE FUNCTION private.create_anonymous_publish_profile(p_profile_type text, p_draft jsonb, p_locations jsonb) RETURNS uuid
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $_$
declare
  v_profile_id uuid;
  v_subprofile_id bigint;
begin
  if p_draft is null
    or p_locations is null
    or p_profile_type is null
    or p_profile_type not in (
    'giocatore',
    'squadra',
    'staff-sportivo',
    'arbitro',
    'torneo-evento',
    'campi-impianti-sportivi',
    'creators'
  )
    or pg_catalog.jsonb_typeof(p_draft) <> 'object'
    or not private.publish_locations_are_valid(p_locations)
    or pg_catalog.pg_column_size(p_draft) > 128000 then
    raise exception using errcode = '22023', message = 'INVALID_PUBLISH_PAYLOAD';
  end if;

  if (
    case p_profile_type
    when 'giocatore' then
      not private.publish_text_is_valid(p_draft ->> 'nome', true, 160)
      or not private.publish_text_array_is_valid(p_draft -> 'tipologie_sport', true)
      or pg_catalog.jsonb_typeof(p_draft -> 'ruoli_sport') <> 'object'
      or not private.publish_text_array_is_valid(p_draft -> 'ruoli_sport' -> 'principali', true)
    when 'squadra' then
      not private.publish_text_is_valid(p_draft ->> 'nome_societa', true, 160)
      or not private.publish_text_array_is_valid(p_draft -> 'tipologie_sport', true)
    when 'staff-sportivo' then
      not private.publish_text_is_valid(p_draft ->> 'nome', true, 160)
      or not private.publish_text_array_is_valid(p_draft -> 'figure_professionali', true)
    when 'arbitro' then
      not private.publish_text_is_valid(p_draft ->> 'nome', true, 160)
    when 'creators' then
      not private.publish_text_is_valid(p_draft ->> 'nome_creator', true, 160)
    when 'torneo-evento' then
      not private.publish_text_is_valid(p_draft ->> 'nome_organizzazione', true, 160)
      or not private.publish_text_array_is_valid(p_draft -> 'tipologie_sport', true)
    when 'campi-impianti-sportivi' then
      not private.publish_text_is_valid(p_draft ->> 'nome_organizzazione', true, 160)
      or not private.publish_text_is_valid(p_draft ->> 'indirizzo', false, 160)
      or not private.publish_text_array_is_valid(p_draft -> 'tipologie_sport', true)
      or (
        nullif(pg_catalog.btrim(p_draft ->> 'costo_partenza'), '') is not null
        and pg_catalog.btrim(p_draft ->> 'costo_partenza') !~ '^[0-9]{1,8}([.][0-9]{1,2})?$'
      )
      else true
    end
  ) then
    raise exception using errcode = '22023', message = 'INVALID_PUBLISH_PAYLOAD';
  end if;

  insert into public.profilo (
    uuid_utente,
    creato_il,
    creato_da,
    ultima_modifica_il,
    ultima_modifica_da,
    nascosto,
    tipologia_principale
  ) values (
    null,
    now(),
    null,
    now(),
    null,
    false,
    p_profile_type
  )
  returning uuid into v_profile_id;

  case p_profile_type
    when 'giocatore' then
      insert into public.profilo_giocatore (
        uuid_profilo, sport_principale, nome, cognome, anno_nascita,
        mese_nascita, giorno_nascita, disponibilita, presentazione,
        tipologie_sport, ruoli_sport, piede_principale, altezza, peso,
        storico_carriera, nascosto
      ) values (
        v_profile_id,
        p_draft ->> 'sport_principale',
        p_draft ->> 'nome',
        p_draft ->> 'cognome',
        p_draft ->> 'anno_nascita',
        p_draft ->> 'mese_nascita',
        p_draft ->> 'giorno_nascita',
        p_draft ->> 'disponibilita',
        p_draft ->> 'presentazione',
        array(select jsonb_array_elements_text(coalesce(p_draft -> 'tipologie_sport', '[]'::jsonb))),
        p_draft -> 'ruoli_sport',
        p_draft ->> 'piede_principale',
        p_draft ->> 'altezza',
        p_draft ->> 'peso',
        p_draft -> 'storico_carriera',
        false
      ) returning id into v_subprofile_id;

    when 'squadra' then
      insert into public.profilo_squadra (
        uuid_profilo, sport_principale, nome_societa, tipologie_sport,
        sede_principale, presentazione, nascosto
      ) values (
        v_profile_id,
        p_draft ->> 'sport_principale',
        p_draft ->> 'nome_societa',
        array(select jsonb_array_elements_text(coalesce(p_draft -> 'tipologie_sport', '[]'::jsonb))),
        p_draft ->> 'sede_principale',
        p_draft ->> 'presentazione',
        false
      ) returning id into v_subprofile_id;

    when 'staff-sportivo' then
      insert into public.profilo_staff_sportivo (
        uuid_profilo, sport_principale, nome, cognome, anno_nascita,
        mese_nascita, giorno_nascita, disponibilita, presentazione,
        figure_professionali, storico_esperienze, nascosto
      ) values (
        v_profile_id,
        p_draft ->> 'sport_principale',
        p_draft ->> 'nome',
        p_draft ->> 'cognome',
        p_draft ->> 'anno_nascita',
        p_draft ->> 'mese_nascita',
        p_draft ->> 'giorno_nascita',
        p_draft ->> 'disponibilita',
        p_draft ->> 'presentazione',
        array(select jsonb_array_elements_text(coalesce(p_draft -> 'figure_professionali', '[]'::jsonb))),
        p_draft -> 'storico_esperienze',
        false
      ) returning id into v_subprofile_id;

    when 'arbitro' then
      insert into public.profilo_arbitro (
        uuid_profilo, sport_principale, nome, cognome, anno_nascita,
        mese_nascita, giorno_nascita, disponibilita, presentazione,
        storico_esperienze, nascosto
      ) values (
        v_profile_id,
        p_draft ->> 'sport_principale',
        p_draft ->> 'nome',
        p_draft ->> 'cognome',
        p_draft ->> 'anno_nascita',
        p_draft ->> 'mese_nascita',
        p_draft ->> 'giorno_nascita',
        p_draft ->> 'disponibilita',
        p_draft ->> 'presentazione',
        p_draft -> 'storico_esperienze',
        false
      ) returning id into v_subprofile_id;

    when 'creators' then
      insert into public.profilo_creator (
        uuid_profilo, sport_principale, nome_creator,
        tipologia_contenuti, presentazione, nascosto
      ) values (
        v_profile_id,
        p_draft ->> 'sport_principale',
        p_draft ->> 'nome_creator',
        p_draft ->> 'tipologia_contenuti',
        p_draft ->> 'presentazione',
        false
      ) returning id into v_subprofile_id;

    when 'torneo-evento' then
      insert into public.profilo_torneo_evento (
        uuid_profilo, sport_principale, nome_organizzazione,
        tipologie_sport, sede_principale, presentazione, nascosto
      ) values (
        v_profile_id,
        p_draft ->> 'sport_principale',
        p_draft ->> 'nome_organizzazione',
        array(select jsonb_array_elements_text(coalesce(p_draft -> 'tipologie_sport', '[]'::jsonb))),
        p_draft ->> 'sede_principale',
        p_draft ->> 'presentazione',
        false
      ) returning id into v_subprofile_id;

    when 'campi-impianti-sportivi' then
      insert into public.profilo_campi_impianti (
        uuid_profilo, sport_principale, nome_organizzazione,
        tipologie_sport, sede_principale, presentazione, orari,
        costo_partenza, servizi_inclusi, info_aggiuntive, nascosto
      ) values (
        v_profile_id,
        p_draft ->> 'sport_principale',
        p_draft ->> 'nome_organizzazione',
        array(select jsonb_array_elements_text(coalesce(p_draft -> 'tipologie_sport', '[]'::jsonb))),
        p_draft ->> 'sede_principale',
        p_draft ->> 'presentazione',
        p_draft -> 'orari',
        nullif(pg_catalog.btrim(p_draft ->> 'costo_partenza'), '')::numeric(10, 2),
        p_draft ->> 'servizi_inclusi',
        p_draft ->> 'info_aggiuntive',
        false
      ) returning id into v_subprofile_id;
  end case;

  insert into public.localita_profilo (
    uuid_profilo,
    sottoprofilo,
    id_sottoprofilo,
    regione,
    citta
  )
  select
    v_profile_id,
    p_profile_type,
    v_subprofile_id,
    pg_catalog.btrim(location.value ->> 'regione'),
    nullif(pg_catalog.btrim(location.value ->> 'citta'), '')
  from pg_catalog.jsonb_array_elements(p_locations) as location(value);

  return v_profile_id;
end;
$_$;


ALTER FUNCTION private.create_anonymous_publish_profile(p_profile_type text, p_draft jsonb, p_locations jsonb) OWNER TO postgres;

-- FUNCTION: private.current_category_label_v1(text, text)
CREATE FUNCTION private.current_category_label_v1(p_category text, p_tournament text) RETURNS text
    LANGUAGE sql IMMUTABLE
    SET search_path TO ''
    AS $$
  select case when p_category like '%::Tornei' and nullif(btrim(p_tournament),'') is not null then btrim(p_tournament)
    else replace(coalesce(p_category,''),'::',' — ') end;
$$;


ALTER FUNCTION private.current_category_label_v1(p_category text, p_tournament text) OWNER TO postgres;

-- FUNCTION: private.delete_owned_subprofile_internal_v1(uuid, text)
CREATE FUNCTION private.delete_owned_subprofile_internal_v1(p_user_id uuid, p_profile_type text) RETURNS text
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare
  v_profile_id uuid;
  v_profile_count integer;
  v_exists boolean;
  v_was_primary boolean;
  v_next_primary text;
begin
  if p_user_id is null then
    raise exception using errcode = '22023', message = 'AUTH_REQUIRED';
  end if;

  if p_profile_type not in (
    'giocatore', 'squadra', 'staff-sportivo', 'arbitro',
    'torneo-evento', 'campi-impianti-sportivi',
    'servizi-consulenze', 'creators'
  ) then
    raise exception using errcode = '22023', message = 'UNSUPPORTED_PROFILE_TYPE';
  end if;

  select
    profilo.uuid,
    profilo.tipologia_principale = p_profile_type
  into v_profile_id, v_was_primary
  from public.profilo
  where profilo.uuid_utente = p_user_id
  for update;

  if v_profile_id is null then
    raise exception using errcode = 'P0001', message = 'BASE_PROFILE_NOT_FOUND';
  end if;

  v_exists := case p_profile_type
    when 'giocatore' then exists(select 1 from public.profilo_giocatore where uuid_profilo = v_profile_id)
    when 'squadra' then exists(select 1 from public.profilo_squadra where uuid_profilo = v_profile_id)
    when 'staff-sportivo' then exists(select 1 from public.profilo_staff_sportivo where uuid_profilo = v_profile_id)
    when 'arbitro' then exists(select 1 from public.profilo_arbitro where uuid_profilo = v_profile_id)
    when 'torneo-evento' then exists(select 1 from public.profilo_torneo_evento where uuid_profilo = v_profile_id)
    when 'campi-impianti-sportivi' then exists(select 1 from public.profilo_campi_impianti where uuid_profilo = v_profile_id)
    when 'servizi-consulenze' then exists(select 1 from public.profilo_servizi_consulenze where uuid_profilo = v_profile_id)
    when 'creators' then exists(select 1 from public.profilo_creator where uuid_profilo = v_profile_id)
  end;

  if not v_exists then
    raise exception using errcode = 'P0001', message = 'PROFILE_NOT_FOUND';
  end if;

  select
    (select count(*) from public.profilo_giocatore where uuid_profilo = v_profile_id)
    + (select count(*) from public.profilo_squadra where uuid_profilo = v_profile_id)
    + (select count(*) from public.profilo_staff_sportivo where uuid_profilo = v_profile_id)
    + (select count(*) from public.profilo_arbitro where uuid_profilo = v_profile_id)
    + (select count(*) from public.profilo_torneo_evento where uuid_profilo = v_profile_id)
    + (select count(*) from public.profilo_campi_impianti where uuid_profilo = v_profile_id)
    + (select count(*) from public.profilo_servizi_consulenze where uuid_profilo = v_profile_id)
    + (select count(*) from public.profilo_creator where uuid_profilo = v_profile_id)
  into v_profile_count;

  if v_profile_count <= 1 then
    raise exception using errcode = 'P0001', message = 'LAST_PROFILE_REQUIRED';
  end if;

  delete from public.localita_profilo
  where uuid_profilo = v_profile_id
    and sottoprofilo = p_profile_type;

  case p_profile_type
    when 'giocatore' then delete from public.profilo_giocatore where uuid_profilo = v_profile_id;
    when 'squadra' then delete from public.profilo_squadra where uuid_profilo = v_profile_id;
    when 'staff-sportivo' then delete from public.profilo_staff_sportivo where uuid_profilo = v_profile_id;
    when 'arbitro' then delete from public.profilo_arbitro where uuid_profilo = v_profile_id;
    when 'torneo-evento' then delete from public.profilo_torneo_evento where uuid_profilo = v_profile_id;
    when 'campi-impianti-sportivi' then delete from public.profilo_campi_impianti where uuid_profilo = v_profile_id;
    when 'servizi-consulenze' then delete from public.profilo_servizi_consulenze where uuid_profilo = v_profile_id;
    when 'creators' then delete from public.profilo_creator where uuid_profilo = v_profile_id;
  end case;

  if coalesce(v_was_primary, false) then
    v_next_primary := case
      when exists(select 1 from public.profilo_giocatore where uuid_profilo = v_profile_id) then 'giocatore'
      when exists(select 1 from public.profilo_squadra where uuid_profilo = v_profile_id) then 'squadra'
      when exists(select 1 from public.profilo_staff_sportivo where uuid_profilo = v_profile_id) then 'staff-sportivo'
      when exists(select 1 from public.profilo_arbitro where uuid_profilo = v_profile_id) then 'arbitro'
      when exists(select 1 from public.profilo_torneo_evento where uuid_profilo = v_profile_id) then 'torneo-evento'
      when exists(select 1 from public.profilo_campi_impianti where uuid_profilo = v_profile_id) then 'campi-impianti-sportivi'
      when exists(select 1 from public.profilo_servizi_consulenze where uuid_profilo = v_profile_id) then 'servizi-consulenze'
      when exists(select 1 from public.profilo_creator where uuid_profilo = v_profile_id) then 'creators'
    end;
  else
    select tipologia_principale into v_next_primary
    from public.profilo
    where uuid = v_profile_id;
  end if;

  update public.profilo
  set
    tipologia_principale = v_next_primary,
    ultima_modifica_il = now(),
    ultima_modifica_da = p_user_id
  where uuid = v_profile_id;

  return v_next_primary;
end;
$$;


ALTER FUNCTION private.delete_owned_subprofile_internal_v1(p_user_id uuid, p_profile_type text) OWNER TO postgres;

-- FUNCTION: private.detach_hidden_base_current_teams_v1()
CREATE FUNCTION private.detach_hidden_base_current_teams_v1() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
begin
  if new.nascosto and not old.nascosto then
    update public.profilo_giocatore set squadra_attuale_id=null,squadra_attuale_profilo_id=null where squadra_attuale_id in
      (select id from public.profilo_squadra where uuid_profilo=new.uuid);
    update public.profilo_squadra set torneo_attuale_id=null where torneo_attuale_id in
      (select id from public.profilo_torneo_evento where uuid_profilo=new.uuid);
  end if;
  return new;
end;
$$;


ALTER FUNCTION private.detach_hidden_base_current_teams_v1() OWNER TO postgres;

-- FUNCTION: private.distribution_channel_item_v1(uuid)
CREATE FUNCTION private.distribution_channel_item_v1(p_id uuid) RETURNS jsonb
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
  select jsonb_build_object('id',id,'name',name,'url',url,'region',region,'active',active,'version',version) from private.distribution_channel_v1 where id=p_id;
$$;


ALTER FUNCTION private.distribution_channel_item_v1(p_id uuid) OWNER TO postgres;

-- FUNCTION: private.distribution_detail_v1(uuid, uuid)
CREATE FUNCTION private.distribution_detail_v1(p_id uuid, p_channel uuid) RETURNS jsonb
    LANGUAGE plpgsql STABLE
    SET search_path TO ''
    AS $$
declare k text:=private.distribution_key_v1(p_id); chosen uuid; region_name text; d jsonb; loc jsonb; begin
  select region into region_name from private.distribution_channel_v1 where id=p_channel;
  select a.uuid into chosen from public.annuncio a where private.distribution_key_v1(a.uuid)=k and private.distribution_public_v1(a.uuid)
    and (region_name is null or exists(select 1 from public.localita_annuncio l where l.uuid_annuncio=a.uuid and l.regione=region_name))
    order by a.creato_il asc nulls last,a.uuid limit 1;
  if chosen is null then return null; end if;
  d:=private.get_admin_announcement_v1(chosen);
  select coalesce(jsonb_agg(jsonb_build_object('id',l.id::text,'region',l.regione,'city',l.citta) order by l.regione,l.citta,l.id),'[]') into loc
  from (select distinct on(l.regione,coalesce(l.citta,'')) l.id,l.regione,l.citta from public.localita_annuncio l join public.annuncio a on a.uuid=l.uuid_annuncio
    where private.distribution_key_v1(a.uuid)=k and private.distribution_public_v1(a.uuid) and (region_name is null or l.regione=region_name)
    order by l.regione,coalesce(l.citta,''),l.id) l;
  return jsonb_set(d,'{locations}',loc);
end $$;


ALTER FUNCTION private.distribution_detail_v1(p_id uuid, p_channel uuid) OWNER TO postgres;

-- FUNCTION: private.distribution_hash_v1(jsonb)
CREATE FUNCTION private.distribution_hash_v1(d jsonb) RETURNS text
    LANGUAGE sql IMMUTABLE
    SET search_path TO ''
    AS $$
  select case when d is null then null else encode(sha256(convert_to(jsonb_build_object(
    'announcementId',d#>'{summary,id}','title',d#>'{summary,title}','type',d#>'{summary,type}','author',d#>'{summary,author}', 'content',d->'content',
    'locations',(select coalesce(jsonb_agg(x-'id' order by (x-'id')::text),'[]') from jsonb_array_elements(d->'locations') x),
    'contacts',(select coalesce(jsonb_agg(x-'id' order by (x-'id')::text),'[]') from jsonb_array_elements(d->'contacts') x)
  )::text,'UTF8')),'hex') end;
$$;


ALTER FUNCTION private.distribution_hash_v1(d jsonb) OWNER TO postgres;

-- FUNCTION: private.distribution_key_v1(uuid)
CREATE FUNCTION private.distribution_key_v1(p_id uuid) RETURNS text
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
  select case when a.gruppo_pubblicazione is null then 'announcement:'||a.uuid else 'publication:'||a.gruppo_pubblicazione end from public.annuncio a where a.uuid=p_id;
$$;


ALTER FUNCTION private.distribution_key_v1(p_id uuid) OWNER TO postgres;

-- FUNCTION: private.distribution_public_v1(uuid)
CREATE FUNCTION private.distribution_public_v1(p_id uuid) RETURNS boolean
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
  select coalesce(a.stato_annuncio is not null and not a.privato and not a.nascosto and not a.profile_admin_hidden and a.eliminato_il is null
    and (a.tipologia_annuncio<>'annuncio_servizi_consulenze' or exists(select 1 from public.localita_annuncio l where l.uuid_annuncio=a.uuid)),false)
  from public.annuncio a where a.uuid=p_id;
$$;


ALTER FUNCTION private.distribution_public_v1(p_id uuid) OWNER TO postgres;

-- FUNCTION: private.distribution_record_item_v1(uuid)
CREATE FUNCTION private.distribution_record_item_v1(p_id uuid) RETURNS jsonb
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
  select jsonb_build_object('id',r.id,'announcementId',r.announcement_id,'publicationKey',r.publication_key,'channelId',r.channel_id,
    'channelName',c.name,'channelActive',coalesce(c.active,false),'title',r.title,'text',r.message_text,'url',coalesce(r.message_url,''),
    'templateVersion',r.template_version,'sourceHash',r.source_hash,'confirmed',r.confirmed,'manual',r.manual,'superseded',r.superseded,
    'version',r.version,'postedAt',r.posted_at,'updatedAt',r.updated_at,'updatedBy',coalesce(a.email,r.updated_by::text),
    'state',private.distribution_state_v1(r.announcement_id,r.channel_id,r.id))
  from private.distribution_record_v1 r left join private.distribution_channel_v1 c on c.id=r.channel_id left join auth.users a on a.id=r.updated_by where r.id=p_id;
$$;


ALTER FUNCTION private.distribution_record_item_v1(p_id uuid) OWNER TO postgres;

-- FUNCTION: private.distribution_source_v1(uuid, uuid)
CREATE FUNCTION private.distribution_source_v1(p_id uuid, p_channel uuid) RETURNS boolean
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $_$
  select exists(select 1 from public.annuncio a join private.distribution_channel_v1 c on c.id=p_channel
    join private.regional_publication_item i on i.announcement_id=a.uuid
    join private.admin_creation_submission_v1 s on s.publication_uuid=i.publication_id
    where private.distribution_key_v1(a.uuid)=private.distribution_key_v1(p_id) and s.source='whatsapp'
      and (s.source_channel_id=c.id or s.message_url ~ ('^https://(www\.)?whatsapp\.com/channel/'||c.channel_key||'(/|\?|$)')));
$_$;


ALTER FUNCTION private.distribution_source_v1(p_id uuid, p_channel uuid) OWNER TO postgres;

-- FUNCTION: private.distribution_state_v1(uuid, uuid, uuid)
CREATE FUNCTION private.distribution_state_v1(p_id uuid, p_channel uuid, p_record uuid) RETURNS text
    LANGUAGE plpgsql STABLE
    SET search_path TO ''
    AS $$
declare r private.distribution_record_v1; d jsonb; begin
  if p_record is null then return case when private.distribution_source_v1(p_id,p_channel) then 'source' else 'unprepared' end; end if;
  select * into r from private.distribution_record_v1 where id=p_record;
  if r.channel_id is null then return 'unassigned'; end if; if r.origin_import and r.confirmed then return 'source'; end if;
  d:=private.distribution_detail_v1(p_id,p_channel);
  if d is null then return 'unavailable'; end if;
  if not r.confirmed then return 'draft'; end if;
  return case when r.source_hash is distinct from private.distribution_hash_v1(d) then 'stale' else 'published' end;
end $$;


ALTER FUNCTION private.distribution_state_v1(p_id uuid, p_channel uuid, p_record uuid) OWNER TO postgres;

-- FUNCTION: private.ensure_invitation_code(uuid)
CREATE FUNCTION private.ensure_invitation_code(p_user_id uuid) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_code text;
  v_attempt integer;
begin
  select codice_invito into v_code
  from public.utente
  where utente_uuid = p_user_id and registrato_il is not null
  for update;

  if not found then
    raise exception using errcode = '22023', message = 'REGISTERED_USER_NOT_FOUND';
  end if;
  if v_code is not null then
    return v_code;
  end if;

  for v_attempt in 1..10 loop
    v_code := pg_catalog.upper(pg_catalog.substr(
      pg_catalog.replace(pg_catalog.gen_random_uuid()::text, '-', ''), 1, 16
    ));
    begin
      update public.utente set codice_invito = v_code where utente_uuid = p_user_id;
      return v_code;
    exception when unique_violation then
      -- Retry the extremely unlikely random-code collision.
    end;
  end loop;

  raise exception using errcode = '23505', message = 'INVITATION_CODE_EXHAUSTED';
end;
$$;


ALTER FUNCTION private.ensure_invitation_code(p_user_id uuid) OWNER TO postgres;

-- FUNCTION: private.expire_priority_announcements_v1()
CREATE FUNCTION private.expire_priority_announcements_v1() RETURNS bigint
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_count bigint;
begin
  update public.annuncio
  set
    livello_annuncio = 'gratuito',
    priorita_attiva = false,
    info_stato_annuncio = 'Il periodo prioritario di 7 giorni è terminato.',
    ultima_modifica_il = pg_catalog.statement_timestamp()
  where priorita_attiva
    and priorita_fine_il <= pg_catalog.statement_timestamp();

  get diagnostics v_count = row_count;
  return v_count;
end;
$$;


ALTER FUNCTION private.expire_priority_announcements_v1() OWNER TO postgres;

-- FUNCTION: private.export_admin_announcements_v1(jsonb, jsonb)
CREATE FUNCTION private.export_admin_announcements_v1(p_query jsonb, p_selection jsonb) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    SET "TimeZone" TO 'UTC'
    AS $_$
declare actor record; page jsonb; expected jsonb; item jsonb; ids jsonb;
  event_id uuid; correlation uuid:=gen_random_uuid();
begin
  if current_setting('role',true) is distinct from 'authenticated' then
    raise exception using errcode='42501',message='ADMIN_ACCESS_DENIED';
  end if;
  select * into actor from private.require_admin_context_v1();
  if p_selection is null or jsonb_typeof(p_selection) is distinct from 'array' then
    return jsonb_build_object('status','invalid','correlationId',correlation);
  end if;
  if jsonb_array_length(p_selection) not between 1 and 30 or octet_length(p_selection::text)>1048576
    or p_query is null or jsonb_typeof(p_query) is distinct from 'object'
    or (p_query ? 'limit' and p_query->'limit' is distinct from '30'::jsonb) then
    return jsonb_build_object('status','invalid','correlationId',correlation);
  end if;
  for item in select value from jsonb_array_elements(p_selection) loop
    if jsonb_typeof(item) is distinct from 'object' then
      return jsonb_build_object('status','invalid','correlationId',correlation);
    end if;
    if (select count(*) from jsonb_object_keys(item))<>3 or not(item ?& array['id','rowFingerprint','authorName'])
      or jsonb_typeof(item->'id') is distinct from 'string' or (item->>'id') !~ '^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$'
      or jsonb_typeof(item->'rowFingerprint') is distinct from 'string' or (item->>'rowFingerprint') !~ '^[0-9a-f]{32}$'
      or jsonb_typeof(item->'authorName') is distinct from 'string' or char_length(item->>'authorName')>5000 then
      return jsonb_build_object('status','invalid','correlationId',correlation);
    end if;
  end loop;
  if (select count(distinct value->>'id') from jsonb_array_elements(p_selection))<>jsonb_array_length(p_selection) then
    return jsonb_build_object('status','invalid','correlationId',correlation);
  end if;
  begin
    -- Reuse the full authorized, filtered v2 page. This makes a bounded second
    -- context check inside the existing reader, never an authorization per row.
    page:=private.list_admin_announcements_v1(p_query);
  exception when sqlstate '22023' then
    return jsonb_build_object('status','invalid','correlationId',correlation);
  end;
  select coalesce(jsonb_agg(jsonb_build_object('id',value->'id','rowFingerprint',value->'rowFingerprint',
    'authorName',value#>'{author,displayName}') order by ordinality),'[]'::jsonb),
    coalesce(jsonb_agg(value->'id' order by ordinality),'[]'::jsonb)
    into expected,ids from jsonb_array_elements(page->'items') with ordinality;
  if expected is distinct from p_selection then
    return jsonb_build_object('status','conflict','correlationId',correlation);
  end if;
  begin
    event_id:=private.append_admin_audit_event_v1(actor.auth_user_uuid,actor.utente_uuid,'announcement.export',
      'announcement_export',null,'success',correlation,null,null,'{}',jsonb_build_object(
        'row_count',jsonb_array_length(ids),'columns',jsonb_build_array('title','author','type','status','visibility','created_at','from_whatsapp'),
        'announcement_ids',ids));
    -- Success means an authorized snapshot was prepared, not that a browser
    -- received or saved it. No CSV contents are persisted in the event.
    return jsonb_build_object('status','ok','items',page->'items','eventId',event_id,'correlationId',correlation);
  exception when others then
    return jsonb_build_object('status','unavailable','correlationId',correlation);
  end;
end $_$;


ALTER FUNCTION private.export_admin_announcements_v1(p_query jsonb, p_selection jsonb) OWNER TO postgres;

-- FUNCTION: private.facility_step13_location_is_valid(uuid)
CREATE FUNCTION private.facility_step13_location_is_valid(p_profile_id uuid) RETURNS boolean
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
  select count(*) = 1
    and coalesce(bool_and(
      nullif(pg_catalog.btrim(location.regione), '') is not null
      and nullif(pg_catalog.btrim(location.citta), '') is not null
    ), false)
  from public.localita_profilo as location
  where location.uuid_profilo = p_profile_id
    and location.sottoprofilo = 'campi-impianti-sportivi'
$$;


ALTER FUNCTION private.facility_step13_location_is_valid(p_profile_id uuid) OWNER TO postgres;

-- FUNCTION: private.finalize_announcement_fields_v1(jsonb, jsonb)
CREATE FUNCTION private.finalize_announcement_fields_v1(p_result jsonb, p_payload jsonb) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare
  v_id uuid;
  v_type text := p_payload ->> 'announcement_type';
  v_group text;
begin
  if p_result ->> 'status' is distinct from 'success'
    or coalesce((p_result ->> 'idempotent')::boolean, false) then
    return;
  end if;
  v_id := (p_result ->> 'announcementId')::uuid;
  if v_type in ('annuncio_squadra_cerca_giocatore', 'annuncio_squadra_cerca_partita') then
    if p_payload -> 'detail' ? 'gruppo_squadra'
      and pg_catalog.jsonb_typeof(p_payload -> 'detail' -> 'gruppo_squadra') not in ('string', 'null') then
      raise exception using errcode = '22023', message = 'INVALID_TEAM_ANNOUNCEMENT_GROUP';
    end if;
    v_group := nullif(pg_catalog.btrim(p_payload -> 'detail' ->> 'gruppo_squadra'), '');
    if pg_catalog.char_length(v_group) > 160 then
      raise exception using errcode = '22023', message = 'INVALID_TEAM_ANNOUNCEMENT_GROUP';
    end if;
    if v_type = 'annuncio_squadra_cerca_giocatore' then
      update public.annuncio_squadra_cerca_giocatore set gruppo_squadra = v_group where uuid_annuncio = v_id;
    else
      update public.annuncio_squadra_cerca_partita set gruppo_squadra = v_group where uuid_annuncio = v_id;
    end if;
    if not found then
      raise exception using errcode = 'P0001', message = 'ANNOUNCEMENT_NOT_FOUND';
    end if;
  elsif v_type = 'annuncio_servizi_consulenze' then
    perform private.assert_professional_profile_regions_v1(
      (select autore_annuncio from public.annuncio where uuid = v_id)
    );
    if not exists (
      select 1 from public.annuncio as announcement
      join public.profilo as profile on profile.uuid = announcement.autore_annuncio
      join public.utente as owner on owner.utente_uuid = profile.uuid_utente
      where announcement.uuid = v_id and owner.auth_user_uuid = (select auth.uid())
        and owner.registrato_il is not null
    ) then
      raise exception using errcode = '42501', message = 'PROFILE_ACCESS_DENIED';
    end if;
    if not exists (select 1 from public.localita_annuncio where uuid_annuncio = v_id)
      or exists (
        select 1 from public.localita_annuncio as location
        join public.annuncio as announcement on announcement.uuid = location.uuid_annuncio
        where location.uuid_annuncio = v_id and not exists (
          select 1 from public.restricted_profile_access as access
          where access.profile_id = announcement.autore_annuncio
            and access.profile_type = 'servizi-consulenze'
            and location.regione = any(access.allowed_regions)
        )
      ) then
      raise exception using errcode = '22023', message = 'PROFESSIONAL_ANNOUNCEMENT_AREA_NOT_ALLOWED';
    end if;
  end if;
end;
$$;


ALTER FUNCTION private.finalize_announcement_fields_v1(p_result jsonb, p_payload jsonb) OWNER TO postgres;

-- FUNCTION: private.finalize_current_team_fields_v1(jsonb, jsonb)
CREATE FUNCTION private.finalize_current_team_fields_v1(p_result jsonb, p_payload jsonb) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare v_profile uuid; v_draft jsonb;
begin
  if p_result->>'status' is distinct from 'success' or coalesce((p_result->>'idempotent')::boolean,false) then return; end if;
  v_draft:=case when jsonb_typeof(p_payload->'profile_draft')='object' then p_payload->'profile_draft' else p_payload->'profile_update'->'draft' end;
  if jsonb_typeof(v_draft) is distinct from 'object' then return; end if;
  select autore_annuncio into v_profile from public.annuncio where uuid=(p_result->>'announcementId')::uuid;
  perform private.save_current_team_fields_v1(v_profile,p_payload->>'profile_type',v_draft);
end;
$$;


ALTER FUNCTION private.finalize_current_team_fields_v1(p_result jsonb, p_payload jsonb) OWNER TO postgres;

-- FUNCTION: private.finalize_player_highlights_visibility_v1(jsonb, jsonb)
CREATE FUNCTION private.finalize_player_highlights_visibility_v1(p_result jsonb, p_payload jsonb) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare v_profile_id uuid; v_draft jsonb;
begin
  if p_payload ->> 'profile_type' is distinct from 'giocatore'
    or p_result ->> 'status' is distinct from 'success'
    or coalesce((p_result ->> 'idempotent')::boolean, false) then return; end if;
  if pg_catalog.jsonb_typeof(p_payload -> 'profile_draft') = 'object' then
    v_draft := p_payload -> 'profile_draft';
  elsif pg_catalog.jsonb_typeof(p_payload -> 'profile_update' -> 'draft') = 'object' then
    v_draft := p_payload -> 'profile_update' -> 'draft';
  else return;
  end if;
  select autore_annuncio into v_profile_id from public.annuncio where uuid = (p_result ->> 'announcementId')::uuid;
  if v_profile_id is null then raise exception using errcode = 'P0001', message = 'PROFILE_NOT_FOUND'; end if;
  perform private.save_player_highlights_settings_v1(v_profile_id, 'giocatore', v_draft);
end;
$$;


ALTER FUNCTION private.finalize_player_highlights_visibility_v1(p_result jsonb, p_payload jsonb) OWNER TO postgres;

-- FUNCTION: private.finalize_profile_name_anonymity_v1(jsonb, jsonb)
CREATE FUNCTION private.finalize_profile_name_anonymity_v1(p_result jsonb, p_payload jsonb) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare v_profile_id uuid; v_draft jsonb;
begin
  if p_result ->> 'status' is distinct from 'success'
    or coalesce((p_result ->> 'idempotent')::boolean, false) then return; end if;
  if pg_catalog.jsonb_typeof(p_payload -> 'profile_draft') = 'object' then
    v_draft := p_payload -> 'profile_draft';
  elsif pg_catalog.jsonb_typeof(p_payload -> 'profile_update' -> 'draft') = 'object' then
    v_draft := p_payload -> 'profile_update' -> 'draft';
  else
    return;
  end if;
  select autore_annuncio into v_profile_id from public.annuncio where uuid = (p_result ->> 'announcementId')::uuid;
  if v_profile_id is null then raise exception using errcode = 'P0001', message = 'PROFILE_NOT_FOUND'; end if;
  perform private.save_profile_name_anonymity_v1(v_profile_id, p_payload ->> 'profile_type', v_draft);
end;
$$;


ALTER FUNCTION private.finalize_profile_name_anonymity_v1(p_result jsonb, p_payload jsonb) OWNER TO postgres;

-- FUNCTION: private.finalize_registration_current_teams_v1(uuid, jsonb)
CREATE FUNCTION private.finalize_registration_current_teams_v1(p_user uuid, p_payload jsonb) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare v_profile uuid; v_entry jsonb;
begin
  if p_payload is null then return; end if;
  select p.uuid into v_profile from public.profilo p join public.utente u on u.utente_uuid=p.uuid_utente
    where u.auth_user_uuid=p_user and u.registrato_il is not null;
  if v_profile is null then raise exception 'PROFILE_NOT_FOUND'; end if;
  for v_entry in select value from jsonb_array_elements(p_payload->'profiles')
    order by case value->>'type' when 'squadra' then 0 else 1 end loop
    perform private.save_current_team_fields_v1(v_profile,v_entry->>'type',v_entry->'draft');
  end loop;
end;
$$;


ALTER FUNCTION private.finalize_registration_current_teams_v1(p_user uuid, p_payload jsonb) OWNER TO postgres;

-- FUNCTION: private.finalize_updated_profile_fields_v1(jsonb, jsonb)
CREATE FUNCTION private.finalize_updated_profile_fields_v1(p_result jsonb, p_payload jsonb) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare v_profile_id uuid;
begin
  if p_result ->> 'status' is distinct from 'success'
    or coalesce((p_result ->> 'idempotent')::boolean, false) then return; end if;
  select autore_annuncio into v_profile_id from public.annuncio where uuid = (p_result ->> 'announcementId')::uuid;
  if v_profile_id is null then raise exception using errcode = 'P0001', message = 'PROFILE_NOT_FOUND'; end if;
  perform private.assert_updated_profile_fields_v1(v_profile_id, p_payload ->> 'profile_type');
end;
$$;


ALTER FUNCTION private.finalize_updated_profile_fields_v1(p_result jsonb, p_payload jsonb) OWNER TO postgres;

-- FUNCTION: private.follow_default_type(uuid)
CREATE FUNCTION private.follow_default_type(p_id uuid) RETURNS text
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
  select t.type from public.profilo p cross join unnest(array[
    'giocatore','squadra','staff-sportivo','arbitro','torneo-evento',
    'campi-impianti-sportivi','servizi-consulenze','creators']) with ordinality as t(type, position)
  where p.uuid = p_id and private.notification_profile_ref(p_id,t.type) is not null
  order by (t.type = p.tipologia_principale) desc, t.position limit 1;
$$;


ALTER FUNCTION private.follow_default_type(p_id uuid) OWNER TO postgres;

-- FUNCTION: private.get_admin_announcement_before_create_v1(uuid)
CREATE FUNCTION private.get_admin_announcement_before_create_v1(p_id uuid) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO ''
    SET "TimeZone" TO 'UTC'
    AS $$
declare snapshot jsonb;
begin
  if current_setting('role',true) is distinct from 'authenticated' then raise exception using errcode='42501',message='ADMIN_ACCESS_DENIED'; end if;
  perform private.require_admin_context_v1();
  if p_id is null then raise exception using errcode='22023',message='ADMIN_ANNOUNCEMENT_ID_INVALID'; end if;
  snapshot:=private.admin_announcement_snapshot_v1(p_id);
  if snapshot is null then return null; end if;
  return private.project_admin_announcement_v1(snapshot);
end;
$$;


ALTER FUNCTION private.get_admin_announcement_before_create_v1(p_id uuid) OWNER TO postgres;

-- FUNCTION: private.get_admin_announcement_before_whatsapp_v1(uuid)
CREATE FUNCTION private.get_admin_announcement_before_whatsapp_v1(p_id uuid) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare result jsonb; origin jsonb; begin
  result:=private.get_admin_announcement_before_create_v1(p_id); if result is null then return null; end if;
  origin:=private.admin_creation_origin_v1(p_id);
  return jsonb_set(result,'{summary}',result->'summary'||jsonb_build_object('fromWhatsApp',case when origin is null then null else origin->>'kind'='whatsapp' end))||jsonb_build_object('origin',origin);
end $$;


ALTER FUNCTION private.get_admin_announcement_before_whatsapp_v1(p_id uuid) OWNER TO postgres;

-- FUNCTION: private.get_admin_announcement_v1(uuid)
CREATE FUNCTION private.get_admin_announcement_v1(p_id uuid) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$ declare result jsonb; begin
  result:=private.get_admin_announcement_before_whatsapp_v1(p_id); if result is null then return null; end if;
  return jsonb_set(result,'{summary}',result->'summary'||jsonb_build_object('whatsappStatus',private.announcement_whatsapp_status_v1(p_id),'whatsappAvailable',true));
end $$;


ALTER FUNCTION private.get_admin_announcement_v1(p_id uuid) OWNER TO postgres;

-- FUNCTION: private.guard_admin_announcement_visibility_v1()
CREATE FUNCTION private.guard_admin_announcement_visibility_v1() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
begin
  if (tg_op='INSERT' and new.oscurato_da_admin) or
    (tg_op='UPDATE' and new.oscurato_da_admin is distinct from old.oscurato_da_admin) then
    if current_user <> 'postgres' then
      raise exception using errcode='42501',message='ADMIN_VISIBILITY_HOLD_PROTECTED';
    end if;
  end if;
  if new.oscurato_da_admin and new.nascosto is distinct from true then
    raise exception using errcode='42501',message='ADMIN_ANNOUNCEMENT_HIDDEN';
  end if;
  return new;
end $$;


ALTER FUNCTION private.guard_admin_announcement_visibility_v1() OWNER TO postgres;

-- FUNCTION: private.guard_announcement_trash_v1()
CREATE FUNCTION private.guard_announcement_trash_v1() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
begin
  if tg_op='DELETE' then
    if old.eliminato_il is not null then raise exception using errcode='42501',message='ANNOUNCEMENT_TRASH_PROTECTED'; end if;
    return old;
  end if;
  if tg_op='INSERT' then
    if new.eliminato_il is not null and current_user<>'postgres' then raise exception using errcode='42501',message='ANNOUNCEMENT_TRASH_PROTECTED'; end if;
    return new;
  end if;
  if (new.eliminato_il,new.eliminato_da) is distinct from (old.eliminato_il,old.eliminato_da) and current_user<>'postgres' then
    raise exception using errcode='42501',message='ANNOUNCEMENT_TRASH_PROTECTED';
  end if;
  if old.eliminato_il is not null and new.eliminato_il is not null then
    if (new.eliminato_il,new.eliminato_da) is distinct from (old.eliminato_il,old.eliminato_da)
      or (to_jsonb(new)-array['stato_annuncio','livello_annuncio','priorita_attiva','priorita_inizio_il','priorita_fine_il','info_stato_annuncio','ultima_modifica_il','ultima_modifica_da'])
        is distinct from (to_jsonb(old)-array['stato_annuncio','livello_annuncio','priorita_attiva','priorita_inizio_il','priorita_fine_il','info_stato_annuncio','ultima_modifica_il','ultima_modifica_da'])
      or (new.stato_annuncio is distinct from old.stato_annuncio and not(old.stato_annuncio is not distinct from 'in_attesa_pagamento' and new.stato_annuncio is not distinct from 'in_revisione')) then
      raise exception using errcode='42501',message='ANNOUNCEMENT_TRASH_PROTECTED';
    end if;
  end if;
  return new;
end $$;


ALTER FUNCTION private.guard_announcement_trash_v1() OWNER TO postgres;

-- FUNCTION: private.guard_professional_location_v1()
CREATE FUNCTION private.guard_professional_location_v1() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare
  v_profile_id uuid;
  v_type text;
  v_regions text[];
begin
  if tg_table_name = 'localita_profilo' then
    if new.sottoprofilo is distinct from 'servizi-consulenze' then return new; end if;
    v_profile_id := new.uuid_profilo;
  else
    select autore_annuncio, tipologia_annuncio into v_profile_id, v_type
    from public.annuncio where uuid = new.uuid_annuncio;
    if v_type is distinct from 'annuncio_servizi_consulenze' then return new; end if;
  end if;
  v_regions := private.lock_professional_regions_v1(v_profile_id);
  if not (new.regione = any(v_regions)) then
    raise exception using errcode = '22023', message = case tg_table_name
      when 'localita_profilo' then 'PROFESSIONAL_PROFILE_AREA_NOT_ALLOWED'
      else 'PROFESSIONAL_ANNOUNCEMENT_AREA_NOT_ALLOWED'
    end;
  end if;
  return new;
end;
$$;


ALTER FUNCTION private.guard_professional_location_v1() OWNER TO postgres;

-- FUNCTION: private.guard_regional_announcement_identity()
CREATE FUNCTION private.guard_regional_announcement_identity() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
begin
  if tg_op='UPDATE' and (new.gruppo_pubblicazione,new.regione_pubblicazione) is distinct from (old.gruppo_pubblicazione,old.regione_pubblicazione) and current_user<>'postgres' then
    raise exception 'REGIONAL_IDENTITY_PROTECTED' using errcode='42501';
  end if;
  return new;
end $$;


ALTER FUNCTION private.guard_regional_announcement_identity() OWNER TO postgres;

-- FUNCTION: private.handle_auth_user_created()
CREATE FUNCTION private.handle_auth_user_created() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $_$
declare
  v_intent_text text;
  v_intent_token uuid;
  v_payload jsonb;
begin
  if new.email is null then
    return new;
  end if;

  -- raw_user_meta_data is user-controlled. account_origin is deliberately not
  -- an authorization input: only a valid, server-created, email-bound intent
  -- may provision an official application user and profile.
  v_intent_text := new.raw_user_meta_data ->> 'registration_intent';
  if v_intent_text is null then
    return new;
  end if;

  if v_intent_text !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$' then
    raise exception using errcode = '22023', message = 'INVALID_REGISTRATION_INTENT';
  end if;

  v_intent_token := v_intent_text::uuid;

  delete from private.registration_intent
  where token = v_intent_token
    and expires_at > now()
    and normalized_email = lower(btrim(new.email))
  returning payload into v_payload;

  if v_payload is null then
    raise exception using errcode = '22023', message = 'INVALID_REGISTRATION_INTENT';
  end if;

  perform private.provision_auth_user(new.id, new.email, v_payload);

  update auth.users
  set raw_user_meta_data = coalesce(raw_user_meta_data, '{}'::jsonb) - 'registration_intent'
  where id = new.id;

  return new;
end;
$_$;


ALTER FUNCTION private.handle_auth_user_created() OWNER TO postgres;

-- FUNCTION: private.handle_auth_user_email_updated()
CREATE FUNCTION private.handle_auth_user_email_updated() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_normalized_email text;
begin
  if new.email is null or new.email is not distinct from old.email then
    return new;
  end if;

  v_normalized_email := lower(btrim(new.email));
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('utente-email:' || v_normalized_email, 0)
  );

  if exists (
    select 1
    from public.utente as duplicate_email_user
    where lower(btrim(duplicate_email_user.indirizzo_email)) = v_normalized_email
      and duplicate_email_user.auth_user_uuid <> new.id
  ) then
    raise exception using
      errcode = '28000',
      message = 'EMAIL_ACCOUNT_MISMATCH';
  end if;

  update public.utente
  set
    indirizzo_email = v_normalized_email,
    ultima_modifica_il = now()
  where auth_user_uuid = new.id;

  return new;
end;
$$;


ALTER FUNCTION private.handle_auth_user_email_updated() OWNER TO postgres;

-- FUNCTION: private.interest_subprofile_id(uuid, text)
CREATE FUNCTION private.interest_subprofile_id(p_profile_uuid uuid, p_type text) RETURNS bigint
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare v_id bigint;
begin
    if private.profile_is_admin_hidden_v1(p_profile_uuid,p_type) then raise exception 'PROFILE_NOT_FOUND' using errcode='22023'; end if;
  case p_type
    when 'giocatore' then select id into v_id from public.profilo_giocatore where uuid_profilo = p_profile_uuid and nascosto is false for share;
    when 'squadra' then select id into v_id from public.profilo_squadra where uuid_profilo = p_profile_uuid and nascosto is false for share;
    when 'staff-sportivo' then select id into v_id from public.profilo_staff_sportivo where uuid_profilo = p_profile_uuid and nascosto is false for share;
    when 'arbitro' then select id into v_id from public.profilo_arbitro where uuid_profilo = p_profile_uuid and nascosto is false for share;
    when 'torneo-evento' then select id into v_id from public.profilo_torneo_evento where uuid_profilo = p_profile_uuid and nascosto is false for share;
    when 'campi-impianti-sportivi' then select id into v_id from public.profilo_campi_impianti where uuid_profilo = p_profile_uuid and nascosto is false for share;
    when 'servizi-consulenze' then select id into v_id from public.profilo_servizi_consulenze where uuid_profilo = p_profile_uuid and nascosto is false for share;
    when 'creators' then select id into v_id from public.profilo_creator where uuid_profilo = p_profile_uuid and nascosto is false for share;
    else return null;
  end case;
  return v_id;
end;
$$;


ALTER FUNCTION private.interest_subprofile_id(p_profile_uuid uuid, p_type text) OWNER TO postgres;

-- FUNCTION: private.keep_invitation_code_stable()
CREATE FUNCTION private.keep_invitation_code_stable() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
begin
  if old.codice_invito is not null
    and new.codice_invito is distinct from old.codice_invito then
    raise exception using errcode = '22023', message = 'INVITATION_CODE_IMMUTABLE';
  end if;
  return new;
end;
$$;


ALTER FUNCTION private.keep_invitation_code_stable() OWNER TO postgres;

-- FUNCTION: private.list_admin_announcements_before_create_v1(jsonb)
CREATE FUNCTION private.list_admin_announcements_before_create_v1(p_query jsonb DEFAULT '{}'::jsonb) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO ''
    SET "TimeZone" TO 'UTC'
    AS $_$
declare
  v_search text := ''; v_status text; v_type text; v_visibility text := 'all'; v_trash text := 'exclude';
  v_limit integer := 30; v_filters jsonb; v_cursor jsonb; v_cursor_id uuid;
  v_cursor_date timestamptz; v_cursor_present boolean := false; v_result jsonb;
begin
  -- The original role survives SECURITY DEFINER; a technical key is not a user.
  if pg_catalog.current_setting('role', true) is distinct from 'authenticated' then
    raise exception using errcode='42501', message='ADMIN_ACCESS_DENIED';
  end if;
  perform private.require_admin_context_v1();

  if p_query is null or pg_catalog.jsonb_typeof(p_query) is distinct from 'object' then
    raise exception using errcode='22023', message='ADMIN_ANNOUNCEMENT_QUERY_INVALID';
  end if;
  if exists (select 1 from pg_catalog.jsonb_object_keys(p_query) k where k not in ('search','status','type','visibility','trash','limit','cursor'))
    or (p_query ? 'search' and pg_catalog.jsonb_typeof(p_query->'search') is distinct from 'string')
    or (p_query ? 'visibility' and pg_catalog.jsonb_typeof(p_query->'visibility') is distinct from 'string')
    or (p_query ? 'status' and pg_catalog.jsonb_typeof(p_query->'status') not in ('string','null'))
    or (p_query ? 'type' and pg_catalog.jsonb_typeof(p_query->'type') not in ('string','null')) then
    raise exception using errcode='22023', message='ADMIN_ANNOUNCEMENT_QUERY_INVALID';
  end if;
  -- Same whitespace set as ECMAScript String.trim(), independent of DB locale.
  v_search := pg_catalog.btrim(coalesce(p_query->>'search',''),
    U&'\0009\000A\000B\000C\000D\0020\00A0\1680\2000\2001\2002\2003\2004\2005\2006\2007\2008\2009\200A\2028\2029\202F\205F\3000\FEFF');
  if pg_catalog.length(v_search) > 200 then
    raise exception using errcode='22023', message='ADMIN_ANNOUNCEMENT_QUERY_INVALID';
  end if;
  if v_search ~* '^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$' then v_search := pg_catalog.lower(v_search); end if;
  v_status := p_query->>'status'; v_type := p_query->>'type';
  v_visibility := coalesce(p_query->>'visibility','all');
  if (v_status is not null and v_status collate "C" not in ('pubblicato','in_revisione','rifiutato','in_attesa_pagamento'))
    or (v_type is not null and v_type collate "C" not in (
      'annuncio_giocatore','annuncio_squadra_cerca_giocatore','annuncio_squadra_cerca_staff',
      'annuncio_squadra_cerca_partita','annuncio_squadra_cerca_sponsor','annuncio_staff_sportivo',
      'annuncio_arbitro','annuncio_torneo_evento','annuncio_campo_impianto','annuncio_servizi_consulenze','annuncio_creators'))
    or v_visibility collate "C" not in ('all','shown','hidden','unknown') then
    raise exception using errcode='22023', message='ADMIN_ANNOUNCEMENT_QUERY_INVALID';
  end if;
  v_trash:=coalesce(p_query->>'trash','exclude');
  if v_trash collate "C" not in ('exclude','only','all') or (p_query ? 'trash' and jsonb_typeof(p_query->'trash')<>'string') then raise exception using errcode='22023',message='ADMIN_ANNOUNCEMENT_QUERY_INVALID'; end if;
  if p_query ? 'limit' then
    if pg_catalog.jsonb_typeof(p_query->'limit') is distinct from 'number' or (p_query->>'limit') !~ '^[0-9]{1,2}$' then
      raise exception using errcode='22023', message='ADMIN_ANNOUNCEMENT_QUERY_INVALID';
    end if;
    v_limit := (p_query->>'limit')::integer;
    if v_limit < 1 or v_limit > 30 then
      raise exception using errcode='22023', message='ADMIN_ANNOUNCEMENT_QUERY_INVALID';
    end if;
  end if;
  v_filters := pg_catalog.jsonb_build_object('search',v_search,'status',v_status,'type',v_type,'visibility',v_visibility,'trash',v_trash);
  v_cursor := p_query->'cursor';
  if v_cursor is not null and v_cursor <> 'null'::jsonb then
    if pg_catalog.jsonb_typeof(v_cursor) is distinct from 'object' then
      raise exception using errcode='22023', message='ADMIN_ANNOUNCEMENT_QUERY_INVALID';
    end if;
    if (select count(*) from pg_catalog.jsonb_object_keys(v_cursor)) <> 4
      or not (v_cursor ?& array['v','createdAt','id','filters'])
      or v_cursor->'v' is distinct from '2'::jsonb or v_cursor->'filters' is distinct from v_filters
      or pg_catalog.jsonb_typeof(v_cursor->'id') is distinct from 'string'
      or (v_cursor->>'id') !~ '^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$'
      or pg_catalog.jsonb_typeof(v_cursor->'createdAt') not in ('string','null') then
      raise exception using errcode='22023', message='ADMIN_ANNOUNCEMENT_QUERY_INVALID';
    end if;
    v_cursor_present := true; v_cursor_id := (v_cursor->>'id')::uuid;
    if v_cursor->>'createdAt' is not null then
      if (v_cursor->>'createdAt') !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}\.[0-9]{6}Z$' then
        raise exception using errcode='22023', message='ADMIN_ANNOUNCEMENT_QUERY_INVALID';
      end if;
      begin
        v_cursor_date := (v_cursor->>'createdAt')::timestamptz;
      exception when invalid_datetime_format or datetime_field_overflow then
        raise exception using errcode='22023', message='ADMIN_ANNOUNCEMENT_QUERY_INVALID';
      end;
      if pg_catalog.to_char(v_cursor_date,'YYYY-MM-DD"T"HH24:MI:SS.US"Z"') <> v_cursor->>'createdAt' then
        raise exception using errcode='22023', message='ADMIN_ANNOUNCEMENT_QUERY_INVALID';
      end if;
    end if;
  end if;

  with candidates as materialized (
    select a.* from public.annuncio a
    where (v_trash='all' or (v_trash='exclude' and a.eliminato_il is null) or (v_trash='only' and a.eliminato_il is not null))
      and (v_status is null or a.stato_annuncio collate "C" = v_status)
      and (v_type is null or a.tipologia_annuncio collate "C" = v_type)
      and (v_visibility = 'all' or (v_visibility = 'shown' and a.nascosto is false and a.profile_admin_hidden is false)
        or (v_visibility = 'hidden' and (a.nascosto is true or a.profile_admin_hidden is true)) or (v_visibility = 'unknown' and a.nascosto is null))
      and (v_search = '' or case when v_search ~ '^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$'
        then a.uuid = v_search::uuid else a.titolo_annuncio ilike
          '%' || pg_catalog.replace(pg_catalog.replace(pg_catalog.replace(v_search, E'\\', E'\\\\'), '%', E'\\%'), '_', E'\\_') || '%' escape E'\\' end)
      and (not v_cursor_present or
        (v_cursor_date is null and a.creato_il is null and a.uuid < v_cursor_id) or
        (v_cursor_date is not null and (a.creato_il < v_cursor_date or a.creato_il is null or
          (a.creato_il = v_cursor_date and a.uuid < v_cursor_id))))
    order by a.creato_il desc nulls last, a.uuid desc limit v_limit + 1
  ), page as materialized (
    select * from candidates order by creato_il desc nulls last, uuid desc limit v_limit
  ), enriched as (
    select a.creato_il, a.uuid, pg_catalog.jsonb_build_object(
      'id',a.uuid,'title',a.titolo_annuncio,
      'displayTitle',private.admin_announcement_list_title_v1(a.uuid,a.tipologia_annuncio,a.titolo_annuncio),
      'type',a.tipologia_annuncio,'status',a.stato_annuncio,
      'trashed',a.eliminato_il is not null,'hidden',(a.nascosto or a.profile_admin_hidden),'private',a.privato,'creatorId',a.creato_da,
      'createdAt',pg_catalog.to_char(a.creato_il,'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'),
      'updatedAt',pg_catalog.to_char(a.ultima_modifica_il,'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'),
      'rowFingerprint',pg_catalog.md5(pg_catalog.to_jsonb(a)::text),
      'author',pg_catalog.jsonb_build_object('profileId',a.autore_annuncio,'userId',p.uuid_utente,
        'displayName',coalesce(nullif(pg_catalog.btrim(display.name),''),'Profilo non disponibile'),
        'anonymous',display.anonymous,'available',nullif(pg_catalog.btrim(display.name),'') is not null)
    ) as item
    from page a
    left join public.profilo p on p.uuid = a.autore_annuncio and p.nascosto is false
    left join lateral (
      select names.name, names.anonymous from (
        select g.id, case when g.nominativo_anonimo is true then 'Giocatore' when g.nominativo_anonimo is false then pg_catalog.btrim(concat_ws(' ',g.nome,g.cognome)) end as name,
          g.nominativo_anonimo as anonymous from public.profilo_giocatore g where g.uuid_profilo=p.uuid and g.nascosto is false and a.tipologia_annuncio collate "C"='annuncio_giocatore'
        union all
        select s.id, case when s.nominativo_anonimo is true then 'Squadra' when s.nominativo_anonimo is false then s.nome_societa end, s.nominativo_anonimo
          from public.profilo_squadra s where s.uuid_profilo=p.uuid and s.nascosto is false and a.tipologia_annuncio collate "C" in ('annuncio_squadra_cerca_giocatore','annuncio_squadra_cerca_staff','annuncio_squadra_cerca_partita','annuncio_squadra_cerca_sponsor')
        union all
        select s.id, case when s.nominativo_anonimo is true then 'Staff sportivo' when s.nominativo_anonimo is false then pg_catalog.btrim(concat_ws(' ',s.nome,s.cognome)) end, s.nominativo_anonimo
          from public.profilo_staff_sportivo s where s.uuid_profilo=p.uuid and s.nascosto is false and a.tipologia_annuncio collate "C"='annuncio_staff_sportivo'
        union all
        select r.id, case when r.nominativo_anonimo is true then 'Arbitro' when r.nominativo_anonimo is false then pg_catalog.btrim(concat_ws(' ',r.nome,r.cognome)) end, r.nominativo_anonimo
          from public.profilo_arbitro r where r.uuid_profilo=p.uuid and r.nascosto is false and a.tipologia_annuncio collate "C"='annuncio_arbitro'
        union all
        select s.id, s.nome, false from public.profilo_servizi_consulenze s where s.uuid_profilo=p.uuid and s.nascosto is false and a.tipologia_annuncio collate "C"='annuncio_servizi_consulenze'
        union all
        select c.id, c.nome_creator, false from public.profilo_creator c where c.uuid_profilo=p.uuid and c.nascosto is false and a.tipologia_annuncio collate "C"='annuncio_creators'
        union all
        select e.id, e.nome_organizzazione, false from public.profilo_torneo_evento e where e.uuid_profilo=p.uuid and e.nascosto is false and a.tipologia_annuncio collate "C"='annuncio_torneo_evento'
        union all
        select c.id, c.nome_organizzazione, false from public.profilo_campi_impianti c where c.uuid_profilo=p.uuid and c.nascosto is false and a.tipologia_annuncio collate "C"='annuncio_campo_impianto'
      ) names order by names.id limit 1
    ) display on true
  )
  select pg_catalog.jsonb_build_object(
    'items',coalesce((select pg_catalog.jsonb_agg(item order by creato_il desc nulls last, uuid desc) from enriched),'[]'::jsonb),
    'hasMore',(select count(*) > v_limit from candidates),
    'nextCursor',case when (select count(*) > v_limit from candidates) then (
      select pg_catalog.jsonb_build_object('v',2,'id',uuid,'createdAt',pg_catalog.to_char(creato_il,'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'),'filters',v_filters)
      from page order by creato_il asc nulls first, uuid asc limit 1
    ) else null end
  ) into v_result;
  return v_result;
end;
$_$;


ALTER FUNCTION private.list_admin_announcements_before_create_v1(p_query jsonb) OWNER TO postgres;

-- FUNCTION: private.list_admin_announcements_before_whatsapp_v1(jsonb)
CREATE FUNCTION private.list_admin_announcements_before_whatsapp_v1(p_query jsonb DEFAULT '{}'::jsonb) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare result jsonb; begin
  result:=private.list_admin_announcements_before_create_v1(p_query);
  return jsonb_set(result,'{items}',coalesce((select jsonb_agg(v||jsonb_build_object('fromWhatsApp',case when private.admin_creation_origin_v1((v->>'id')::uuid) is null then null else private.admin_creation_origin_v1((v->>'id')::uuid)->>'kind'='whatsapp' end)) from jsonb_array_elements(result->'items') v),'[]'));
end $$;


ALTER FUNCTION private.list_admin_announcements_before_whatsapp_v1(p_query jsonb) OWNER TO postgres;

-- FUNCTION: private.list_admin_announcements_v1(jsonb)
CREATE FUNCTION private.list_admin_announcements_v1(p_query jsonb DEFAULT '{}'::jsonb) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$ declare result jsonb; begin
  result:=private.list_admin_announcements_before_whatsapp_v1(p_query);
  return jsonb_set(result,'{items}',coalesce((select jsonb_agg(v||jsonb_build_object('whatsappStatus',private.announcement_whatsapp_status_v1((v->>'id')::uuid),'whatsappAvailable',true)) from jsonb_array_elements(result->'items') v),'[]'));
end $$;


ALTER FUNCTION private.list_admin_announcements_v1(p_query jsonb) OWNER TO postgres;

-- FUNCTION: private.lock_announcement_child_parent_v1()
CREATE FUNCTION private.lock_announcement_child_parent_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare v_old uuid; v_new uuid; v_id uuid;
begin
  if tg_op <> 'INSERT' then v_old:=old.uuid_annuncio; end if;
  if tg_op <> 'DELETE' then v_new:=new.uuid_annuncio; end if;
  for v_id in select distinct x from unnest(array[v_old,v_new]) x where x is not null order by x loop
    perform 1 from public.annuncio where uuid=v_id for update nowait; if exists(select 1 from public.annuncio where uuid=v_id and eliminato_il is not null) then raise exception using errcode='42501',message='ANNOUNCEMENT_TRASH_PROTECTED'; end if;
  end loop;
  if tg_op='DELETE' then return old; end if;
  return new;
end $$;


ALTER FUNCTION private.lock_announcement_child_parent_v1() OWNER TO postgres;

-- FUNCTION: private.lock_professional_regions_v1(uuid)
CREATE FUNCTION private.lock_professional_regions_v1(p_profile_id uuid) RETURNS text[]
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare
  v_regions text[];
begin
  -- Hold the grant until the whole profile/publication transaction finishes.
  -- A concurrent revocation either runs first, or prunes the committed locations.
  select access.allowed_regions into v_regions
  from public.restricted_profile_access as access
  where access.profile_id = p_profile_id and access.profile_type = 'servizi-consulenze'
  for share;
  if not found then
    raise exception using errcode = '42501', message = 'PROFILE_ACCESS_DENIED';
  end if;
  if pg_catalog.cardinality(v_regions) = 0 then
    raise exception using errcode = '22023', message = 'PROFESSIONAL_REGIONS_REQUIRED';
  end if;
  return v_regions;
end;
$$;


ALTER FUNCTION private.lock_professional_regions_v1(p_profile_id uuid) OWNER TO postgres;

-- FUNCTION: private.manage_priority_announcement_lifecycle_v1()
CREATE FUNCTION private.manage_priority_announcement_lifecycle_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_receipt private.announcement_submission%rowtype;
  v_now timestamptz := pg_catalog.statement_timestamp();
begin
  if tg_op = 'DELETE' then
    update private.announcement_submission
    set refund_required_at = coalesce(refund_required_at, v_now)
    where announcement_id = old.uuid
      and requested_visibility = 'prioritario'
      and paid_at is not null
      and coalesce(stripe_amount_total, 799) > 0
      and refunded_at is null
      and old.priorita_inizio_il is null;
    return old;
  end if;

  if new.stato_annuncio = 'pubblicato'
    and old.stato_annuncio is distinct from new.stato_annuncio
    and new.livello_annuncio = 'prioritario' then
    select *
    into v_receipt
    from private.announcement_submission
    where announcement_id = new.uuid
      and requested_visibility = 'prioritario'
    for update;

    if not found
      or v_receipt.paid_at is null
      or v_receipt.refund_required_at is not null
      or v_receipt.refunded_at is not null then
      raise exception using errcode = '42501', message = 'PRIORITY_PAYMENT_REQUIRED';
    end if;

    new.priorita_attiva := true;
    new.priorita_inizio_il := v_now;
    new.priorita_fine_il := v_now + interval '7 days';
    new.info_stato_annuncio := 'Annuncio pubblicato con priorità per 7 giorni.';
  end if;

  if new.stato_annuncio = 'rifiutato'
    and old.stato_annuncio is distinct from new.stato_annuncio then
    update private.announcement_submission
    set refund_required_at = coalesce(refund_required_at, v_now)
    where announcement_id = new.uuid
      and requested_visibility = 'prioritario'
      and paid_at is not null
      and coalesce(stripe_amount_total, 799) > 0
      and refunded_at is null
      and old.priorita_inizio_il is null;

    new.priorita_attiva := false;
  end if;

  return new;
end;
$$;


ALTER FUNCTION private.manage_priority_announcement_lifecycle_v1() OWNER TO postgres;

-- FUNCTION: private.moderate_admin_announcement_v1(uuid, text, text, text)
CREATE FUNCTION private.moderate_admin_announcement_v1(p_id uuid, p_operation text, p_fingerprint text, p_reason text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    SET "TimeZone" TO 'UTC'
    AS $_$
declare actor record; snapshot jsonb; detail jsonb; b jsonb; fingerprint text;
  reason text:=nullif(btrim(p_reason),''); event_id uuid; correlation uuid:=gen_random_uuid(); changes jsonb;
begin
  if current_setting('role',true) is distinct from 'authenticated' then
    raise exception using errcode='42501',message='ADMIN_ACCESS_DENIED';
  end if;
  select * into actor from private.require_admin_context_v1();
  if p_id is null or p_operation is null or p_operation collate "C" not in ('approve','reject','hide','show','trash','restore')
    or p_fingerprint is null or p_fingerprint !~ '^content-v1:[0-9a-f]{64}$'
    or (p_operation in ('reject','hide','trash') and (reason is null or reason !~ '[^[:space:]]'))
    or char_length(reason)>1000 or (p_operation in ('approve','show','restore') and reason is not null) then
    return jsonb_build_object('status','invalid','correlationId',correlation);
  end if;
  begin
    perform 1 from private.announcement_submission where announcement_id=p_id order by submission_id for update nowait;
    perform 1 from public.annuncio where uuid=p_id for update nowait;
    if not found then return jsonb_build_object('status','not_found','correlationId',correlation); end if;
    -- A separate volatile statement after the locks obtains the current snapshot.
    snapshot:=private.admin_announcement_snapshot_v1(p_id); b:=snapshot->'base';
    fingerprint:='content-v1:'||encode(sha256(convert_to(snapshot::text,'UTF8')),'hex');
    if fingerprint<>p_fingerprint then return jsonb_build_object('status','conflict','correlationId',correlation); end if;
    detail:=private.project_admin_announcement_v1(snapshot);
    if not (detail#>>array['moderation','capabilities',p_operation,'allowed'])::boolean then
      return jsonb_build_object('status','not_allowed','reason',detail#>>array['moderation','capabilities',p_operation,'reason'],'correlationId',correlation);
    end if;
    if p_operation in ('trash','restore') then
      changes:=jsonb_build_object('trashed',jsonb_build_object('before',b->>'eliminato_il' is not null,'after',p_operation='trash'));
      if b->'nascosto' is distinct from 'true'::jsonb then
        changes:=changes||jsonb_build_object('hidden',jsonb_build_object('before',b->'nascosto','after',true));
      end if;
      update public.annuncio set eliminato_il=case when p_operation='trash' then statement_timestamp() else null end,
        eliminato_da=case when p_operation='trash' then actor.utente_uuid else null end,nascosto=true,oscurato_da_admin=true,
        info_stato_annuncio=case when p_operation='restore' then 'Annuncio ripristinato dal cestino. Rimane oscurato fino alla verifica amministrativa.' else info_stato_annuncio end,
        ultima_modifica_da=actor.utente_uuid,ultima_modifica_il=statement_timestamp() where uuid=p_id;
    elsif p_operation in ('approve','reject') then
      changes:=jsonb_build_object('status',jsonb_build_object('before',b->'stato_annuncio','after',case when p_operation='approve' then 'pubblicato' else 'rifiutato' end));
      update public.annuncio set stato_annuncio=case when p_operation='approve' then 'pubblicato' else 'rifiutato' end,
        info_stato_annuncio=case when p_operation='approve' then 'Annuncio approvato.' else 'Annuncio non approvato. Motivo: '||reason end,
        ultima_modifica_da=actor.utente_uuid,ultima_modifica_il=statement_timestamp() where uuid=p_id;
    else
      changes:=jsonb_build_object('hidden',jsonb_build_object('before',b->'nascosto','after',p_operation='hide'));
      update public.annuncio set nascosto=p_operation='hide',oscurato_da_admin=p_operation='hide',
        info_stato_annuncio=case when p_operation='hide' then 'Annuncio oscurato. Motivo: '||reason else 'Oscuramento rimosso. Lo stato di moderazione rimane invariato.' end,
        ultima_modifica_da=actor.utente_uuid,ultima_modifica_il=statement_timestamp() where uuid=p_id;
    end if;
    event_id:=private.append_admin_audit_event_v1(actor.auth_user_uuid,actor.utente_uuid,'announcement.'||p_operation,
      'announcement',p_id,'success',correlation,reason,null,changes,'{}');
    return jsonb_build_object('status','ok','id',p_id,'eventId',event_id,'correlationId',correlation);
  exception
    when lock_not_available or deadlock_detected or serialization_failure then
      return jsonb_build_object('status','conflict','correlationId',correlation);
    when insufficient_privilege then
      if sqlerrm='PRIORITY_PAYMENT_REQUIRED' then return jsonb_build_object('status','not_allowed','reason','PAYMENT_REQUIRED','correlationId',correlation); end if;
      return jsonb_build_object('status','unavailable','correlationId',correlation);
    when others then
      -- Subtransaction rollback includes mutation, priority, notifications, audit.
      -- Never serialize SQL exception messages or original data to the client.
      return jsonb_build_object('status','unavailable','correlationId',correlation);
  end;
end $_$;


ALTER FUNCTION private.moderate_admin_announcement_v1(p_id uuid, p_operation text, p_fingerprint text, p_reason text) OWNER TO postgres;

-- FUNCTION: private.notification_display_ref(jsonb, boolean)
CREATE FUNCTION private.notification_display_ref(p_ref jsonb, p_owner_target boolean DEFAULT false) RETURNS jsonb
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare v_href text; v_current jsonb; v_label text;
begin if p_ref->>'kind'='annuncio' and exists(select 1 from public.annuncio where uuid=(p_ref->>'id')::uuid and eliminato_il is not null) then return jsonb_build_object('label','Annuncio non più disponibile','href',null); end if;
  if p_ref is null or p_ref = 'null'::jsonb then return null; end if;
  if p_ref->>'kind' = 'profilo' then
    v_current := private.notification_profile_ref((p_ref->>'id')::uuid,p_ref->>'type');
    v_label := coalesce(nullif(nullif(btrim(v_current->>'label'), ''), 'Profilo'),
      private.notification_profile_type_label(p_ref->>'type'));
    if v_current is not null then
      v_href := '/dettagli-profilo?id='||(p_ref->>'id')||'&type='||(p_ref->>'type');
    end if;
  else
    v_current := private.notification_target_ref((p_ref->>'id')::uuid,null);
    v_label := coalesce(v_current->>'label', nullif(nullif(btrim(p_ref->>'label'), ''), 'Annuncio'), 'Annuncio non più disponibile');
    if v_current is not null then
      if p_owner_target then v_href := '/il-tuo-profilo?sezione=annunci';
      elsif exists (select 1 from public.annuncio where uuid = (p_ref->>'id')::uuid and stato_annuncio = 'pubblicato' and privato is false and nascosto is false) then
        v_href := '/dettagli-annuncio?id='||(p_ref->>'id');
      end if;
    end if;
  end if;
  return jsonb_build_object('label',v_label,'href',v_href);
end;
$$;


ALTER FUNCTION private.notification_display_ref(p_ref jsonb, p_owner_target boolean) OWNER TO postgres;

-- FUNCTION: private.notification_profile_ref(uuid, text)
CREATE FUNCTION private.notification_profile_ref(p_id uuid, p_type text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare v_type text; v_detail jsonb; v_label text;
begin
  select coalesce(p_type, tipologia_principale) into v_type from public.profilo
    where uuid = p_id and nascosto is false and uuid_utente is not null;
  if not found then return null; end if;
  case v_type
    when 'giocatore' then select to_jsonb(p) into v_detail from public.profilo_giocatore p where uuid_profilo = p_id and nascosto is false;
    when 'squadra' then select to_jsonb(p) into v_detail from public.profilo_squadra p where uuid_profilo = p_id and nascosto is false;
    when 'staff-sportivo' then select to_jsonb(p) into v_detail from public.profilo_staff_sportivo p where uuid_profilo = p_id and nascosto is false;
    when 'arbitro' then select to_jsonb(p) into v_detail from public.profilo_arbitro p where uuid_profilo = p_id and nascosto is false;
    when 'torneo-evento' then select to_jsonb(p) into v_detail from public.profilo_torneo_evento p where uuid_profilo = p_id and nascosto is false;
    when 'campi-impianti-sportivi' then select to_jsonb(p) into v_detail from public.profilo_campi_impianti p where uuid_profilo = p_id and nascosto is false;
    when 'servizi-consulenze' then select to_jsonb(p) into v_detail from public.profilo_servizi_consulenze p where uuid_profilo = p_id and nascosto is false;
    when 'creators' then select to_jsonb(p) into v_detail from public.profilo_creator p where uuid_profilo = p_id and nascosto is false;
    else return null;
  end case;
  if v_detail is null then return null; end if;
  v_label := coalesce(nullif(v_detail->>'nome_societa',''), nullif(v_detail->>'nome_creator',''),
    nullif(v_detail->>'nome_organizzazione',''), nullif(btrim(concat_ws(' ',v_detail->>'nome',v_detail->>'cognome')),''), 'Profilo');
  v_label := private.public_profile_name_v1(v_type, coalesce((v_detail ->> 'nominativo_anonimo')::boolean, false), v_label);
  return jsonb_build_object('id',p_id,'type',v_type,'kind','profilo','label',v_label);
end;
$$;


ALTER FUNCTION private.notification_profile_ref(p_id uuid, p_type text) OWNER TO postgres;

-- FUNCTION: private.notification_profile_type_label(text)
CREATE FUNCTION private.notification_profile_type_label(p_type text) RETURNS text
    LANGUAGE sql IMMUTABLE
    SET search_path TO ''
    AS $$
  select case p_type
    when 'giocatore' then 'Giocatore' when 'squadra' then 'Squadra'
    when 'staff-sportivo' then 'Staff sportivo' when 'arbitro' then 'Arbitro'
    when 'torneo-evento' then 'Torneo o evento' when 'campi-impianti-sportivi' then 'Campo e impianto'
    when 'servizi-consulenze' then 'Servizi e professionisti' when 'creators' then 'Creator'
    else 'Profilo non disponibile' end;
$$;


ALTER FUNCTION private.notification_profile_type_label(p_type text) OWNER TO postgres;

-- FUNCTION: private.notification_target_ref(uuid, uuid, text)
CREATE FUNCTION private.notification_target_ref(p_announcement uuid, p_profile uuid, p_type text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare v_announcement record; v_type text; v_author jsonb; v_label text;
begin if p_announcement is not null and exists(select 1 from public.annuncio where uuid=p_announcement and eliminato_il is not null) then return null; end if;
  if p_announcement is null then return private.notification_profile_ref(p_profile,p_type); end if;
  select titolo_annuncio, tipologia_annuncio, autore_annuncio into v_announcement from public.annuncio where uuid = p_announcement;
  if not found then return null; end if;
  v_type := case v_announcement.tipologia_annuncio
    when 'annuncio_giocatore' then 'giocatore'
    when 'annuncio_staff_sportivo' then 'staff-sportivo'
    when 'annuncio_arbitro' then 'arbitro'
    when 'annuncio_torneo_evento' then 'torneo-evento'
    when 'annuncio_campo_impianto' then 'campi-impianti-sportivi'
    when 'annuncio_servizi_consulenze' then 'servizi-consulenze'
    when 'annuncio_creators' then 'creators'
    when 'annuncio_squadra_cerca_giocatore' then 'squadra'
    when 'annuncio_squadra_cerca_staff' then 'squadra'
    when 'annuncio_squadra_cerca_partita' then 'squadra'
    when 'annuncio_squadra_cerca_sponsor' then 'squadra'
    else null end;
  v_author := private.notification_profile_ref(v_announcement.autore_annuncio, v_type);
  v_label := coalesce(nullif(nullif(btrim(v_announcement.titolo_annuncio), ''), 'Annuncio'),
    nullif(nullif(btrim(v_author->>'label'), ''), 'Profilo'),
    private.notification_profile_type_label(v_type));
  return jsonb_build_object('id',p_announcement,'kind','annuncio','label',v_label);
end;
$$;


ALTER FUNCTION private.notification_target_ref(p_announcement uuid, p_profile uuid, p_type text) OWNER TO postgres;

-- FUNCTION: private.notify_announcement_v1()
CREATE FUNCTION private.notify_announcement_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
begin
  if exists(select 1 from private.regional_publication_context where transaction_id=txid_current()) then return new; end if;
  perform private.regional_emit_notification(new.uuid,tg_op='INSERT',case when tg_op='UPDATE' then old.stato_annuncio end);
  return new;
end $$;


ALTER FUNCTION private.notify_announcement_v1() OWNER TO postgres;

-- FUNCTION: private.notify_follow_v1()
CREATE FUNCTION private.notify_follow_v1() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare v_recipient uuid;
begin
  select p.uuid_utente into v_recipient from public.profilo p join public.utente u on u.utente_uuid=p.uuid_utente
    where p.uuid=new.uuid_profilo_seguito and u.registrato_il is not null;
  if v_recipient is not null then
    insert into private.notifiche(destinatario,tipo,evento,dati)
    values(v_recipient,'follower','follower:'||gen_random_uuid(),
      jsonb_build_object('actor',private.notification_profile_ref(new.uuid_profilo_follower,new.sottoprofilo_follower),
        'target',private.notification_profile_ref(new.uuid_profilo_seguito,new.sottoprofilo_seguito))) on conflict do nothing;
  end if;
  return new;
end;
$$;


ALTER FUNCTION private.notify_follow_v1() OWNER TO postgres;

-- FUNCTION: private.notify_interest_v1()
CREATE FUNCTION private.notify_interest_v1() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
begin
  insert into private.notifiche (destinatario,tipo,evento,dati,interesse_id,creato_il)
  values (new.uuid_utente_destinatario,'interesse','interesse:'||new.id,
    jsonb_build_object('actor',private.notification_profile_ref(new.uuid_profilo_mittente,new.sottoprofilo_mittente),
      'target',private.notification_target_ref(new.uuid_annuncio,new.uuid_profilo_destinatario,new.sottoprofilo_destinatario)),
    new.id,new.creato_il) on conflict do nothing;
  return new;
end;
$$;


ALTER FUNCTION private.notify_interest_v1() OWNER TO postgres;

-- FUNCTION: private.notify_report_v1()
CREATE FUNCTION private.notify_report_v1() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
begin
  if new.uuid_utente_segnalatore is not null then
    insert into private.notifiche (destinatario,tipo,evento,dati)
    values (new.uuid_utente_segnalatore,'segnalazione','segnalazione:'||new.id,
      jsonb_build_object('target',private.notification_target_ref(new.uuid_annuncio,new.uuid_profilo))) on conflict do nothing;
  end if;
  return new;
end;
$$;


ALTER FUNCTION private.notify_report_v1() OWNER TO postgres;

-- FUNCTION: private.notify_special_profile_v1()
CREATE FUNCTION private.notify_special_profile_v1() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare v_owner uuid;
begin
  select uuid_utente into v_owner from public.profilo where uuid = new.profile_id;
  if v_owner is not null then
    insert into private.notifiche (destinatario,tipo,evento,dati)
    values (v_owner,'profilo_speciale','abilitazione:'||new.profile_id||':'||new.profile_type||':'||new.enabled_at,
      jsonb_build_object('state',new.profile_type)) on conflict do nothing;
  end if;
  return new;
end;
$$;


ALTER FUNCTION private.notify_special_profile_v1() OWNER TO postgres;

-- FUNCTION: private.professional_regions_are_valid_v1(text[])
CREATE FUNCTION private.professional_regions_are_valid_v1(p_regions text[]) RETURNS boolean
    LANGUAGE sql IMMUTABLE
    SET search_path TO ''
    AS $$
  select case when coalesce(pg_catalog.array_ndims(p_regions), 1) <> 1 then false
  else coalesce(
    p_regions is not null
    and pg_catalog.cardinality(p_regions) <= 20
    and pg_catalog.array_position(p_regions, null) is null
    and p_regions <@ array[
      'Abruzzo', 'Basilicata', 'Calabria', 'Campania', 'Emilia-Romagna',
      'Friuli-Venezia Giulia', 'Lazio', 'Liguria', 'Lombardia', 'Marche',
      'Molise', 'Piemonte', 'Puglia', 'Sardegna', 'Sicilia', 'Toscana',
      'Trentino-Alto Adige', 'Umbria', 'Valle d''Aosta', 'Veneto'
    ]::text[]
    and pg_catalog.cardinality(p_regions) = (
      select count(distinct region) from pg_catalog.unnest(p_regions) as selected(region)
    ), false
  ) end;
$$;


ALTER FUNCTION private.professional_regions_are_valid_v1(p_regions text[]) OWNER TO postgres;

-- FUNCTION: private.profile_content_snapshot(uuid, text)
CREATE FUNCTION private.profile_content_snapshot(p_id uuid, p_type text) RETURNS jsonb
    LANGUAGE plpgsql STABLE
    SET search_path TO ''
    AS $$
declare v_content jsonb; v_image text;
begin
  case p_type
    when 'giocatore' then select to_jsonb(p) into v_content from public.profilo_giocatore p where uuid_profilo=p_id;
    when 'squadra' then select to_jsonb(p) into v_content from public.profilo_squadra p where uuid_profilo=p_id;
    when 'staff-sportivo' then select to_jsonb(p) into v_content from public.profilo_staff_sportivo p where uuid_profilo=p_id;
    when 'arbitro' then select to_jsonb(p) into v_content from public.profilo_arbitro p where uuid_profilo=p_id;
    when 'torneo-evento' then select to_jsonb(p) into v_content from public.profilo_torneo_evento p where uuid_profilo=p_id;
    when 'campi-impianti-sportivi' then select to_jsonb(p) into v_content from public.profilo_campi_impianti p where uuid_profilo=p_id;
    when 'servizi-consulenze' then select to_jsonb(p) into v_content from public.profilo_servizi_consulenze p where uuid_profilo=p_id;
    when 'creators' then select to_jsonb(p) into v_content from public.profilo_creator p where uuid_profilo=p_id;
    else return null;
  end case;
  if v_content is null then return null; end if;
  select link_media into v_image from public.media_profilo
    where uuid_profilo=p_id and sottoprofilo=p_type and formato_media='foto_profilo' order by id desc limit 1;
  if not found then select link_foto_profilo into v_image from public.profilo where uuid=p_id; end if;
  return jsonb_build_object('content',v_content-array['id','uuid_profilo','nascosto','richiede_caricamento_highlights'],'image',nullif(v_image,''),
    'locations',(select coalesce(jsonb_agg(jsonb_build_array(regione,citta) order by regione,citta),'[]'::jsonb) from public.localita_profilo where uuid_profilo=p_id and sottoprofilo=p_type),
    'social',(select coalesce(jsonb_agg(jsonb_build_array(piattaforma,sublink) order by piattaforma,sublink),'[]'::jsonb) from public.link_social_profilo where uuid_profilo=p_id and sottoprofilo=p_type),
    'highlights',(select coalesce(jsonb_agg(link_media order by link_media),'[]'::jsonb) from public.media_profilo where uuid_profilo=p_id and formato_media='video_highlights' and p_type='giocatore'));
end;
$$;


ALTER FUNCTION private.profile_content_snapshot(p_id uuid, p_type text) OWNER TO postgres;

-- FUNCTION: private.profile_is_admin_hidden_v1(uuid, text)
CREATE FUNCTION private.profile_is_admin_hidden_v1(p_id uuid, p_type text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
  select coalesce((select admin_hidden from public.profile_type_state where profile_id=p_id and profile_type=p_type),false);
$$;


ALTER FUNCTION private.profile_is_admin_hidden_v1(p_id uuid, p_type text) OWNER TO postgres;

-- FUNCTION: private.profile_owned_by_current_user_v1(uuid, uuid)
CREATE FUNCTION private.profile_owned_by_current_user_v1(p_id uuid, p_creator uuid DEFAULT NULL::uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
  select exists(select 1 from public.utente u where u.auth_user_uuid=(select auth.uid()) and
    (u.utente_uuid=p_creator or exists(select 1 from public.profilo p where p.uuid=p_id and p.uuid_utente=u.utente_uuid)));
$$;


ALTER FUNCTION private.profile_owned_by_current_user_v1(p_id uuid, p_creator uuid) OWNER TO postgres;

-- FUNCTION: private.profile_type_for_announcement_v1(text)
CREATE FUNCTION private.profile_type_for_announcement_v1(p_type text) RETURNS text
    LANGUAGE sql IMMUTABLE
    SET search_path TO ''
    AS $$
  select case p_type when 'annuncio_giocatore' then 'giocatore'
    when 'annuncio_squadra_cerca_giocatore' then 'squadra' when 'annuncio_squadra_cerca_staff' then 'squadra'
    when 'annuncio_squadra_cerca_partita' then 'squadra' when 'annuncio_squadra_cerca_sponsor' then 'squadra'
    when 'annuncio_staff_sportivo' then 'staff-sportivo' when 'annuncio_arbitro' then 'arbitro'
    when 'annuncio_torneo_evento' then 'torneo-evento' when 'annuncio_campo_impianto' then 'campi-impianti-sportivi'
    when 'annuncio_servizi_consulenze' then 'servizi-consulenze' when 'annuncio_creators' then 'creators' when 'annuncio_creator' then 'creators' end;
$$;


ALTER FUNCTION private.profile_type_for_announcement_v1(p_type text) OWNER TO postgres;

-- FUNCTION: private.project_admin_announcement_before_profile_hold_v1(jsonb)
CREATE FUNCTION private.project_admin_announcement_before_profile_hold_v1(v_snapshot jsonb) RETURNS jsonb
    LANGUAGE plpgsql STABLE
    SET search_path TO ''
    SET "TimeZone" TO 'UTC'
    AS $$
declare result jsonb; b jsonb; v_type text; v_spec jsonb; v_fields jsonb:='{}'; v_issues jsonb:='[]';
  v_key text; v_kind text; v_projected jsonb; v_name_field text; v_collection text; v_rows jsonb; v_limit integer;
  v_collections jsonb:='{}'; v_row jsonb; v_item jsonb; v_count integer;
begin
  b:=v_snapshot->'base'; v_type:=b->>'tipologia_annuncio'; v_spec:=private.admin_announcement_detail_spec_v1(v_type);
  if v_spec is null then v_issues:=v_issues||'"UNSUPPORTED_TYPE"'::jsonb;
  elsif v_snapshot->'detail'='null'::jsonb then v_issues:=v_issues||'"DETAIL_MISSING"'::jsonb;
  end if;
  for v_key,v_kind in select key,value from pg_catalog.jsonb_each_text(coalesce(v_spec,'{}')) loop
    v_name_field:=case when v_type='annuncio_staff_sportivo' and v_key='lista_esperienze' then 'titolo' else 'ente' end;
    v_projected:=private.admin_announcement_field_v1(v_snapshot->'detail'->v_key,v_kind,v_name_field);
    v_fields:=v_fields||pg_catalog.jsonb_build_object(v_key,v_projected->'value');
    if (v_projected->>'invalid')::boolean then v_issues:=v_issues||pg_catalog.jsonb_build_array('INVALID_FIELD:'||v_key); end if;
  end loop;
  foreach v_collection in array array['locations','contacts','links','media'] loop
    v_rows:='[]'; v_count:=0; v_limit:=case when v_collection='locations' then 100 else 30 end;
    for v_row in select value from pg_catalog.jsonb_array_elements(v_snapshot->v_collection) loop
      v_count:=v_count+1;
      if v_count>v_limit then v_issues:=v_issues||pg_catalog.jsonb_build_array('COLLECTION_TRUNCATED:'||v_collection); exit; end if;
      v_item:=pg_catalog.jsonb_build_object('id',v_row->>'id');
      if v_collection='locations' then v_item:=v_item||pg_catalog.jsonb_build_object('region',v_row->'regione','city',v_row->'citta');
      elsif v_collection='contacts' then v_item:=v_item||pg_catalog.jsonb_build_object('kind',v_row->'tipo','value',v_row->'valore','referent',v_row->'referente');
      elsif v_collection='links' then v_item:=v_item||pg_catalog.jsonb_build_object('platform',v_row->'piattaforma','value',v_row->'sublink');
      else v_item:=v_item||pg_catalog.jsonb_build_object('mimeType',v_row->'formato_media','value',v_row->'link_media'); end if;
      v_rows:=v_rows||pg_catalog.jsonb_build_array(v_item);
    end loop;
    v_collections:=v_collections||pg_catalog.jsonb_build_object(v_collection,v_rows);
  end loop;
  result:=v_collections||pg_catalog.jsonb_build_object(
    'summary',pg_catalog.jsonb_build_object('id',b->'uuid','title',b->'titolo_annuncio',
      'displayTitle',private.admin_announcement_display_title_v1(v_type,b->>'titolo_annuncio',v_snapshot->'detail'),
      'type',v_type,'status',b->'stato_annuncio',
      'trashed',b->>'eliminato_il' is not null,'hidden',b->'nascosto','private',b->'privato','creatorId',b->'creato_da',
      'createdAt',pg_catalog.to_char((b->>'creato_il')::timestamptz,'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'),
      'updatedAt',pg_catalog.to_char((b->>'ultima_modifica_il')::timestamptz,'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'),
      'rowFingerprint',pg_catalog.md5(b::text),'author',private.admin_announcement_author_v1((b->>'autore_annuncio')::uuid,v_type)),
    'trash',jsonb_build_object('deletedAt',pg_catalog.to_char((b->>'eliminato_il')::timestamptz,'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'),'deletedBy',b->'eliminato_da'),'metadata',pg_catalog.jsonb_build_object('moderationInfo',b->'info_stato_annuncio','level',b->'livello_annuncio','priorityActive',b->'priorita_attiva',
      'priorityStartsAt',pg_catalog.to_char((b->>'priorita_inizio_il')::timestamptz,'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'),
      'priorityEndsAt',pg_catalog.to_char((b->>'priorita_fine_il')::timestamptz,'YYYY-MM-DD"T"HH24:MI:SS.US"Z"'),'updatedById',b->'ultima_modifica_da'),
    'content',pg_catalog.jsonb_build_object('type',case when v_spec is null then 'unsupported' else v_type end,'fields',v_fields),
    'contentFingerprint','content-v1:'||pg_catalog.encode(pg_catalog.sha256(pg_catalog.convert_to(v_snapshot::text,'UTF8')),'hex'),
    'complete',pg_catalog.jsonb_array_length(v_issues)=0,'issues',v_issues);
  v_issues:=private.admin_review_issues_v1(result);
  result:=result||jsonb_build_object('issues',v_issues,'complete',jsonb_array_length(v_issues)=0);
  return result||jsonb_build_object('moderation',jsonb_build_object('adminHidden',b->'oscurato_da_admin','capabilities',private.admin_moderation_capabilities_v1(v_snapshot,result)));
end;
$$;


ALTER FUNCTION private.project_admin_announcement_before_profile_hold_v1(v_snapshot jsonb) OWNER TO postgres;

-- FUNCTION: private.project_admin_announcement_v1(jsonb)
CREATE FUNCTION private.project_admin_announcement_v1(v_snapshot jsonb) RETURNS jsonb
    LANGUAGE plpgsql STABLE
    SET search_path TO ''
    AS $$
declare r jsonb:=private.project_admin_announcement_before_profile_hold_v1(v_snapshot); held boolean:=coalesce((v_snapshot#>>'{base,profile_admin_hidden}')::boolean,false); begin
  r:=jsonb_set(r,'{moderation,profileHidden}',to_jsonb(held));
  if held then
    r:=jsonb_set(r,'{summary,hidden}','true');
    r:=jsonb_set(r,'{moderation,capabilities,approve}',jsonb_build_object('allowed',false,'reason','PROFILE_HIDDEN'));
    r:=jsonb_set(r,'{moderation,capabilities,show}',jsonb_build_object('allowed',false,'reason','PROFILE_HIDDEN'));
  end if;
  return r;
end $$;


ALTER FUNCTION private.project_admin_announcement_v1(v_snapshot jsonb) OWNER TO postgres;

-- FUNCTION: private.propagate_profile_hold_v1()
CREATE FUNCTION private.propagate_profile_hold_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$ begin
  if new.admin_hidden is distinct from old.admin_hidden then
    update public.annuncio set profile_admin_hidden=new.admin_hidden
      where autore_annuncio=new.profile_id and private.profile_type_for_announcement_v1(tipologia_annuncio)=new.profile_type
        and profile_admin_hidden is distinct from new.admin_hidden;
  end if;
  return new;
end $$;


ALTER FUNCTION private.propagate_profile_hold_v1() OWNER TO postgres;

-- FUNCTION: private.protect_admin_account_v1()
CREATE FUNCTION private.protect_admin_account_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_outer_role text := pg_catalog.current_setting('role', true);
  v_operator boolean;
  v_protected_change boolean;
begin
  -- current_user inside SECURITY DEFINER is NOT the caller. Inspect the outer
  -- SQL role and reject requests with JWT context, including service_role RPCs.
  v_operator := (case when v_outer_role is null or v_outer_role = 'none'
    then session_user::text else v_outer_role end) in ('postgres', 'supabase_admin')
    and nullif(pg_catalog.current_setting('request.jwt.claims', true), '') is null;
  if tg_op = 'INSERT' then
    v_protected_change := new.tipologia_utente collate "C" is distinct from 'Utente';
  else
    v_protected_change := new.tipologia_utente collate "C" is distinct from old.tipologia_utente collate "C"
      or (old.tipologia_utente collate "C" = 'Admin' and
        (new.auth_user_uuid is distinct from old.auth_user_uuid or new.utente_uuid is distinct from old.utente_uuid));
  end if;
  if v_protected_change and not v_operator then
    raise exception using errcode = '42501', message = 'ACCOUNT_ROLE_WRITE_FORBIDDEN';
  end if;
  if new.tipologia_utente collate "C" = 'Admin' and (
    exists (select 1 from public.profilo p where p.uuid_utente = new.utente_uuid)
    or exists (select 1 from public.annuncio a where a.creato_da = new.utente_uuid)
  ) then
    raise exception using errcode = '42501', message = 'ADMIN_ACCOUNT_NOT_DEDICATED';
  end if;
  return new;
end;
$$;


ALTER FUNCTION private.protect_admin_account_v1() OWNER TO postgres;

-- FUNCTION: private.provision_auth_user(uuid, text, jsonb)
CREATE FUNCTION private.provision_auth_user(p_user_id uuid, p_email text, p_payload jsonb DEFAULT NULL::jsonb) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_invited_id uuid;
  v_registered_at timestamptz;
  v_inviter_id uuid;
  v_confirmed_at timestamptz;
  v_code text;
begin
  perform private.assert_not_admin_account_v1(p_user_id);
  perform private.provision_auth_user_with_consents_v1(p_user_id, p_email, p_payload);
  perform private.finalize_registration_current_teams_v1(p_user_id,p_payload);

  if p_payload is not null then
    update public.profilo_staff_sportivo as staff
    set tipologie_sport = array(select pg_catalog.jsonb_array_elements_text(coalesce(profile.value -> 'draft' -> 'tipologie_sport', '[]'::jsonb)))
    from public.profilo as base, public.utente as owner, pg_catalog.jsonb_array_elements(p_payload -> 'profiles') as profile(value)
    where owner.auth_user_uuid = p_user_id and base.uuid_utente = owner.utente_uuid
      and staff.uuid_profilo = base.uuid and profile.value ->> 'type' = 'staff-sportivo';
    update public.profilo_arbitro as referee
    set tipologie_sport = array(select pg_catalog.jsonb_array_elements_text(coalesce(profile.value -> 'draft' -> 'tipologie_sport', '[]'::jsonb)))
    from public.profilo as base, public.utente as owner, pg_catalog.jsonb_array_elements(p_payload -> 'profiles') as profile(value)
    where owner.auth_user_uuid = p_user_id and base.uuid_utente = owner.utente_uuid
      and referee.uuid_profilo = base.uuid and profile.value ->> 'type' = 'arbitro';
  end if;
  if p_payload is null then
    return;
  end if;

  select utente_uuid, registrato_il into v_invited_id, v_registered_at
  from public.utente where auth_user_uuid = p_user_id;
  perform private.ensure_invitation_code(v_invited_id);

  v_code := nullif(pg_catalog.upper(pg_catalog.btrim(p_payload ->> 'inviteCode')), '');
  if v_code is null then
    return;
  end if;

  select utente_uuid into v_inviter_id
  from public.utente
  where codice_invito = v_code and registrato_il is not null;

  if v_inviter_id is null or v_inviter_id = v_invited_id then
    raise exception using errcode = '22023', message = 'INVALID_INVITATION_CODE';
  end if;

  select email_confirmed_at into v_confirmed_at
  from auth.users where id = p_user_id;

  insert into public.invito (
    uuid_invitante, uuid_invitato, codice_invito, registrato_il, confermato_il
  ) values (
    v_inviter_id, v_invited_id, v_code, v_registered_at, v_confirmed_at
  );
end;
$$;


ALTER FUNCTION private.provision_auth_user(p_user_id uuid, p_email text, p_payload jsonb) OWNER TO postgres;

-- FUNCTION: private.provision_auth_user_core_v1(uuid, text, jsonb)
CREATE FUNCTION private.provision_auth_user_core_v1(p_user_id uuid, p_email text, p_payload jsonb DEFAULT NULL::jsonb) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_internal_user_id uuid;
  v_profile_id uuid;
  v_profile jsonb;
begin
  perform private.provision_auth_user_core_v2(p_user_id, p_email, p_payload);

  if p_payload is null or pg_catalog.jsonb_typeof(p_payload) <> 'object' then
    return;
  end if;

  select utente_uuid
  into v_internal_user_id
  from public.utente
  where auth_user_uuid = p_user_id
    and registrato_il is not null;

  select uuid
  into v_profile_id
  from public.profilo
  where uuid_utente = v_internal_user_id;

  if v_profile_id is null then
    raise exception using errcode = 'P0001', message = 'PROFILE_NOT_FOUND';
  end if;

  for v_profile in
    select profile.value
    from pg_catalog.jsonb_array_elements(p_payload -> 'profiles') as profile(value)
  loop
    perform private.sync_profile_social_links_v1(
      v_profile_id,
      v_profile ->> 'type',
      v_profile -> 'socialLinks'
    );
  end loop;
end;
$$;


ALTER FUNCTION private.provision_auth_user_core_v1(p_user_id uuid, p_email text, p_payload jsonb) OWNER TO postgres;

-- FUNCTION: private.provision_auth_user_core_v2(uuid, text, jsonb)
CREATE FUNCTION private.provision_auth_user_core_v2(p_user_id uuid, p_email text, p_payload jsonb DEFAULT NULL::jsonb) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_internal_user_id uuid;
  v_existing_auth_user_id uuid;
  v_registered_at timestamptz;
  v_normalized_email text;
  v_primary_type text;
  v_profile jsonb;
begin
  v_normalized_email := pg_catalog.lower(pg_catalog.btrim(p_email));

  if p_user_id is null
    or v_normalized_email is null
    or pg_catalog.char_length(v_normalized_email) not between 3 and 254 then
    raise exception using errcode = '22023', message = 'AUTH_USER_AND_EMAIL_REQUIRED';
  end if;

  if not exists (
    select 1
    from auth.users as auth_user
    where auth_user.id = p_user_id
      and pg_catalog.lower(pg_catalog.btrim(auth_user.email)) = v_normalized_email
  ) then
    raise exception using errcode = '42501', message = 'AUTH_IDENTITY_MISMATCH';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('utente-email:' || v_normalized_email, 0)
  );

  select app_user.utente_uuid, app_user.auth_user_uuid, app_user.registrato_il
  into v_internal_user_id, v_existing_auth_user_id, v_registered_at
  from public.utente as app_user
  where app_user.auth_user_uuid = p_user_id
  for update;

  if v_internal_user_id is not null
    and exists (
      select 1
      from public.utente as duplicate_email_user
      where pg_catalog.lower(pg_catalog.btrim(duplicate_email_user.indirizzo_email)) = v_normalized_email
        and duplicate_email_user.utente_uuid <> v_internal_user_id
    ) then
    raise exception using errcode = '28000', message = 'EMAIL_ACCOUNT_MISMATCH';
  end if;

  if v_internal_user_id is null then
    select app_user.utente_uuid, app_user.auth_user_uuid, app_user.registrato_il
    into v_internal_user_id, v_existing_auth_user_id, v_registered_at
    from public.utente as app_user
    where pg_catalog.lower(pg_catalog.btrim(app_user.indirizzo_email)) = v_normalized_email
    for update;

    if v_internal_user_id is not null
      and v_existing_auth_user_id is distinct from p_user_id then
      raise exception using errcode = '28000', message = 'EMAIL_ACCOUNT_MISMATCH';
    end if;
  end if;

  if v_internal_user_id is null then
    insert into public.utente (
      auth_user_uuid,
      indirizzo_email,
      tipologia_utente,
      registrato_il,
      creato_il,
      ultima_modifica_il
    ) values (
      p_user_id,
      v_normalized_email,
      'Utente',
      null,
      now(),
      now()
    ) returning utente_uuid into v_internal_user_id;
  else
    update public.utente
    set indirizzo_email = v_normalized_email, ultima_modifica_il = now()
    where utente_uuid = v_internal_user_id;
  end if;

  if p_payload is null then
    return;
  end if;

  if v_registered_at is not null then
    raise exception using errcode = 'P0001', message = 'ACCOUNT_ALREADY_REGISTERED';
  end if;

  if pg_catalog.jsonb_typeof(p_payload) <> 'object'
    or p_payload ->> 'version' <> '1'
    or pg_catalog.jsonb_typeof(p_payload -> 'profiles') <> 'array'
    or nullif(p_payload ->> 'primaryProfileType', '') is null then
    raise exception using errcode = '22023', message = 'INVALID_REGISTRATION_PAYLOAD';
  end if;

  v_primary_type := p_payload ->> 'primaryProfileType';

  insert into public.profilo (
    uuid_utente,
    creato_il,
    creato_da,
    ultima_modifica_il,
    ultima_modifica_da,
    nascosto,
    tipologia_principale
  ) values (
    v_internal_user_id,
    now(),
    v_internal_user_id,
    now(),
    v_internal_user_id,
    false,
    v_primary_type
  )
  on conflict (uuid_utente) do update
  set
    ultima_modifica_il = now(),
    ultima_modifica_da = excluded.ultima_modifica_da,
    nascosto = false,
    tipologia_principale = excluded.tipologia_principale;

  for v_profile in
    select profile.value
    from pg_catalog.jsonb_array_elements(p_payload -> 'profiles') as profile(value)
  loop
    perform private.save_owned_subprofile_internal_v1(
      v_internal_user_id,
      v_profile ->> 'type',
      v_profile -> 'draft',
      v_profile -> 'locations'
    );
    perform private.save_player_categories_v2(
      v_internal_user_id,
      v_profile ->> 'type',
      v_profile -> 'draft'
    );
  end loop;

  update public.utente
  set registrato_il = coalesce(registrato_il, now()), ultima_modifica_il = now()
  where utente_uuid = v_internal_user_id;
end;
$$;


ALTER FUNCTION private.provision_auth_user_core_v2(p_user_id uuid, p_email text, p_payload jsonb) OWNER TO postgres;

-- FUNCTION: private.provision_auth_user_with_consents_v1(uuid, text, jsonb)
CREATE FUNCTION private.provision_auth_user_with_consents_v1(p_user_id uuid, p_email text, p_payload jsonb DEFAULT NULL::jsonb) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_consents jsonb;
begin
  if p_payload is not null then
    v_consents := p_payload -> 'consents';

    if jsonb_typeof(v_consents) is distinct from 'object'
      or v_consents -> 'legalAccepted' is distinct from 'true'::jsonb
      or jsonb_typeof(v_consents -> 'newsletterSubscribed') is distinct from 'boolean'
      or v_consents ->> 'termsVersion' is distinct from '2026-09-23'
      or v_consents ->> 'privacyVersion' is distinct from '2026-09-23'
      or v_consents ->> 'cookiePolicyVersion' is distinct from '2026-09-23' then
      raise exception using
        errcode = '22023',
        message = 'INVALID_REGISTRATION_CONSENTS';
    end if;
  end if;

  perform private.provision_auth_user_core_v1(p_user_id, p_email, p_payload);

  if p_payload is not null then
    update public.utente
    set
      consenso_newsletter = (v_consents ->> 'newsletterSubscribed')::boolean,
      consenso_newsletter_aggiornato_il = now(),
      informative_accettate_il = now(),
      versione_termini = v_consents ->> 'termsVersion',
      versione_privacy = v_consents ->> 'privacyVersion',
      versione_cookie_policy = v_consents ->> 'cookiePolicyVersion',
      ultima_modifica_il = now()
    where auth_user_uuid = p_user_id
      and registrato_il is not null;

    if not found then
      raise exception using
        errcode = 'P0001',
        message = 'REGISTERED_USER_NOT_FOUND';
    end if;
  end if;
end;
$$;


ALTER FUNCTION private.provision_auth_user_with_consents_v1(p_user_id uuid, p_email text, p_payload jsonb) OWNER TO postgres;

-- FUNCTION: private.prune_revoked_professional_regions_v1()
CREATE FUNCTION private.prune_revoked_professional_regions_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
begin
  if new.profile_type = 'servizi-consulenze' then
    delete from public.localita_profilo
    where uuid_profilo = new.profile_id and sottoprofilo = 'servizi-consulenze'
      and not (regione = any(new.allowed_regions));
    update public.annuncio set nascosto=true,oscurato_da_admin=true
       where eliminato_il is null and gruppo_pubblicazione is not null
         and autore_annuncio=new.profile_id and tipologia_annuncio='annuncio_servizi_consulenze'
         and regione_pubblicazione is not null and not(regione_pubblicazione=any(new.allowed_regions));
       delete from public.localita_annuncio as location
    using public.annuncio as announcement
    where announcement.gruppo_pubblicazione is null and announcement.eliminato_il is null and location.uuid_annuncio = announcement.uuid
      and announcement.autore_annuncio = new.profile_id
      and announcement.tipologia_annuncio = 'annuncio_servizi_consulenze'
      and not (location.regione = any(new.allowed_regions));
  end if;
  return new;
end;
$$;


ALTER FUNCTION private.prune_revoked_professional_regions_v1() OWNER TO postgres;

-- FUNCTION: private.public_profile_name_v1(text, boolean, text)
CREATE FUNCTION private.public_profile_name_v1(p_type text, p_anonymous boolean, p_name text) RETURNS text
    LANGUAGE sql IMMUTABLE
    SET search_path TO ''
    AS $$
  select case when p_anonymous then case p_type
    when 'giocatore' then 'Giocatore'
    when 'squadra' then 'Squadra'
    when 'staff-sportivo' then 'Staff sportivo'
    when 'arbitro' then 'Arbitro'
    else p_name end
  else p_name end;
$$;


ALTER FUNCTION private.public_profile_name_v1(p_type text, p_anonymous boolean, p_name text) OWNER TO postgres;

-- FUNCTION: private.publish_announcement_core_v2(uuid, jsonb, text, text, text)
CREATE FUNCTION private.publish_announcement_core_v2(p_submission_id uuid, p_payload jsonb, p_terms_version text, p_privacy_version text, p_visibility text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_result jsonb;
  v_announcement_id uuid;
  v_existing_visibility text;
  v_existing_paid_at timestamptz;
  v_is_retry boolean;
  v_legacy_payload jsonb;
begin
  if p_visibility is null
    or p_visibility not in ('gratuito', 'prioritario')
    or p_payload is null
    or pg_catalog.jsonb_typeof(p_payload) <> 'object'
    or not private.publish_object_has_only_keys(
      p_payload,
      array[
        'profile_type', 'announcement_type', 'profile_draft',
        'profile_locations', 'profile_update', 'announcement_title', 'detail',
        'announcement_locations', 'contacts', 'extras'
      ],
      array[
        'profile_type', 'announcement_type', 'profile_draft',
        'profile_locations', 'profile_update', 'announcement_title', 'detail',
        'announcement_locations', 'contacts', 'extras'
      ]
    )
    or pg_catalog.jsonb_typeof(p_payload -> 'extras') <> 'object' or pg_catalog.jsonb_typeof(p_payload -> 'announcement_title') is distinct from 'string' or pg_catalog.char_length(pg_catalog.btrim(p_payload ->> 'announcement_title')) > 50 then
    raise exception using errcode = '22023', message = 'INVALID_PUBLISH_PAYLOAD';
  end if;

  v_legacy_payload := (p_payload - 'extras' - 'announcement_title')
    || pg_catalog.jsonb_build_object('premium', p_payload -> 'extras');

  v_result := public.publish_announcement_v1(
    p_submission_id,
    v_legacy_payload,
    p_terms_version,
    p_privacy_version
  );

  if v_result ->> 'status' <> 'success' then
    return v_result;
  end if;

  v_announcement_id := (v_result ->> 'announcementId')::uuid;
  v_is_retry := coalesce((v_result ->> 'idempotent')::boolean, false);

  if not v_is_retry then
    update public.annuncio
    set titolo_annuncio = nullif(pg_catalog.btrim(p_payload ->> 'announcement_title'), '')
    where uuid = v_announcement_id;
  end if;

  select requested_visibility, paid_at
  into v_existing_visibility, v_existing_paid_at
  from private.announcement_submission
  where submission_id = p_submission_id
    and announcement_id = v_announcement_id
  for update;

  if not found then
    raise exception using errcode = '55000', message = 'PUBLISH_RECEIPT_NOT_FOUND';
  end if;

  if v_is_retry and v_existing_visibility is distinct from p_visibility then
    raise exception using errcode = '22023', message = 'SUBMISSION_VISIBILITY_CONFLICT';
  end if;

  if not v_is_retry then
    update private.announcement_submission
    set
      requested_visibility = p_visibility,
      requested_announcement_id = v_announcement_id,
      anonymous_at_publish = case
        when p_visibility = 'prioritario' then false
        else anonymous_at_publish
      end
    where submission_id = p_submission_id;

    if p_visibility = 'prioritario' then
      update public.annuncio
      set
        livello_annuncio = 'prioritario',
        stato_annuncio = 'in_attesa_pagamento',
        info_stato_annuncio = 'Bozza salvata. Completa il pagamento per inviarla in revisione.',
        nascosto = true,
        privato = true,
        priorita_attiva = false,
        priorita_inizio_il = null,
        priorita_fine_il = null,
        ultima_modifica_il = pg_catalog.statement_timestamp()
      where uuid = v_announcement_id;
    end if;
  end if;

  return v_result || pg_catalog.jsonb_build_object(
    'paymentRequired', p_visibility = 'prioritario' and v_existing_paid_at is null
  );
end;
$$;


ALTER FUNCTION private.publish_announcement_core_v2(p_submission_id uuid, p_payload jsonb, p_terms_version text, p_privacy_version text, p_visibility text) OWNER TO postgres;

-- FUNCTION: private.publish_locations_are_valid(jsonb)
CREATE FUNCTION private.publish_locations_are_valid(p_value jsonb) RETURNS boolean
    LANGUAGE sql IMMUTABLE PARALLEL SAFE
    SET search_path TO ''
    AS $$
  select case
    when p_value is null or pg_catalog.jsonb_typeof(p_value) <> 'array' then false
    when pg_catalog.jsonb_array_length(p_value) not between 1 and 100 then false
    else
      not exists (
        select 1
        from pg_catalog.jsonb_array_elements(p_value) as location(value)
        where not private.publish_object_has_only_keys(
          location.value,
          array['regione', 'citta'],
          array['regione']
        )
          or pg_catalog.jsonb_typeof(location.value -> 'regione') <> 'string'
          or (
            location.value ? 'citta'
            and pg_catalog.jsonb_typeof(location.value -> 'citta') not in ('string', 'null')
          )
          or nullif(pg_catalog.btrim(location.value ->> 'regione'), '') is null
          or pg_catalog.char_length(pg_catalog.btrim(location.value ->> 'regione')) > 80
          or pg_catalog.char_length(pg_catalog.btrim(coalesce(location.value ->> 'citta', ''))) > 120
      )
      and (
        select pg_catalog.count(*) = pg_catalog.count(
          distinct pg_catalog.jsonb_build_array(
            pg_catalog.btrim(location.value ->> 'regione'),
            nullif(pg_catalog.btrim(location.value ->> 'citta'), '')
          )
        )
        from pg_catalog.jsonb_array_elements(p_value) as location(value)
      )
  end;
$$;


ALTER FUNCTION private.publish_locations_are_valid(p_value jsonb) OWNER TO postgres;

-- FUNCTION: private.publish_object_has_only_keys(jsonb, text[], text[])
CREATE FUNCTION private.publish_object_has_only_keys(p_value jsonb, p_allowed_keys text[], p_required_keys text[] DEFAULT ARRAY[]::text[]) RETURNS boolean
    LANGUAGE sql IMMUTABLE PARALLEL SAFE
    SET search_path TO ''
    AS $$
  select case
    when p_value is null or pg_catalog.jsonb_typeof(p_value) <> 'object' then false
    else
      p_value ?& p_required_keys
      and not exists (
        select 1
        from pg_catalog.jsonb_object_keys(p_value) as object_key(name)
        where not (object_key.name = any (p_allowed_keys))
      )
  end;
$$;


ALTER FUNCTION private.publish_object_has_only_keys(p_value jsonb, p_allowed_keys text[], p_required_keys text[]) OWNER TO postgres;

-- FUNCTION: private.publish_prizes_are_valid(jsonb)
CREATE FUNCTION private.publish_prizes_are_valid(p_value jsonb) RETURNS boolean
    LANGUAGE sql IMMUTABLE PARALLEL SAFE
    SET search_path TO ''
    AS $$
  select case
    when p_value is null or pg_catalog.jsonb_typeof(p_value) <> 'array' then false
    when pg_catalog.jsonb_array_length(p_value) > 20 then false
    else not exists (
      select 1
      from pg_catalog.jsonb_array_elements(p_value) as prize(value)
      where not private.publish_object_has_only_keys(
        prize.value,
        array['id', 'posto', 'titoloPremio'],
        array['titoloPremio']
      )
        or not private.publish_text_is_valid(prize.value ->> 'id', false, 100)
        or not private.publish_text_is_valid(prize.value ->> 'posto', false, 160)
        or not private.publish_text_is_valid(prize.value ->> 'titoloPremio', true, 160)
    )
  end;
$$;


ALTER FUNCTION private.publish_prizes_are_valid(p_value jsonb) OWNER TO postgres;

-- FUNCTION: private.publish_single_announcement_v2(uuid, jsonb, text, text, text)
CREATE FUNCTION private.publish_single_announcement_v2(p_submission_id uuid, p_payload jsonb, p_terms_version text, p_privacy_version text, p_visibility text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_result jsonb;
  v_profile_id uuid;
  v_has_anonymous_profile boolean;
  v_is_retry boolean;
  v_profile_type text;
  v_draft jsonb;
  v_social_links jsonb;
begin
  perform private.assert_not_admin_account_v1((select auth.uid()));
  if (select auth.uid()) is null then raise exception using errcode = '28000', message = 'AUTH_REQUIRED'; end if;
  if p_visibility is distinct from 'gratuito' then raise exception using errcode = '22023', message = 'PRIORITY_PUBLICATION_DISABLED'; end if;
  if p_payload is null or pg_catalog.jsonb_typeof(p_payload) <> 'object' then
    raise exception using errcode = '22023', message = 'INVALID_PUBLISH_PAYLOAD';
  end if;

  if p_payload ? 'newsletter_subscribed' and pg_catalog.jsonb_typeof(p_payload -> 'newsletter_subscribed') <> 'boolean' then
    raise exception using errcode = '22023', message = 'INVALID_NEWSLETTER_CONSENT';
  end if;

  v_profile_type := p_payload ->> 'profile_type';
  v_social_links := p_payload -> 'profile_social_links';
  if v_social_links is not null and v_social_links <> 'null'::jsonb
    and pg_catalog.jsonb_typeof(v_social_links) <> 'object' then
    raise exception using errcode = '22023', message = 'INVALID_PROFILE_SOCIAL_LINKS';
  end if;

  if p_payload ->> 'announcement_type' = 'annuncio_torneo_evento'
    and not private.tournament_step12_detail_is_valid(p_payload -> 'detail') then
    raise exception using errcode = '22023', message = 'INVALID_TOURNAMENT_ANNOUNCEMENT_DETAIL';
  end if;

  v_result := private.publish_announcement_core_v2(
    p_submission_id,
    p_payload - 'profile_social_links' - 'newsletter_subscribed',
    p_terms_version,
    p_privacy_version,
    p_visibility
  );
  if v_result ->> 'status' <> 'success' then return v_result; end if;
  v_is_retry := coalesce((v_result ->> 'idempotent')::boolean, false);
  if v_is_retry then return v_result; end if;

  if exists (select 1 from private.announcement_submission where submission_id = p_submission_id and anonymous_at_publish) then
    update public.utente as owner
    set consenso_newsletter = coalesce((p_payload ->> 'newsletter_subscribed')::boolean, false),
        consenso_newsletter_aggiornato_il = pg_catalog.statement_timestamp(),
        ultima_modifica_il = pg_catalog.statement_timestamp()
    from private.announcement_submission as receipt
    where receipt.submission_id = p_submission_id and owner.utente_uuid = receipt.utente_id
      and owner.auth_user_uuid = (select auth.uid()) and owner.registrato_il is null;
    if not found then raise exception using errcode = '55000', message = 'ANONYMOUS_CONSENT_OWNER_NOT_FOUND'; end if;
    update private.announcement_submission
    set newsletter_subscribed = coalesce((p_payload ->> 'newsletter_subscribed')::boolean, false),
        newsletter_choice_at = pg_catalog.statement_timestamp()
    where submission_id = p_submission_id;
  end if;

  select announcement.autore_annuncio into v_profile_id
  from private.announcement_submission as submission
  join public.annuncio as announcement on announcement.uuid = submission.announcement_id
  where submission.submission_id = p_submission_id;
  if v_profile_id is null then raise exception using errcode = '55000', message = 'PUBLISH_RECEIPT_NOT_FOUND'; end if;

  if p_payload ->> 'announcement_type' = 'annuncio_campo_impianto' then
    perform private.save_facility_announcement_fields_v1(
      (v_result ->> 'announcementId')::uuid,
      p_payload -> 'detail'
    );
  end if;

  if p_payload ->> 'announcement_type' = 'annuncio_squadra_cerca_giocatore' then
    perform private.save_team_player_year_range_step06_v1(p_submission_id, p_payload -> 'detail');
  end if;
  if p_payload ->> 'announcement_type' = 'annuncio_squadra_cerca_staff' then
    perform private.save_team_staff_search_step07_v1(p_submission_id, p_payload -> 'detail');
  end if;

  v_has_anonymous_profile := p_payload -> 'profile_draft' is not null
    and p_payload -> 'profile_draft' <> 'null'::jsonb;
  if v_has_anonymous_profile then
    v_draft := p_payload -> 'profile_draft';
  elsif p_payload -> 'profile_update' is not null and p_payload -> 'profile_update' <> 'null'::jsonb then
    v_draft := p_payload -> 'profile_update' -> 'draft';
  else
    v_draft := null;
  end if;

  if v_profile_type = 'campi-impianti-sportivi'
    and v_draft is not null
    and pg_catalog.jsonb_typeof(v_draft) = 'object' then
    perform private.save_facility_step13_address_v1(v_profile_id, v_draft);
  end if;

  if v_draft is null or pg_catalog.jsonb_typeof(v_draft) <> 'object' then
    if v_social_links is not null and v_social_links <> 'null'::jsonb then
      raise exception using errcode = '22023', message = 'INVALID_PROFILE_SOCIAL_LINKS';
    end if;
    if v_profile_type = 'staff-sportivo' then
      perform private.snapshot_staff_step10_v1(p_submission_id, v_profile_id);
    elsif v_profile_type = 'arbitro' then
      perform private.snapshot_referee_career_sections_v1(p_submission_id, v_profile_id);
    end if;
    perform private.finalize_announcement_fields_v1(v_result, p_payload);
  perform private.finalize_profile_name_anonymity_v1(v_result, p_payload);
  perform private.finalize_player_highlights_visibility_v1(v_result, p_payload);
  perform private.finalize_updated_profile_fields_v1(v_result, p_payload);
  perform private.finalize_current_team_fields_v1(v_result,p_payload);
  return v_result;
  end if;

  if v_has_anonymous_profile and v_profile_type = 'giocatore' then
    perform private.save_player_highlights_for_profile_v1(v_profile_id, v_profile_type, v_draft);
    perform private.save_player_highlights_request_for_profile_v1(
      v_profile_id, v_profile_type,
      coalesce((v_draft ->> 'richiede_caricamento_highlights')::boolean, false)
    );
  end if;
  if v_social_links is not null and v_social_links <> 'null'::jsonb then
    perform private.sync_profile_social_links_v1(v_profile_id, v_profile_type, v_social_links);
  end if;

  if v_profile_type = 'giocatore' then
    perform private.save_player_step04_fields_v1(v_profile_id, v_draft);
  elsif v_profile_type = 'squadra' then
    perform private.save_team_step05_fields_v1(v_profile_id, v_draft);
  elsif v_profile_type = 'staff-sportivo' then
    perform private.save_staff_step10_fields_v1(v_profile_id, v_draft);
  elsif v_profile_type in ('servizi-consulenze', 'creators') then
    perform private.save_profile_business_fields_v1(v_profile_id, v_profile_type, v_draft);
  elsif v_profile_type = 'arbitro' then
    perform private.save_profile_career_sections_v1(v_profile_id, v_profile_type, v_draft);
  end if;

  if v_profile_type = 'staff-sportivo' then
    perform private.snapshot_staff_step10_v1(p_submission_id, v_profile_id);
  elsif v_profile_type = 'arbitro' then
    perform private.snapshot_referee_career_sections_v1(p_submission_id, v_profile_id);
  end if;
  perform private.finalize_announcement_fields_v1(v_result, p_payload);
  perform private.finalize_profile_name_anonymity_v1(v_result, p_payload);
  perform private.finalize_player_highlights_visibility_v1(v_result, p_payload);
  perform private.finalize_updated_profile_fields_v1(v_result, p_payload);
  perform private.finalize_current_team_fields_v1(v_result,p_payload);
  return v_result;
end;
$$;


ALTER FUNCTION private.publish_single_announcement_v2(p_submission_id uuid, p_payload jsonb, p_terms_version text, p_privacy_version text, p_visibility text) OWNER TO postgres;

-- FUNCTION: private.publish_text_array_is_valid(jsonb, boolean, integer, integer)
CREATE FUNCTION private.publish_text_array_is_valid(p_value jsonb, p_required boolean DEFAULT false, p_max_items integer DEFAULT 32, p_max_length integer DEFAULT 120) RETURNS boolean
    LANGUAGE sql IMMUTABLE PARALLEL SAFE
    SET search_path TO ''
    AS $$
  select case
    when p_value is null then not p_required
    when pg_catalog.jsonb_typeof(p_value) <> 'array' then false
    else
      pg_catalog.jsonb_array_length(p_value) <= p_max_items
      and (not p_required or pg_catalog.jsonb_array_length(p_value) > 0)
      and not exists (
        select 1
        from pg_catalog.jsonb_array_elements(p_value) as item(value)
        where pg_catalog.jsonb_typeof(item.value) <> 'string'
          or pg_catalog.char_length(pg_catalog.btrim(item.value #>> '{}')) not between 1 and p_max_length
      )
      and (
        select pg_catalog.count(*) = pg_catalog.count(distinct pg_catalog.btrim(item.value #>> '{}'))
        from pg_catalog.jsonb_array_elements(p_value) as item(value)
      )
  end;
$$;


ALTER FUNCTION private.publish_text_array_is_valid(p_value jsonb, p_required boolean, p_max_items integer, p_max_length integer) OWNER TO postgres;

-- FUNCTION: private.publish_text_is_valid(text, boolean, integer)
CREATE FUNCTION private.publish_text_is_valid(p_value text, p_required boolean DEFAULT false, p_max_length integer DEFAULT 5000) RETURNS boolean
    LANGUAGE sql IMMUTABLE PARALLEL SAFE
    SET search_path TO ''
    AS $$
  select case
    when nullif(pg_catalog.btrim(p_value), '') is null then not p_required
    else pg_catalog.char_length(pg_catalog.btrim(p_value)) <= p_max_length
  end;
$$;


ALTER FUNCTION private.publish_text_is_valid(p_value text, p_required boolean, p_max_length integer) OWNER TO postgres;

-- FUNCTION: private.purge_admin_audit_events_v1()
CREATE FUNCTION private.purge_admin_audit_events_v1() RETURNS bigint
    LANGUAGE plpgsql
    SET search_path TO ''
    SET "TimeZone" TO 'UTC'
    AS $$
declare v_deleted bigint;
begin
  delete from private.admin_audit_event_v1
    where occurred_at < private.admin_audit_retention_cutoff_v1(pg_catalog.transaction_timestamp());
  get diagnostics v_deleted = row_count;
  return v_deleted;
end;
$$;


ALTER FUNCTION private.purge_admin_audit_events_v1() OWNER TO postgres;

-- COMMENT: private.FUNCTION purge_admin_audit_events_v1()
COMMENT ON FUNCTION private.purge_admin_audit_events_v1() IS 'Reserved maintenance, no arguments. Deletes strictly older than 12 calendar months in UTC. Scheduling is separate; never grant to dashboard/API roles.';

-- FUNCTION: private.record_admin_server_audit_v1(text, text, uuid, uuid, uuid, uuid, text)
CREATE FUNCTION private.record_admin_server_audit_v1(p_action text, p_outcome text, p_correlation_uuid uuid, p_actor_auth_user_uuid uuid DEFAULT NULL::uuid, p_actor_utente_uuid uuid DEFAULT NULL::uuid, p_resource_uuid uuid DEFAULT NULL::uuid, p_failure_code text DEFAULT NULL::text) RETURNS uuid
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare v_resource_type text;
begin
  -- current_user is the definer, NOT the external caller. Check the original
  -- SQL role too, so an authenticated caller cannot enter through another RPC.
  if pg_catalog.current_setting('role',true) is distinct from 'service_role'
    or ((select auth.jwt()) ->> 'role') is distinct from 'service_role' then
    raise exception using errcode='42501', message='ADMIN_SERVER_AUDIT_BACKEND_REQUIRED';
  end if;
  if p_outcome is null or p_outcome collate "C" not in ('success','failure')
    or (p_outcome collate "C" = 'success' and
      (p_action is null or p_action collate "C" not in ('auth.login','auth.logout'))) then
    raise exception using errcode='22023', message='ADMIN_SERVER_AUDIT_EVENT_INVALID';
  end if;
  v_resource_type := case when p_action collate "C" in ('auth.login','auth.logout','auth.access_denied')
    then 'session' when p_action collate "C" = 'announcement.export'
    then 'announcement_export' when p_action = 'report.update' then 'report' when p_action = 'invitation.consider' then 'invitation' when p_action in ('profile.verify','profile.unverify','profile.hide','profile.show') then 'profile' when p_action='distribution.save' then 'distribution' when p_action='distribution.channel_save' then 'distribution_channel' else 'announcement' end;
  -- No payload/reason/timestamp arguments, and no human authorization bypass.
  -- Identity is attested by trusted backend code, not inferred from a service
  -- JWT. In particular logout may already have removed the original session.
  return private.append_admin_audit_event_v1(p_actor_auth_user_uuid,p_actor_utente_uuid,
    p_action,v_resource_type,p_resource_uuid,p_outcome,p_correlation_uuid,
    null,p_failure_code,'{}'::jsonb,'{}'::jsonb);
end;
$$;


ALTER FUNCTION private.record_admin_server_audit_v1(p_action text, p_outcome text, p_correlation_uuid uuid, p_actor_auth_user_uuid uuid, p_actor_utente_uuid uuid, p_resource_uuid uuid, p_failure_code text) OWNER TO postgres;

-- FUNCTION: private.referee_experiences_v1(jsonb, boolean)
CREATE FUNCTION private.referee_experiences_v1(p_value jsonb, p_clear boolean DEFAULT false) RETURNS jsonb
    LANGUAGE sql IMMUTABLE
    SET search_path TO ''
    AS $$
  select coalesce(pg_catalog.jsonb_agg(
    (item - 'squadraProfiloId' - 'squadraIstanzaId')
      || case when p_clear then '{"titolo":"","ente":""}'::jsonb else '{}'::jsonb end
    order by position), '[]'::jsonb)
  from pg_catalog.jsonb_array_elements(p_value) with ordinality as entries(item, position);
$$;


ALTER FUNCTION private.referee_experiences_v1(p_value jsonb, p_clear boolean) OWNER TO postgres;

-- FUNCTION: private.refresh_profile_activity(uuid, text)
CREATE FUNCTION private.refresh_profile_activity(p_id uuid, p_type text) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare v_hash text;
begin
  perform 1 from public.profilo where uuid=p_id for update;
  v_hash := md5(private.profile_content_snapshot(p_id,p_type)::text);
  if v_hash is null then return; end if;
  insert into private.profile_activity values(p_id,p_type,v_hash,transaction_timestamp())
    on conflict(profile_id,profile_type) do update set content_hash=excluded.content_hash,
      last_activity=greatest(private.profile_activity.last_activity,excluded.last_activity)
    where private.profile_activity.content_hash is distinct from excluded.content_hash;
end;
$$;


ALTER FUNCTION private.refresh_profile_activity(p_id uuid, p_type text) OWNER TO postgres;

-- FUNCTION: private.regional_capture_backup(uuid, text)
CREATE FUNCTION private.regional_capture_backup(p_id uuid, p_reason text) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $_$
declare snapshot jsonb; tab text; contents jsonb; source_schema text;
begin
  select jsonb_build_object('base',to_jsonb(a)) into snapshot from public.annuncio a where uuid=p_id;
  foreach tab in array array['annuncio_generico','annuncio_giocatore','annuncio_squadra_cerca_giocatore','annuncio_squadra_cerca_staff','annuncio_squadra_cerca_partita','annuncio_squadra_cerca_sponsor','annuncio_staff_sportivo','annuncio_arbitro','annuncio_torneo_evento','annuncio_campo_impianto','annuncio_servizi_consulenze','annuncio_creator','localita_annuncio','contatto_annuncio','link_social_annuncio','media_annuncio','annuncio_salvato','manifestazioni_interesse','segnalazioni'] loop
    source_schema:=case when tab in ('manifestazioni_interesse','segnalazioni') then 'private' else 'public' end;
    if to_regclass(source_schema||'.'||tab) is not null then
      execute format('select coalesce(jsonb_agg(to_jsonb(s)),''[]''::jsonb) from %I.%I s where uuid_annuncio=$1',source_schema,tab) into contents using p_id;
      snapshot:=snapshot||jsonb_build_object(tab,contents);
    end if;
  end loop;
  snapshot:=snapshot||jsonb_build_object('receipt',(select to_jsonb(s) from private.announcement_submission s where announcement_id=p_id));
  insert into private.regional_publication_backup(announcement_id,reason,snapshot) values(p_id,p_reason,snapshot) on conflict do nothing;
end $_$;


ALTER FUNCTION private.regional_capture_backup(p_id uuid, p_reason text) OWNER TO postgres;

-- FUNCTION: private.regional_copy_rows(text, uuid, uuid, text)
CREATE FUNCTION private.regional_copy_rows(p_table text, p_source uuid, p_target uuid, p_region text DEFAULT NULL::text) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $_$
declare cols text; filter_sql text;
begin
  if p_table<>all(array['annuncio_generico','annuncio_giocatore','annuncio_squadra_cerca_giocatore','annuncio_squadra_cerca_staff','annuncio_squadra_cerca_partita','annuncio_squadra_cerca_sponsor','annuncio_staff_sportivo','annuncio_arbitro','annuncio_torneo_evento','annuncio_campo_impianto','annuncio_servizi_consulenze','annuncio_creator','localita_annuncio','contatto_annuncio','link_social_annuncio','media_annuncio']) then raise exception 'INVALID_COPY_TABLE'; end if;
  if to_regclass('public.'||p_table) is null then return; end if;
  select string_agg(quote_ident(attname),',' order by attnum) into cols from pg_attribute
    where attrelid=to_regclass('public.'||p_table) and attnum>0 and not attisdropped and attname<>'id' and attidentity='' and attgenerated='';
  filter_sql:=case when p_table='localita_annuncio' then ' and btrim(s.regione)=$3' else '' end;
  execute format('insert into public.%1$I(%2$s) select %2$s from (select (jsonb_populate_record(null::public.%1$I,to_jsonb(s)||jsonb_build_object(''uuid_annuncio'',$2))).* from public.%1$I s where s.uuid_annuncio=$1%3$s) copied',p_table,cols,filter_sql)
    using p_source,p_target,p_region;
end $_$;


ALTER FUNCTION private.regional_copy_rows(p_table text, p_source uuid, p_target uuid, p_region text) OWNER TO postgres;

-- FUNCTION: private.regional_emit_notification(uuid, boolean, text)
CREATE FUNCTION private.regional_emit_notification(p_id uuid, p_insert boolean, p_previous text) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare a public.annuncio; recipient uuid; target jsonb; first_id uuid; first_group uuid;
begin
  select * into a from public.annuncio where uuid=p_id;
  if not found or a.eliminato_il is not null then return; end if;
  select p.uuid_utente into recipient from public.profilo p join public.utente u on u.utente_uuid=p.uuid_utente
    where p.uuid=a.autore_annuncio and u.registrato_il is not null;
  target:=private.notification_target_ref(a.uuid,null);
  if recipient is not null and a.stato_annuncio is not null and (p_insert or p_previous is distinct from a.stato_annuncio) then
    insert into private.notifiche(destinatario,tipo,evento,dati) values(recipient,'stato_annuncio','stato:'||a.uuid||':'||gen_random_uuid(),
      jsonb_build_object('target',target,'state',a.stato_annuncio,'info',a.info_stato_annuncio));
  end if;
  if a.stato_annuncio='pubblicato' and a.nascosto is false and a.profile_admin_hidden is false and a.privato is false then
    insert into private.annunci_notificati values(a.uuid) on conflict do nothing returning annuncio into first_id;
    if first_id is null then return; end if;
    if a.gruppo_pubblicazione is not null then
      update private.regional_publication set followers_notified=true where id=a.gruppo_pubblicazione and not followers_notified returning id into first_group;
      if first_group is null then return; end if;
    end if;
    if recipient is not null then
      insert into private.notifiche(destinatario,tipo,evento,dati)
      select distinct p.uuid_utente,'annuncio_seguito','pubblicazione:'||coalesce(a.gruppo_pubblicazione,a.uuid),
        jsonb_build_object('actor',private.notification_profile_ref(a.autore_annuncio),'target',target)
      from public.profilo_follow f join public.profilo p on p.uuid=f.uuid_profilo_follower join public.utente u on u.utente_uuid=p.uuid_utente
      where f.uuid_profilo_seguito=a.autore_annuncio and p.uuid_utente<>recipient and u.registrato_il is not null on conflict do nothing;
    end if;
  end if;
end $$;


ALTER FUNCTION private.regional_emit_notification(p_id uuid, p_insert boolean, p_previous text) OWNER TO postgres;

-- FUNCTION: private.regional_publication_result(uuid, boolean)
CREATE FUNCTION private.regional_publication_result(p_group uuid, p_retry boolean) RETURNS jsonb
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
  select jsonb_build_object('status',case when count(a.uuid)=0 then 'consumed' else 'success' end,'publicationId',p_group,
    'announcementId',(array_agg(a.uuid order by i.region nulls last) filter(where a.uuid is not null))[1],
    'announcements',coalesce(jsonb_agg(jsonb_build_object('id',a.uuid,'region',i.region,'status',a.stato_annuncio) order by i.region nulls last) filter(where a.uuid is not null),'[]'::jsonb),'idempotent',p_retry)
  from private.regional_publication_item i left join public.annuncio a on a.uuid=i.announcement_id and a.eliminato_il is null where i.publication_id=p_group;
$$;


ALTER FUNCTION private.regional_publication_result(p_group uuid, p_retry boolean) OWNER TO postgres;

-- FUNCTION: private.regional_split_announcement(uuid, uuid)
CREATE FUNCTION private.regional_split_announcement(p_source uuid, p_group uuid) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $_$
declare a public.annuncio; regions text[]; region text; target uuid; first_region text; cols text; tab text; original_trash timestamptz; original_trash_actor uuid;
begin
  select * into strict a from public.annuncio where uuid=p_source for update;
  original_trash:=a.eliminato_il; original_trash_actor:=a.eliminato_da;
  select array_agg(distinct btrim(regione) order by btrim(regione)) into regions from public.localita_annuncio where uuid_annuncio=p_source and nullif(btrim(regione),'') is not null;
  if a.tipologia_annuncio='annuncio_squadra_cerca_sponsor' then regions:=null; end if;
  first_region:=regions[1];
  -- Preserve frozen records without inserting children under a trashed parent.
  update public.annuncio set eliminato_il=null,eliminato_da=null,gruppo_pubblicazione=p_group,regione_pubblicazione=first_region where uuid=p_source;
  insert into private.regional_publication_item values(p_group,p_source,first_region);
  select string_agg(quote_ident(attname),',' order by attnum) into cols from pg_attribute where attrelid='public.annuncio'::regclass and attnum>0 and not attisdropped and attidentity='' and attgenerated='';
  foreach region in array coalesce(regions[2:],array[]::text[]) loop
    target:=gen_random_uuid();
    execute format('insert into public.annuncio(%1$s) select %1$s from jsonb_populate_record(null::public.annuncio,$1)',cols)
      using to_jsonb(a)||jsonb_build_object('uuid',target,'gruppo_pubblicazione',p_group,'regione_pubblicazione',region,'eliminato_il',null,'eliminato_da',null);
    foreach tab in array array['annuncio_generico','annuncio_giocatore','annuncio_squadra_cerca_giocatore','annuncio_squadra_cerca_staff','annuncio_squadra_cerca_partita','annuncio_squadra_cerca_sponsor','annuncio_staff_sportivo','annuncio_arbitro','annuncio_torneo_evento','annuncio_campo_impianto','annuncio_servizi_consulenze','annuncio_creator','localita_annuncio','contatto_annuncio','link_social_annuncio','media_annuncio'] loop
      perform private.regional_copy_rows(tab,p_source,target,region);
    end loop;
    update public.annuncio set eliminato_il=original_trash,eliminato_da=original_trash_actor where uuid=target;
    insert into private.regional_publication_item values(p_group,target,region);
  end loop;
  delete from public.localita_annuncio where uuid_annuncio=p_source and (first_region is null or btrim(regione) is distinct from first_region);
  update public.annuncio set eliminato_il=original_trash,eliminato_da=original_trash_actor where uuid=p_source;
end $_$;


ALTER FUNCTION private.regional_split_announcement(p_source uuid, p_group uuid) OWNER TO postgres;

-- FUNCTION: private.registered_internal_user_id(uuid)
CREATE FUNCTION private.registered_internal_user_id(p_auth_user_id uuid) RETURNS uuid
    LANGUAGE plpgsql STABLE
    SET search_path TO ''
    AS $$
declare
  v_internal_user_id uuid;
begin
  perform private.assert_not_admin_account_v1(p_auth_user_id);
  if p_auth_user_id is null then
    raise exception using errcode = '22023', message = 'AUTH_REQUIRED';
  end if;

  select app_user.utente_uuid
  into v_internal_user_id
  from public.utente as app_user
  where app_user.auth_user_uuid = p_auth_user_id
    and app_user.registrato_il is not null;

  if v_internal_user_id is null then
    raise exception using errcode = 'P0001', message = 'BASE_PROFILE_NOT_FOUND';
  end if;

  return v_internal_user_id;
end;
$$;


ALTER FUNCTION private.registered_internal_user_id(p_auth_user_id uuid) OWNER TO postgres;

-- FUNCTION: private.reject_admin_personal_owner_v1()
CREATE FUNCTION private.reject_admin_personal_owner_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare v_owner uuid; v_kind text;
begin
  if tg_table_name = 'profilo' then v_owner := new.uuid_utente;
  else v_owner := new.creato_da;
  end if;
  select u.tipologia_utente into v_kind from public.utente u
    where u.utente_uuid = v_owner for share;
  if v_kind collate "C" = 'Admin' then
    -- Only a clone of a pre-existing member in the protected backfill transaction.
    if tg_table_name = 'annuncio' and tg_op = 'INSERT' then
      if exists(select 1 from private.regional_publication_context c
        where c.transaction_id=txid_current() and c.mode='backfill')
        and exists(select 1 from private.regional_publication_item i
        join public.annuncio original on original.uuid=i.announcement_id
        where i.publication_id=new.gruppo_pubblicazione
          and original.gruppo_pubblicazione=new.gruppo_pubblicazione
          and original.uuid<>new.uuid and original.creato_da=new.creato_da
          and original.autore_annuncio is not distinct from new.autore_annuncio
          and original.tipologia_annuncio is not distinct from new.tipologia_annuncio) then
        return new;
      end if;
    end if;
    raise exception using errcode = '42501', message = 'ADMIN_PERSONAL_ACCOUNT_FORBIDDEN';
  end if;
  return new;
end $$;


ALTER FUNCTION private.reject_admin_personal_owner_v1() OWNER TO postgres;

-- FUNCTION: private.reject_restricted_registration_v1()
CREATE FUNCTION private.reject_restricted_registration_v1() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
begin
  if new.payload ->> 'primaryProfileType' in ('servizi-consulenze', 'creators')
    or (case when pg_catalog.jsonb_typeof(new.payload -> 'selectedProfileTypes') = 'array'
      then exists (select 1 from pg_catalog.jsonb_array_elements_text(new.payload -> 'selectedProfileTypes') as item(value)
        where item.value in ('servizi-consulenze', 'creators')) else false end)
    or (case when pg_catalog.jsonb_typeof(new.payload -> 'profiles') = 'array'
      then exists (select 1 from pg_catalog.jsonb_array_elements(new.payload -> 'profiles') as item(value)
        where item.value ->> 'type' in ('servizi-consulenze', 'creators')) else false end) then
    raise exception using errcode = '42501', message = 'PROFILE_TYPE_RESTRICTED';
  end if;
  return new;
end;
$$;


ALTER FUNCTION private.reject_restricted_registration_v1() OWNER TO postgres;

-- FUNCTION: private.require_admin_context_v1()
CREATE FUNCTION private.require_admin_context_v1() RETURNS TABLE(auth_user_uuid uuid, utente_uuid uuid)
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO ''
    SET "TimeZone" TO 'UTC'
    AS $_$
declare
  v_jwt jsonb := (select auth.jwt());
  v_auth_id uuid;
  v_session_id uuid;
  v_user_id uuid;
  v_now timestamptz := pg_catalog.statement_timestamp();
  v_policy private.admin_session_policy_v1%rowtype;
  v_session auth.sessions%rowtype;
  v_last_refresh timestamptz;
begin
  -- PostgREST must validate the JWT signature. Only its trusted claims are
  -- accepted here; metadata and request parameters are never authorization.
  if v_jwt ->> 'role' is distinct from 'authenticated'
    or coalesce(v_jwt ->> 'sub', '') !~* '^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$'
    or coalesce(v_jwt ->> 'session_id', '') !~* '^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$'
    or pg_catalog.jsonb_typeof(v_jwt -> 'exp') is distinct from 'number'
    or coalesce(v_jwt ->> 'exp', '') !~ '^[0-9]{1,12}$' then
    raise exception using errcode = '42501', message = 'ADMIN_ACCESS_DENIED';
  end if;
  if (v_jwt ->> 'exp')::numeric <= extract(epoch from v_now) then
    raise exception using errcode = '42501', message = 'ADMIN_ACCESS_DENIED';
  end if;
  if v_jwt ? 'nbf' then
    if pg_catalog.jsonb_typeof(v_jwt -> 'nbf') is distinct from 'number'
      or coalesce(v_jwt ->> 'nbf', '') !~ '^[0-9]{1,12}$' then
      raise exception using errcode = '42501', message = 'ADMIN_ACCESS_DENIED';
    end if;
    if (v_jwt ->> 'nbf')::numeric > extract(epoch from v_now) then
      raise exception using errcode = '42501', message = 'ADMIN_ACCESS_DENIED';
    end if;
  end if;
  v_auth_id := (v_jwt ->> 'sub')::uuid;
  v_session_id := (v_jwt ->> 'session_id')::uuid;
  if v_auth_id is distinct from (select auth.uid()) then
    raise exception using errcode = '42501', message = 'ADMIN_ACCESS_DENIED';
  end if;

  select u.utente_uuid into v_user_id
    from public.utente u join auth.users a on a.id = u.auth_user_uuid
    where u.auth_user_uuid = v_auth_id and u.tipologia_utente collate "C" = 'Admin'
      and a.email_confirmed_at is not null and nullif(pg_catalog.btrim(a.email), '') is not null
      and a.deleted_at is null and not coalesce(a.is_anonymous, false)
      and (a.banned_until is null or a.banned_until <= v_now);
  if v_user_id is null then
    raise exception using errcode = '42501', message = 'ADMIN_ACCESS_DENIED';
  end if;
  select * into v_policy from private.admin_session_policy_v1 where singleton;
  if not found or v_policy.verified_at is null or v_policy.verified_at > v_now
    or v_policy.unsupported_auth_settings or v_policy.single_session_per_user then
    -- Phase 03B must verify the deployed Auth version/settings. Until supported,
    -- single-session, session-tag and low-AAL timeout settings cannot be ignored.
    raise exception using errcode = '42501', message = 'ADMIN_SESSION_POLICY_UNVERIFIED';
  end if;
  select * into v_session from auth.sessions s where s.id = v_session_id and s.user_id = v_auth_id;
  if not found or v_session.created_at is null
    or (v_session.not_after is not null and v_session.not_after <= v_now)
    or (v_policy.timebox_seconds is not null
      and v_session.created_at + pg_catalog.make_interval(secs => v_policy.timebox_seconds) <= v_now) then
    raise exception using errcode = '42501', message = 'ADMIN_ACCESS_DENIED';
  end if;
  if v_policy.inactivity_timeout_seconds is not null then
    v_last_refresh := v_session.refreshed_at;
    if v_last_refresh is null then
      -- Legacy Auth versions can retain refresh timestamps only on the tokens.
      -- Read timestamp metadata only, never a token value.
      select greatest(v_session.created_at, max(r.updated_at)) into v_last_refresh
        from auth.refresh_tokens r where r.session_id = v_session_id and not r.revoked;
    end if;
    if v_last_refresh + pg_catalog.make_interval(secs => v_policy.inactivity_timeout_seconds) <= v_now then
      raise exception using errcode = '42501', message = 'ADMIN_ACCESS_DENIED';
    end if;
  end if;
  return query select v_auth_id, v_user_id;
end;
$_$;


ALTER FUNCTION private.require_admin_context_v1() OWNER TO postgres;

-- FUNCTION: private.require_whatsapp_import_channel_v1(text)
CREATE FUNCTION private.require_whatsapp_import_channel_v1(p_region text) RETURNS uuid
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare channel uuid;
begin
  perform pg_advisory_xact_lock(hashtextextended('distribution-channels',1));
  begin
    select id into strict channel from private.distribution_channel_v1 where active and region=p_region for share;
  exception when no_data_found or too_many_rows then
    raise exception 'ADMIN_CREATION_SOURCE_CHANNEL_UNAVAILABLE' using errcode='22023';
  end;
  return channel;
end $$;


ALTER FUNCTION private.require_whatsapp_import_channel_v1(p_region text) OWNER TO postgres;

-- FUNCTION: private.save_current_team_fields_v1(uuid, text, jsonb)
CREATE FUNCTION private.save_current_team_fields_v1(p_profile uuid, p_type text, p_draft jsonb) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $_$
declare
  v_old public.profilo_giocatore;
  v_tournament record;
  v_team_profile_id uuid;
  v_team_name text;
  v_team_is_anonymous boolean;
  v_team_category text;
  v_team_tournament_name text;
  v_id bigint;
  v_name text;
  v_category text;
  v_tournament_name text;
  v_from text;
  v_history jsonb;
  v_archived jsonb;
begin
  if p_type = 'squadra' then
    if not (p_draft ? 'torneo_attuale_id' or p_draft ? 'torneo_attuale_nome') then return; end if;
    v_category := p_draft->>'categoria_attuale';
    if not private.team_category_is_valid_v1(v_category) then
      raise exception 'TEAM_FIRST_TEAM_CATEGORY_REQUIRED' using errcode = '22023';
    end if;
    v_name := nullif(btrim(p_draft->>'torneo_attuale_nome'), '');
    v_id := nullif(p_draft->>'torneo_attuale_id', '')::bigint;
    if (p_draft->>'categoria_attuale') not like '%::Tornei' then
      v_name := null;
      v_id := null;
    end if;
    if v_id is not null then
      select t.nome_organizzazione into v_tournament
      from public.profilo_torneo_evento t
      join public.profilo p on p.uuid = t.uuid_profilo
      where t.id = v_id and not t.nascosto and not p.nascosto and p.uuid_utente is not null
      for share of t, p;
      if not found then raise exception 'CURRENT_TOURNAMENT_UNAVAILABLE' using errcode = '22023'; end if;
      v_name := v_tournament.nome_organizzazione;
    end if;
    if char_length(v_name) > 160 then
      raise exception 'INVALID_CURRENT_TOURNAMENT' using errcode = '22023';
    end if;
    update public.profilo_squadra
      set categoria_attuale = v_category, torneo_attuale_id = v_id, torneo_attuale_nome = v_name
      where uuid_profilo = p_profile;
  elsif p_type = 'giocatore' then
    if not (p_draft ? 'squadra_attuale_nome' or p_draft ? 'squadra_attuale_id') then return; end if;
    select * into v_old from public.profilo_giocatore where uuid_profilo = p_profile for update;
    if not found then raise exception 'PROFILE_NOT_FOUND'; end if;

    v_id := nullif(p_draft->>'squadra_attuale_id', '')::bigint;
    v_name := nullif(btrim(p_draft->>'squadra_attuale_nome'), '');
    v_category := nullif(btrim(p_draft->>'categoria_attuale'), '');
    v_from := nullif(btrim(p_draft->>'squadra_attuale_dal'), '');
    if v_old.disponibilita = 'svincolato' then
      v_id := null;
      v_name := null;
      v_category := null;
      v_from := null;
    end if;

    if v_id is not null then
      select t.uuid_profilo, t.nome_societa, t.nominativo_anonimo, t.categoria_attuale, t.torneo_attuale_nome
        into v_team_profile_id, v_team_name, v_team_is_anonymous, v_team_category, v_team_tournament_name
      from public.profilo_squadra t
      join public.profilo p on p.uuid = t.uuid_profilo
      where t.id = v_id and not t.nascosto and not p.nascosto and p.uuid_utente is not null
      for share of t, p;
      if not found then raise exception 'CURRENT_TEAM_UNAVAILABLE' using errcode = '22023'; end if;

      v_name := private.public_profile_name_v1('squadra', v_team_is_anonymous, v_team_name);
      v_category := v_team_category;
      v_tournament_name := v_team_tournament_name;
    elsif v_name is not distinct from v_old.squadra_attuale_nome
      and v_category is not distinct from v_old.squadra_attuale_categoria then
      v_tournament_name := v_old.squadra_attuale_torneo;
    end if;

    if char_length(v_name) > 160 or (v_from is not null and (
      v_from !~ '^(19|20)[0-9]{2}$'
      or v_from::int > extract(year from now() at time zone 'Europe/Rome')
    )) then
      raise exception 'INVALID_CURRENT_TEAM' using errcode = '22023';
    end if;

    v_history := coalesce(v_old.storico_carriera, '[]'::jsonb);
    if v_old.squadra_attuale_nome is not null and (
      v_name is distinct from v_old.squadra_attuale_nome or v_id is distinct from v_old.squadra_attuale_id
    ) then
      v_archived := jsonb_build_object(
        'id', gen_random_uuid()::text,
        'titolo', v_old.squadra_attuale_nome,
        'ente', private.current_category_label_v1(v_old.squadra_attuale_categoria, v_old.squadra_attuale_torneo),
        'periodoDa', coalesce(v_old.squadra_attuale_dal, ''),
        'periodoA', extract(year from now() at time zone 'Europe/Rome')::int::text,
        'descrizione', '',
        'stato', 'conseguito',
        'squadraProfiloId', v_old.squadra_attuale_profilo_id,
        'squadraIstanzaId', v_old.squadra_attuale_id
      );
      v_history := jsonb_build_array(v_archived) || v_history;
    end if;

    -- Adopt an identical pre-existing open experience rather than showing it twice.
    if v_name is not null then
      if v_from is null then
        select nullif(e->>'periodoDa', '') into v_from
        from jsonb_array_elements(v_history) e
        where e->>'periodoA' = 'oggi' and e->>'titolo' = v_name
          and e->>'ente' = private.current_category_label_v1(v_category, v_tournament_name)
        limit 1;
      end if;
      select coalesce(jsonb_agg(e), '[]'::jsonb) into v_history
      from jsonb_array_elements(v_history) e
      where not (
        coalesce(e->>'periodoA', '') = 'oggi'
        and coalesce(e->>'titolo', '') = v_name
        and coalesce(e->>'ente', '') = private.current_category_label_v1(v_category, v_tournament_name)
      );
    end if;

    update public.profilo_giocatore set
      squadra_attuale_id = v_id,
      squadra_attuale_profilo_id = v_team_profile_id,
      squadra_attuale_nome = v_name,
      squadra_attuale_categoria = v_category,
      squadra_attuale_torneo = v_tournament_name,
      squadra_attuale_dal = case when v_name is not null then v_from else null end,
      categoria_attuale = v_category,
      storico_carriera = v_history
    where uuid_profilo = p_profile;
  end if;
end;
$_$;


ALTER FUNCTION private.save_current_team_fields_v1(p_profile uuid, p_type text, p_draft jsonb) OWNER TO postgres;

-- FUNCTION: private.save_facility_announcement_fields_v1(uuid, jsonb)
CREATE FUNCTION private.save_facility_announcement_fields_v1(p_announcement_id uuid, p_detail jsonb) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $_$
declare
  v_schedule jsonb;
begin
  if p_detail is null or pg_catalog.jsonb_typeof(p_detail) is distinct from 'object'
    or not private.publish_text_is_valid(p_detail ->> 'indirizzo', true, 160) then
    raise exception using errcode = '22023', message = 'INVALID_FACILITY_ANNOUNCEMENT';
  end if;
  if pg_catalog.jsonb_typeof(p_detail -> 'tipologie_sport') is distinct from 'array' then
    raise exception using errcode = '22023', message = 'INVALID_FACILITY_ANNOUNCEMENT';
  end if;
  if pg_catalog.jsonb_array_length(p_detail -> 'tipologie_sport') <> 1 then
    raise exception using errcode = '22023', message = 'INVALID_FACILITY_ANNOUNCEMENT';
  end if;

  v_schedule := p_detail -> 'orari';
  if pg_catalog.jsonb_typeof(v_schedule) is distinct from 'array' then
    raise exception using errcode = '22023', message = 'INVALID_FACILITY_ANNOUNCEMENT';
  end if;
  if pg_catalog.jsonb_array_length(v_schedule) <> 7 then
    raise exception using errcode = '22023', message = 'INVALID_FACILITY_ANNOUNCEMENT';
  end if;

  if (select count(distinct entry.value ->> 'giorno')
      from pg_catalog.jsonb_array_elements(v_schedule) as entry(value)) <> 7
    or exists (
      select 1
      from pg_catalog.jsonb_array_elements(v_schedule) as entry(value)
      where not private.publish_object_has_only_keys(
          entry.value,
          array['giorno', 'attivo', 'dalle', 'alle'],
          array['giorno', 'attivo', 'dalle', 'alle']
        )
        or pg_catalog.jsonb_typeof(entry.value) is distinct from 'object'
        or entry.value ->> 'giorno' not in (
          'lunedi', 'martedi', 'mercoledi', 'giovedi', 'venerdi', 'sabato', 'domenica'
        )
        or pg_catalog.jsonb_typeof(entry.value -> 'attivo') is distinct from 'boolean'
        or pg_catalog.jsonb_typeof(entry.value -> 'dalle') is distinct from 'string'
        or pg_catalog.jsonb_typeof(entry.value -> 'alle') is distinct from 'string'
        or coalesce(entry.value ->> 'dalle', '') !~ '^$|^([01][0-9]|2[0-3]):[0-5][0-9]$'
        or coalesce(entry.value ->> 'alle', '') !~ '^$|^([01][0-9]|2[0-3]):[0-5][0-9]$'
    )
    or not exists (
      select 1 from public.localita_annuncio as location
      where location.uuid_annuncio = p_announcement_id
        and nullif(pg_catalog.btrim(location.regione), '') is not null
        and nullif(pg_catalog.btrim(location.citta), '') is not null
    )
    or (select count(*) from public.localita_annuncio as location
        where location.uuid_annuncio = p_announcement_id) <> 1 then
    raise exception using errcode = '22023', message = 'INVALID_FACILITY_ANNOUNCEMENT';
  end if;

  update public.annuncio_campo_impianto
  set indirizzo = pg_catalog.btrim(p_detail ->> 'indirizzo'),
      orari = v_schedule
  where uuid_annuncio = p_announcement_id;
  if not found then
    raise exception using errcode = 'P0001', message = 'ANNOUNCEMENT_NOT_FOUND';
  end if;
end;
$_$;


ALTER FUNCTION private.save_facility_announcement_fields_v1(p_announcement_id uuid, p_detail jsonb) OWNER TO postgres;

-- FUNCTION: private.save_facility_step13_address_v1(uuid, jsonb)
CREATE FUNCTION private.save_facility_step13_address_v1(p_profile_id uuid, p_draft jsonb) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
begin
  if pg_catalog.jsonb_typeof(p_draft) is distinct from 'object' then
    raise exception using errcode = '22023', message = 'INVALID_FACILITY_PROFILE';
  end if;
  if not (p_draft ? 'indirizzo') then
    return;
  end if;
  if pg_catalog.jsonb_typeof(p_draft -> 'indirizzo') not in ('string', 'null')
    or pg_catalog.length(coalesce(p_draft ->> 'indirizzo', '')) > 160 then
    raise exception using errcode = '22023', message = 'INVALID_FACILITY_PROFILE';
  end if;

  update public.profilo_campi_impianti
  set indirizzo = nullif(pg_catalog.btrim(p_draft ->> 'indirizzo'), '')
  where uuid_profilo = p_profile_id and nascosto = false;
  if not found then
    raise exception using errcode = 'P0001', message = 'PROFILE_NOT_FOUND';
  end if;
end;
$$;


ALTER FUNCTION private.save_facility_step13_address_v1(p_profile_id uuid, p_draft jsonb) OWNER TO postgres;

-- FUNCTION: private.save_owned_subprofile_core_v1(uuid, text, jsonb, jsonb)
CREATE FUNCTION private.save_owned_subprofile_core_v1(p_user_id uuid, p_profile_type text, p_draft jsonb, p_locations jsonb) RETURNS jsonb
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare
  v_profile_id uuid;
  v_subprofile_id bigint;
  v_profile_count integer;
  v_exists boolean;
begin
  if p_user_id is null then
    raise exception using errcode = '22023', message = 'AUTH_REQUIRED';
  end if;
  if p_profile_type not in ('giocatore', 'squadra', 'staff-sportivo', 'arbitro', 'torneo-evento', 'campi-impianti-sportivi', 'servizi-consulenze', 'creators') then
    raise exception using errcode = '22023', message = 'UNSUPPORTED_PROFILE_TYPE';
  end if;
  if p_draft is null or jsonb_typeof(p_draft) <> 'object' or p_locations is null or jsonb_typeof(p_locations) <> 'array' then
    raise exception using errcode = '22023', message = 'INVALID_PROFILE_PAYLOAD';
  end if;
  if exists (select 1 from jsonb_array_elements(p_locations) as location(value) where jsonb_typeof(location.value) <> 'object' or nullif(btrim(location.value ->> 'regione'), '') is null) then
    raise exception using errcode = '22023', message = 'INVALID_PROFILE_LOCATIONS';
  end if;

  select profilo.uuid into v_profile_id from public.profilo where profilo.uuid_utente = p_user_id for update;
  if v_profile_id is null then
    raise exception using errcode = 'P0001', message = 'BASE_PROFILE_NOT_FOUND';
  end if;

  case p_profile_type
    when 'giocatore' then select id into v_subprofile_id from public.profilo_giocatore where uuid_profilo = v_profile_id;
    when 'squadra' then select id into v_subprofile_id from public.profilo_squadra where uuid_profilo = v_profile_id;
    when 'staff-sportivo' then select id into v_subprofile_id from public.profilo_staff_sportivo where uuid_profilo = v_profile_id;
    when 'arbitro' then select id into v_subprofile_id from public.profilo_arbitro where uuid_profilo = v_profile_id;
    when 'torneo-evento' then select id into v_subprofile_id from public.profilo_torneo_evento where uuid_profilo = v_profile_id;
    when 'campi-impianti-sportivi' then select id into v_subprofile_id from public.profilo_campi_impianti where uuid_profilo = v_profile_id;
    when 'servizi-consulenze' then select id into v_subprofile_id from public.profilo_servizi_consulenze where uuid_profilo = v_profile_id;
    when 'creators' then select id into v_subprofile_id from public.profilo_creator where uuid_profilo = v_profile_id;
  end case;
  v_exists := v_subprofile_id is not null;
  if not v_exists then
    select (select count(*) from public.profilo_giocatore where uuid_profilo = v_profile_id)
      + (select count(*) from public.profilo_squadra where uuid_profilo = v_profile_id)
      + (select count(*) from public.profilo_staff_sportivo where uuid_profilo = v_profile_id)
      + (select count(*) from public.profilo_arbitro where uuid_profilo = v_profile_id)
      + (select count(*) from public.profilo_torneo_evento where uuid_profilo = v_profile_id)
      + (select count(*) from public.profilo_campi_impianti where uuid_profilo = v_profile_id)
      + (select count(*) from public.profilo_servizi_consulenze where uuid_profilo = v_profile_id)
      + (select count(*) from public.profilo_creator where uuid_profilo = v_profile_id)
    into v_profile_count;
    if p_profile_type not in ('servizi-consulenze', 'creators')
      and v_profile_count
        - (select count(*) from public.profilo_servizi_consulenze where uuid_profilo = v_profile_id)
        - (select count(*) from public.profilo_creator where uuid_profilo = v_profile_id) >= 5 then raise exception using errcode = 'P0001', message = 'PROFILE_LIMIT_REACHED'; end if;
  end if;

  case p_profile_type
    when 'giocatore' then
      insert into public.profilo_giocatore (uuid_profilo, sport_principale, nome, cognome, anno_nascita, mese_nascita, giorno_nascita, disponibilita, presentazione, tipologie_sport, ruoli_sport, piede_principale, altezza, peso, storico_carriera, nascosto)
      values (v_profile_id, p_draft ->> 'sport_principale', p_draft ->> 'nome', p_draft ->> 'cognome', p_draft ->> 'anno_nascita', p_draft ->> 'mese_nascita', p_draft ->> 'giorno_nascita', p_draft ->> 'disponibilita', p_draft ->> 'presentazione', array(select jsonb_array_elements_text(coalesce(p_draft -> 'tipologie_sport', '[]'::jsonb))), p_draft -> 'ruoli_sport', p_draft ->> 'piede_principale', p_draft ->> 'altezza', p_draft ->> 'peso', p_draft -> 'storico_carriera', false)
      on conflict (uuid_profilo) do update set sport_principale = excluded.sport_principale, nome = excluded.nome, cognome = excluded.cognome, anno_nascita = excluded.anno_nascita, mese_nascita = excluded.mese_nascita, giorno_nascita = excluded.giorno_nascita, disponibilita = excluded.disponibilita, presentazione = excluded.presentazione, tipologie_sport = excluded.tipologie_sport, ruoli_sport = excluded.ruoli_sport, piede_principale = excluded.piede_principale, altezza = excluded.altezza, peso = excluded.peso, storico_carriera = excluded.storico_carriera returning id into v_subprofile_id;
    when 'squadra' then
      insert into public.profilo_squadra (uuid_profilo, sport_principale, nome_societa, tipologie_sport, sede_principale, presentazione, nascosto)
      values (v_profile_id, p_draft ->> 'sport_principale', p_draft ->> 'nome_societa', array(select jsonb_array_elements_text(coalesce(p_draft -> 'tipologie_sport', '[]'::jsonb))), p_draft ->> 'sede_principale', p_draft ->> 'presentazione', false)
      on conflict (uuid_profilo) do update set sport_principale = excluded.sport_principale, nome_societa = excluded.nome_societa, tipologie_sport = excluded.tipologie_sport, sede_principale = excluded.sede_principale, presentazione = excluded.presentazione returning id into v_subprofile_id;
    when 'staff-sportivo' then
      insert into public.profilo_staff_sportivo (uuid_profilo, sport_principale, nome, cognome, anno_nascita, mese_nascita, giorno_nascita, disponibilita, presentazione, figure_professionali, storico_esperienze, nascosto)
      values (v_profile_id, p_draft ->> 'sport_principale', p_draft ->> 'nome', p_draft ->> 'cognome', p_draft ->> 'anno_nascita', p_draft ->> 'mese_nascita', p_draft ->> 'giorno_nascita', p_draft ->> 'disponibilita', p_draft ->> 'presentazione', array(select jsonb_array_elements_text(coalesce(p_draft -> 'figure_professionali', '[]'::jsonb))), p_draft -> 'storico_esperienze', false)
      on conflict (uuid_profilo) do update set sport_principale = excluded.sport_principale, nome = excluded.nome, cognome = excluded.cognome, anno_nascita = excluded.anno_nascita, mese_nascita = excluded.mese_nascita, giorno_nascita = excluded.giorno_nascita, disponibilita = excluded.disponibilita, presentazione = excluded.presentazione, figure_professionali = excluded.figure_professionali, storico_esperienze = excluded.storico_esperienze returning id into v_subprofile_id;
    when 'arbitro' then
      insert into public.profilo_arbitro (uuid_profilo, sport_principale, nome, cognome, anno_nascita, mese_nascita, giorno_nascita, disponibilita, presentazione, storico_esperienze, nascosto)
      values (v_profile_id, p_draft ->> 'sport_principale', p_draft ->> 'nome', p_draft ->> 'cognome', p_draft ->> 'anno_nascita', p_draft ->> 'mese_nascita', p_draft ->> 'giorno_nascita', p_draft ->> 'disponibilita', p_draft ->> 'presentazione', p_draft -> 'storico_esperienze', false)
      on conflict (uuid_profilo) do update set sport_principale = excluded.sport_principale, nome = excluded.nome, cognome = excluded.cognome, anno_nascita = excluded.anno_nascita, mese_nascita = excluded.mese_nascita, giorno_nascita = excluded.giorno_nascita, disponibilita = excluded.disponibilita, presentazione = excluded.presentazione, storico_esperienze = excluded.storico_esperienze returning id into v_subprofile_id;
    when 'torneo-evento' then
      insert into public.profilo_torneo_evento (uuid_profilo, sport_principale, nome_organizzazione, tipologie_sport, sede_principale, presentazione, nascosto)
      values (v_profile_id, p_draft ->> 'sport_principale', p_draft ->> 'nome_organizzazione', array(select jsonb_array_elements_text(coalesce(p_draft -> 'tipologie_sport', '[]'::jsonb))), p_draft ->> 'sede_principale', p_draft ->> 'presentazione', false)
      on conflict (uuid_profilo) do update set sport_principale = excluded.sport_principale, nome_organizzazione = excluded.nome_organizzazione, tipologie_sport = excluded.tipologie_sport, sede_principale = public.profilo_torneo_evento.sede_principale, presentazione = excluded.presentazione returning id into v_subprofile_id;
    when 'campi-impianti-sportivi' then
      insert into public.profilo_campi_impianti (uuid_profilo, sport_principale, nome_organizzazione, tipologie_sport, sede_principale, presentazione, orari, costo_partenza, servizi_inclusi, info_aggiuntive, nascosto)
      values (v_profile_id, p_draft ->> 'sport_principale', p_draft ->> 'nome_organizzazione', array(select jsonb_array_elements_text(coalesce(p_draft -> 'tipologie_sport', '[]'::jsonb))), p_draft ->> 'sede_principale', p_draft ->> 'presentazione', p_draft -> 'orari', nullif(p_draft ->> 'costo_partenza', '')::numeric(10, 2), p_draft ->> 'servizi_inclusi', p_draft ->> 'info_aggiuntive', false)
      on conflict (uuid_profilo) do update set sport_principale = excluded.sport_principale, nome_organizzazione = excluded.nome_organizzazione, tipologie_sport = excluded.tipologie_sport, sede_principale = excluded.sede_principale, presentazione = excluded.presentazione, orari = excluded.orari, costo_partenza = excluded.costo_partenza, servizi_inclusi = excluded.servizi_inclusi, info_aggiuntive = excluded.info_aggiuntive returning id into v_subprofile_id;
    when 'servizi-consulenze' then
      insert into public.profilo_servizi_consulenze (uuid_profilo, sport_principale, nome, cognome, anno_nascita, mese_nascita, giorno_nascita, disponibilita, presentazione, figure_professionali, specializzazioni, presentazione_servizi, storico_esperienze, tipologie_sport, automunito, nascosto)
      values (v_profile_id, p_draft ->> 'sport_principale', p_draft ->> 'nome', p_draft ->> 'cognome', p_draft ->> 'anno_nascita', p_draft ->> 'mese_nascita', p_draft ->> 'giorno_nascita', p_draft ->> 'disponibilita', p_draft ->> 'presentazione', array(select jsonb_array_elements_text(coalesce(p_draft -> 'figure_professionali', '[]'::jsonb))), p_draft ->> 'specializzazioni', p_draft ->> 'presentazione_servizi', p_draft -> 'storico_esperienze', array(select jsonb_array_elements_text(coalesce(p_draft -> 'tipologie_sport', '[]'::jsonb))), p_draft ->> 'automunito', false)
      on conflict (uuid_profilo) do update set sport_principale = excluded.sport_principale, nome = excluded.nome, cognome = excluded.cognome, anno_nascita = excluded.anno_nascita, mese_nascita = excluded.mese_nascita, giorno_nascita = excluded.giorno_nascita, disponibilita = excluded.disponibilita, presentazione = excluded.presentazione, figure_professionali = excluded.figure_professionali, specializzazioni = excluded.specializzazioni, presentazione_servizi = excluded.presentazione_servizi, storico_esperienze = excluded.storico_esperienze, tipologie_sport = excluded.tipologie_sport, automunito = excluded.automunito returning id into v_subprofile_id;
    when 'creators' then
      insert into public.profilo_creator (uuid_profilo, sport_principale, nome_creator, tipologia_contenuti, presentazione, nascosto)
      values (v_profile_id, p_draft ->> 'sport_principale', p_draft ->> 'nome_creator', p_draft ->> 'tipologia_contenuti', p_draft ->> 'presentazione', false)
      on conflict (uuid_profilo) do update set sport_principale = excluded.sport_principale, nome_creator = excluded.nome_creator, tipologia_contenuti = excluded.tipologia_contenuti, presentazione = excluded.presentazione returning id into v_subprofile_id;
  end case;

  delete from public.localita_profilo where uuid_profilo = v_profile_id and sottoprofilo = p_profile_type;
  insert into public.localita_profilo (uuid_profilo, sottoprofilo, id_sottoprofilo, regione, citta)
  select v_profile_id, p_profile_type, v_subprofile_id, location.value ->> 'regione', location.value ->> 'citta' from jsonb_array_elements(p_locations) as location(value);
  update public.profilo set tipologia_principale = coalesce(tipologia_principale, p_profile_type), ultima_modifica_il = now(), ultima_modifica_da = p_user_id where uuid = v_profile_id;
  return jsonb_build_object('profileType', p_profile_type, 'subprofileId', v_subprofile_id, 'created', not v_exists);
end;
$$;


ALTER FUNCTION private.save_owned_subprofile_core_v1(p_user_id uuid, p_profile_type text, p_draft jsonb, p_locations jsonb) OWNER TO postgres;

-- FUNCTION: private.save_owned_subprofile_internal_v1(uuid, text, jsonb, jsonb)
CREATE FUNCTION private.save_owned_subprofile_internal_v1(p_user_id uuid, p_profile_type text, p_draft jsonb, p_locations jsonb) RETURNS jsonb
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare
  v_profile_id uuid;
  v_result jsonb;
  v_highlights_requested boolean := false;
begin
  v_result := private.save_owned_subprofile_core_v1(p_user_id, p_profile_type, p_draft, p_locations);

  select uuid into v_profile_id from public.profilo where uuid_utente = p_user_id;
  if v_profile_id is null then raise exception using errcode = 'P0001', message = 'PROFILE_NOT_FOUND'; end if;

  if p_profile_type = 'giocatore' then
    if p_draft ? 'richiede_caricamento_highlights'
      and pg_catalog.jsonb_typeof(p_draft -> 'richiede_caricamento_highlights') <> 'boolean' then
      raise exception using errcode = '22023', message = 'INVALID_PROFILE_PAYLOAD';
    end if;
    v_highlights_requested := coalesce((p_draft ->> 'richiede_caricamento_highlights')::boolean, false);
    perform private.save_player_highlights_for_profile_v1(v_profile_id, p_profile_type, p_draft);
    perform private.save_player_highlights_request_for_profile_v1(v_profile_id, p_profile_type, v_highlights_requested);
    perform private.save_player_step04_fields_v1(v_profile_id, p_draft);
  elsif p_profile_type = 'squadra' then
    perform private.save_team_step05_fields_v1(v_profile_id, p_draft);
  elsif p_profile_type = 'staff-sportivo' then
    perform private.save_staff_step10_fields_v1(v_profile_id, p_draft);
  elsif p_profile_type = 'arbitro' then
    perform private.save_profile_career_sections_v1(v_profile_id, p_profile_type, p_draft);
  elsif p_profile_type = 'campi-impianti-sportivi' then
    perform private.save_facility_step13_address_v1(v_profile_id, p_draft);
  end if;
  perform private.save_profile_business_fields_v1(v_profile_id, p_profile_type, p_draft);
  perform private.save_profile_name_anonymity_v1(v_profile_id, p_profile_type, p_draft);
  perform private.save_player_highlights_settings_v1(v_profile_id, p_profile_type, p_draft);
  if p_profile_type = 'servizi-consulenze' then
    perform private.assert_professional_profile_regions_v1(v_profile_id);
  end if;
  perform private.save_current_team_fields_v1(v_profile_id,p_profile_type,p_draft);
  return v_result;
end;
$$;


ALTER FUNCTION private.save_owned_subprofile_internal_v1(p_user_id uuid, p_profile_type text, p_draft jsonb, p_locations jsonb) OWNER TO postgres;

-- FUNCTION: private.save_player_categories_v2(uuid, text, jsonb)
CREATE FUNCTION private.save_player_categories_v2(p_internal_user_id uuid, p_profile_type text, p_draft jsonb) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
begin
  if p_profile_type <> 'giocatore' then
    return;
  end if;

  if not private.publish_text_array_is_valid(p_draft -> 'categorie_ricercate') then
    raise exception using errcode = '22023', message = 'INVALID_PROFILE_PAYLOAD';
  end if;

  update public.profilo_giocatore as player
  set categorie_ricercate = array(
    select pg_catalog.jsonb_array_elements_text(
      coalesce(p_draft -> 'categorie_ricercate', '[]'::jsonb)
    )
  )
  from public.profilo as owned_profile
  where owned_profile.uuid_utente = p_internal_user_id
    and player.uuid_profilo = owned_profile.uuid;

  if not found then
    raise exception using errcode = 'P0001', message = 'PROFILE_NOT_FOUND';
  end if;
end;
$$;


ALTER FUNCTION private.save_player_categories_v2(p_internal_user_id uuid, p_profile_type text, p_draft jsonb) OWNER TO postgres;

-- FUNCTION: private.save_player_highlights_for_profile_v1(uuid, text, jsonb)
CREATE FUNCTION private.save_player_highlights_for_profile_v1(p_profile_id uuid, p_profile_type text, p_draft jsonb) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $_$
declare
  v_link text;
begin
  if p_profile_type <> 'giocatore' then
    return;
  end if;

  if p_profile_id is null
    or p_draft is null
    or pg_catalog.jsonb_typeof(p_draft) <> 'object' then
    raise exception using errcode = '22023', message = 'INVALID_PROFILE_PAYLOAD';
  end if;

  if not p_draft ? 'video_highlights' then
    return;
  end if;

  if not exists (
    select 1
    from public.profilo_giocatore
    where uuid_profilo = p_profile_id
  ) then
    raise exception using errcode = 'P0001', message = 'PROFILE_NOT_FOUND';
  end if;

  v_link := nullif(pg_catalog.btrim(p_draft ->> 'video_highlights'), '');
  if v_link is not null and (
    pg_catalog.char_length(v_link) > 2048
    or v_link !~* '^https?://[^[:space:]]+$'
  ) then
    raise exception using errcode = '22023', message = 'INVALID_PROFILE_VIDEO_LINK';
  end if;

  if v_link is null then
    delete from public.media_profilo
    where uuid_profilo = p_profile_id
      and formato_media = 'video_highlights';
    return;
  end if;

  insert into public.media_profilo (
    uuid_profilo,
    formato_media,
    link_media
  ) values (
    p_profile_id,
    'video_highlights',
    v_link
  )
  on conflict (uuid_profilo)
    where formato_media = 'video_highlights'
  do update set link_media = excluded.link_media;
end;
$_$;


ALTER FUNCTION private.save_player_highlights_for_profile_v1(p_profile_id uuid, p_profile_type text, p_draft jsonb) OWNER TO postgres;

-- FUNCTION: private.save_player_highlights_request_for_profile_v1(uuid, text, boolean)
CREATE FUNCTION private.save_player_highlights_request_for_profile_v1(p_profile_id uuid, p_profile_type text, p_requested boolean) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
begin
  if p_profile_type <> 'giocatore' then
    if coalesce(p_requested, false) then
      raise exception using errcode = '22023', message = 'INVALID_PROFILE_PAYLOAD';
    end if;
    return;
  end if;
  if p_profile_id is null then
    raise exception using errcode = '22023', message = 'INVALID_PROFILE_PAYLOAD';
  end if;
  update public.profilo_giocatore
  set richiede_caricamento_highlights = coalesce(p_requested, false),
      highlights_privati = case when coalesce(p_requested, false) then false else highlights_privati end
  where uuid_profilo = p_profile_id;
  if not found then raise exception using errcode = 'P0001', message = 'PROFILE_NOT_FOUND'; end if;
  if coalesce(p_requested, false) then
    delete from public.media_profilo where uuid_profilo = p_profile_id and formato_media = 'video_highlights';
  end if;
end;
$$;


ALTER FUNCTION private.save_player_highlights_request_for_profile_v1(p_profile_id uuid, p_profile_type text, p_requested boolean) OWNER TO postgres;

-- FUNCTION: private.save_player_highlights_settings_v1(uuid, text, jsonb)
CREATE FUNCTION private.save_player_highlights_settings_v1(p_profile_id uuid, p_profile_type text, p_draft jsonb) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare v_private boolean; v_requested boolean;
begin
  if p_profile_type <> 'giocatore' then return; end if;
  if p_profile_id is null or p_draft is null
    or pg_catalog.jsonb_typeof(p_draft) is distinct from 'object'
    or (p_draft ? 'highlights_privati' and pg_catalog.jsonb_typeof(p_draft -> 'highlights_privati') is distinct from 'boolean')
    or (p_draft ? 'richiede_caricamento_highlights' and pg_catalog.jsonb_typeof(p_draft -> 'richiede_caricamento_highlights') is distinct from 'boolean') then
    raise exception using errcode = '22023', message = 'INVALID_PLAYER_HIGHLIGHTS_SETTINGS';
  end if;
  v_private := coalesce((p_draft ->> 'highlights_privati')::boolean, false);
  v_requested := coalesce((p_draft ->> 'richiede_caricamento_highlights')::boolean, false);
  if v_private and v_requested then
    raise exception using errcode = '22023', message = 'INVALID_PLAYER_HIGHLIGHTS_SETTINGS';
  end if;
  update public.profilo_giocatore
  set highlights_privati = v_private, richiede_caricamento_highlights = v_requested
  where uuid_profilo = p_profile_id;
  if not found then raise exception using errcode = 'P0001', message = 'PROFILE_NOT_FOUND'; end if;
  if v_private or v_requested then
    delete from public.media_profilo where uuid_profilo = p_profile_id and formato_media = 'video_highlights';
  end if;
end;
$$;


ALTER FUNCTION private.save_player_highlights_settings_v1(p_profile_id uuid, p_profile_type text, p_draft jsonb) OWNER TO postgres;

-- FUNCTION: private.save_player_step04_fields_v1(uuid, jsonb)
CREATE FUNCTION private.save_player_step04_fields_v1(p_profile_id uuid, p_draft jsonb) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $_$
declare
  v_availability text;
  v_category text;
begin
  if p_draft is null or pg_catalog.jsonb_typeof(p_draft) <> 'object' then
    raise exception using errcode = '22023', message = 'INVALID_PLAYER_PROFILE';
  end if;
  v_availability := p_draft ->> 'disponibilita';
  v_category := nullif(pg_catalog.btrim(p_draft ->> 'categoria_attuale'), '');
  if coalesce(p_draft ->> 'genere' not in ('Uomo', 'Donna'), true)
    or coalesce(p_draft ->> 'anno_nascita' !~ '^[0-9]{4}$', true)
    or coalesce(v_availability not in ('svincolato', 'sotto-contratto'), true)
    or (v_category is not null and pg_catalog.length(v_category) > 120)
    or (nullif(pg_catalog.btrim(p_draft ->> 'nazionalita'), '') is not null
      and p_draft ->> 'nazionalita' !~ '^[A-Z]{2}$') then
    raise exception using errcode = '22023', message = 'INVALID_PLAYER_PROFILE';
  end if;
  update public.profilo_giocatore
  set categoria_attuale = case when v_availability = 'svincolato' then null else v_category end,
      genere = p_draft ->> 'genere',
      nazionalita = nullif(pg_catalog.btrim(p_draft ->> 'nazionalita'), '')
  where uuid_profilo = p_profile_id;
  if not found then raise exception using errcode = 'P0001', message = 'PROFILE_NOT_FOUND'; end if;
end;
$_$;


ALTER FUNCTION private.save_player_step04_fields_v1(p_profile_id uuid, p_draft jsonb) OWNER TO postgres;

-- FUNCTION: private.save_profile_business_fields_v1(uuid, text, jsonb)
CREATE FUNCTION private.save_profile_business_fields_v1(p_profile_id uuid, p_profile_type text, p_draft jsonb) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
begin
  if p_profile_type not in ('servizi-consulenze', 'creators') then return; end if;
  if p_draft is null or pg_catalog.jsonb_typeof(p_draft) <> 'object'
    or (p_draft ? 'contatto_email' and pg_catalog.jsonb_typeof(p_draft -> 'contatto_email') not in ('string', 'null'))
    or (p_profile_type = 'servizi-consulenze' and (
      (p_draft ? 'contatto_telefono' and pg_catalog.jsonb_typeof(p_draft -> 'contatto_telefono') not in ('string', 'null'))
      or (p_draft ? 'sede_professionista' and pg_catalog.jsonb_typeof(p_draft -> 'sede_professionista') not in ('string', 'null'))
      or pg_catalog.char_length(coalesce(p_draft ->> 'sede_professionista', '')) > 160
      or not private.publish_text_is_valid(p_draft ->> 'nome', true, 160)
    )) then
    raise exception using errcode = '22023', message = 'INVALID_PROFILE_PAYLOAD';
  end if;
  if p_profile_type = 'servizi-consulenze' then
    update public.profilo_servizi_consulenze
    set nome = nullif(pg_catalog.btrim(p_draft ->> 'nome'), ''), cognome = null,
        anno_nascita = null, mese_nascita = null, giorno_nascita = null, automunito = null,
        figure_professionali = '{}'::text[], lista_esperienze = '[]'::jsonb,
        qualifiche_licenze = '[]'::jsonb, storico_esperienze = '[]'::jsonb,
        sede_professionista = nullif(pg_catalog.btrim(p_draft ->> 'sede_professionista'), ''),
        contatto_email = pg_catalog.lower(nullif(pg_catalog.btrim(p_draft ->> 'contatto_email'), '')),
        contatto_telefono = nullif(pg_catalog.btrim(p_draft ->> 'contatto_telefono'), '')
    where uuid_profilo = p_profile_id;
  else
    update public.profilo_creator
    set contatto_email = pg_catalog.lower(nullif(pg_catalog.btrim(p_draft ->> 'contatto_email'), ''))
    where uuid_profilo = p_profile_id;
  end if;
  if not found then raise exception using errcode = 'P0001', message = 'PROFILE_NOT_FOUND'; end if;
  perform private.assert_updated_profile_fields_v1(p_profile_id, p_profile_type);
end;
$$;


ALTER FUNCTION private.save_profile_business_fields_v1(p_profile_id uuid, p_profile_type text, p_draft jsonb) OWNER TO postgres;

-- FUNCTION: private.save_profile_career_sections_v1(uuid, text, jsonb)
CREATE FUNCTION private.save_profile_career_sections_v1(p_profile_id uuid, p_profile_type text, p_draft jsonb) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
begin
  if p_profile_type not in ('arbitro', 'servizi-consulenze')
    or p_draft is null
    or pg_catalog.jsonb_typeof(p_draft) <> 'object'
    or pg_catalog.jsonb_typeof(p_draft -> 'lista_esperienze') <> 'array'
    or pg_catalog.jsonb_typeof(p_draft -> 'qualifiche_licenze') <> 'array'
    or pg_catalog.jsonb_array_length(p_draft -> 'lista_esperienze') > 30
    or pg_catalog.jsonb_array_length(p_draft -> 'qualifiche_licenze') > 30
    or exists (
      select 1
      from pg_catalog.jsonb_array_elements(p_draft -> 'qualifiche_licenze') as qualification(item)
      where pg_catalog.jsonb_typeof(qualification.item) <> 'object'
        or qualification.item ->> 'stato' not in ('in-corso', 'conseguito')
        or qualification.item ->> 'stato' is null
    ) then
    raise exception using errcode = '22023', message = 'INVALID_PROFILE_QUALIFICATIONS';
  end if;

  if p_profile_type = 'arbitro' then
    if nullif(pg_catalog.btrim(p_draft ->> 'disponibilita'), '') = 'sotto-contratto' then
      raise exception using errcode = '22023', message = 'INVALID_REFEREE_AVAILABILITY';
    end if;
    update public.profilo_arbitro set tipologie_sport = array(select pg_catalog.jsonb_array_elements_text(coalesce(p_draft -> 'tipologie_sport', '[]'::jsonb))), lista_esperienze = p_draft -> 'lista_esperienze',
        qualifiche_licenze = p_draft -> 'qualifiche_licenze',
        storico_esperienze = '[]'::jsonb
    where uuid_profilo = p_profile_id;
  else
    update public.profilo_servizi_consulenze
    set lista_esperienze = private.referee_experiences_v1(p_draft -> 'lista_esperienze'),
        qualifiche_licenze = p_draft -> 'qualifiche_licenze',
        storico_esperienze = '[]'::jsonb
    where uuid_profilo = p_profile_id;
  end if;
  if not found then raise exception using errcode = 'P0001', message = 'PROFILE_NOT_FOUND'; end if;
end;
$$;


ALTER FUNCTION private.save_profile_career_sections_v1(p_profile_id uuid, p_profile_type text, p_draft jsonb) OWNER TO postgres;

-- FUNCTION: private.save_profile_name_anonymity_v1(uuid, text, jsonb)
CREATE FUNCTION private.save_profile_name_anonymity_v1(p_profile_id uuid, p_profile_type text, p_draft jsonb) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare v_enabled boolean;
begin
  if p_profile_type not in ('giocatore', 'squadra', 'staff-sportivo', 'arbitro') then return; end if;
  if p_draft is null or pg_catalog.jsonb_typeof(p_draft) is distinct from 'object'
    or (p_draft ? 'nominativo_anonimo' and pg_catalog.jsonb_typeof(p_draft -> 'nominativo_anonimo') is distinct from 'boolean') then
    raise exception using errcode = '22023', message = 'INVALID_PROFILE_NAME_ANONYMITY';
  end if;
  v_enabled := coalesce((p_draft ->> 'nominativo_anonimo')::boolean, false);
  case p_profile_type
    when 'giocatore' then update public.profilo_giocatore set nominativo_anonimo = v_enabled where uuid_profilo = p_profile_id;
    when 'squadra' then update public.profilo_squadra set nominativo_anonimo = v_enabled where uuid_profilo = p_profile_id;
    when 'staff-sportivo' then update public.profilo_staff_sportivo set nominativo_anonimo = v_enabled, storico_esperienze = '[]'::jsonb where uuid_profilo = p_profile_id;
    when 'arbitro' then update public.profilo_arbitro set nominativo_anonimo = v_enabled where uuid_profilo = p_profile_id;
  end case;
  if not found then raise exception using errcode = 'P0001', message = 'PROFILE_NOT_FOUND'; end if;
end;
$$;


ALTER FUNCTION private.save_profile_name_anonymity_v1(p_profile_id uuid, p_profile_type text, p_draft jsonb) OWNER TO postgres;

-- FUNCTION: private.save_staff_step10_fields_v1(uuid, jsonb)
CREATE FUNCTION private.save_staff_step10_fields_v1(p_profile_id uuid, p_draft jsonb) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
begin
  if p_draft is null or pg_catalog.jsonb_typeof(p_draft) <> 'object'
    or pg_catalog.jsonb_typeof(p_draft -> 'disponibile_remoto') <> 'boolean'
    or pg_catalog.jsonb_typeof(p_draft -> 'lista_esperienze') <> 'array'
    or pg_catalog.jsonb_typeof(p_draft -> 'qualifiche_licenze') <> 'array'
    or pg_catalog.jsonb_array_length(p_draft -> 'lista_esperienze') > 30
    or pg_catalog.jsonb_array_length(p_draft -> 'qualifiche_licenze') > 30
    or exists (
      select 1 from pg_catalog.jsonb_array_elements(p_draft -> 'qualifiche_licenze') as qualification(item)
      where pg_catalog.jsonb_typeof(qualification.item) <> 'object'
        or qualification.item ->> 'stato' not in ('in-corso', 'conseguito')
        or qualification.item ->> 'stato' is null
    ) then
    raise exception using errcode = '22023', message = 'INVALID_STAFF_QUALIFICATIONS';
  end if;

  update public.profilo_staff_sportivo
  set disponibile_remoto = (p_draft ->> 'disponibile_remoto')::boolean,
      lista_esperienze = p_draft -> 'lista_esperienze',
      qualifiche_licenze = p_draft -> 'qualifiche_licenze', tipologie_sport = array(select pg_catalog.jsonb_array_elements_text(coalesce(p_draft -> 'tipologie_sport', '[]'::jsonb)))
  where uuid_profilo = p_profile_id;
  if not found then
    raise exception using errcode = 'P0001', message = 'PROFILE_NOT_FOUND';
  end if;
end;
$$;


ALTER FUNCTION private.save_staff_step10_fields_v1(p_profile_id uuid, p_draft jsonb) OWNER TO postgres;

-- FUNCTION: private.save_team_player_year_range_step06_v1(uuid, jsonb)
CREATE FUNCTION private.save_team_player_year_range_step06_v1(p_submission_id uuid, p_detail jsonb) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $_$
declare
  v_from text;
  v_to text;
begin
  if p_detail is null or pg_catalog.jsonb_typeof(p_detail) <> 'object' then
    raise exception using errcode = '22023', message = 'INVALID_TEAM_PLAYER_YEARS';
  end if;

  -- Older clients leave the historical array to the core writer.
  if not (p_detail ? 'annata_da' or p_detail ? 'annata_a') then
    return;
  end if;

  if not (p_detail ? 'annata_da' and p_detail ? 'annata_a')
    or pg_catalog.jsonb_typeof(p_detail -> 'annata_da') not in ('string', 'null')
    or pg_catalog.jsonb_typeof(p_detail -> 'annata_a') not in ('string', 'null')
    or coalesce(p_detail -> 'annate_ricercate', '[]'::jsonb) <> '[]'::jsonb then
    raise exception using errcode = '22023', message = 'INVALID_TEAM_PLAYER_YEARS';
  end if;

  v_from := nullif(pg_catalog.btrim(p_detail ->> 'annata_da'), '');
  v_to := nullif(pg_catalog.btrim(p_detail ->> 'annata_a'), '');
  if (v_from is null) <> (v_to is null)
    or (v_from is not null and (
      v_from !~ '^[0-9]{4}$'
      or v_to !~ '^[0-9]{4}$'
      or v_from::integer < 1900
      or v_to::integer > extract(year from current_date)
      or v_from::integer > v_to::integer
    )) then
    raise exception using errcode = '22023', message = 'INVALID_TEAM_PLAYER_YEARS';
  end if;

  update public.annuncio_squadra_cerca_giocatore as detail
  set annata_da = v_from::smallint,
      annata_a = v_to::smallint
  from private.announcement_submission as submission
  where submission.submission_id = p_submission_id
    and detail.uuid_annuncio = submission.announcement_id;
  if not found then
    raise exception using errcode = 'P0001', message = 'ANNOUNCEMENT_NOT_FOUND';
  end if;
end;
$_$;


ALTER FUNCTION private.save_team_player_year_range_step06_v1(p_submission_id uuid, p_detail jsonb) OWNER TO postgres;

-- FUNCTION: private.save_team_staff_search_step07_v1(uuid, jsonb)
CREATE FUNCTION private.save_team_staff_search_step07_v1(p_submission_id uuid, p_detail jsonb) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare
  v_figures text[];
  v_season text;
begin
  if p_detail is null or pg_catalog.jsonb_typeof(p_detail) <> 'object' then
    raise exception using errcode = '22023', message = 'INVALID_TEAM_STAFF_SEARCH';
  end if;

  -- Existing callers may still send the historical text/date payload.
  if not (p_detail ? 'figure_ricercate') then
    return;
  end if;

  if pg_catalog.jsonb_typeof(p_detail -> 'figure_ricercate') <> 'array'
    or pg_catalog.jsonb_array_length(p_detail -> 'figure_ricercate') not between 1 and 32
    or (p_detail ? 'periodo_dal')
    or (p_detail ? 'periodo_al')
    or pg_catalog.jsonb_typeof(coalesce(p_detail -> 'stagione', 'null'::jsonb)) not in ('string', 'null') then
    raise exception using errcode = '22023', message = 'INVALID_TEAM_STAFF_SEARCH';
  end if;

  select pg_catalog.array_agg(figure.value order by figure.ordinality)
  into v_figures
  from pg_catalog.jsonb_array_elements_text(p_detail -> 'figure_ricercate')
    with ordinality as figure(value, ordinality);

  v_season := nullif(pg_catalog.btrim(p_detail ->> 'stagione'), '');
  if pg_catalog.cardinality(v_figures) = 0
    or exists (
      select 1 from pg_catalog.unnest(v_figures) as figure(value)
      where figure.value is null or pg_catalog.btrim(figure.value) = '' or pg_catalog.char_length(figure.value) > 120
    )
    or pg_catalog.cardinality(v_figures) <> (
      select count(distinct figure.value) from pg_catalog.unnest(v_figures) as figure(value)
    )
    or p_detail ->> 'figura_ricercata' is distinct from v_figures[1]
    or pg_catalog.char_length(v_season) > 80 then
    raise exception using errcode = '22023', message = 'INVALID_TEAM_STAFF_SEARCH';
  end if;

  update public.annuncio_squadra_cerca_staff as detail
  set figure_ricercate = v_figures,
      stagione = v_season
  from private.announcement_submission as submission
  where submission.submission_id = p_submission_id
    and detail.uuid_annuncio = submission.announcement_id;
  if not found then
    raise exception using errcode = 'P0001', message = 'ANNOUNCEMENT_NOT_FOUND';
  end if;
end;
$$;


ALTER FUNCTION private.save_team_staff_search_step07_v1(p_submission_id uuid, p_detail jsonb) OWNER TO postgres;

-- FUNCTION: private.save_team_step05_fields_v1(uuid, jsonb)
CREATE FUNCTION private.save_team_step05_fields_v1(p_profile_id uuid, p_draft jsonb) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
begin
  if p_draft is null or pg_catalog.jsonb_typeof(p_draft) <> 'object'
    or pg_catalog.jsonb_typeof(p_draft -> 'tipologie_sport') is distinct from 'array' then
    raise exception using errcode = '22023', message = 'INVALID_TEAM_PROFILE';
  end if;
  if pg_catalog.jsonb_array_length(p_draft -> 'tipologie_sport') <> 1
    or nullif(pg_catalog.btrim(p_draft -> 'tipologie_sport' ->> 0), '') is null
    or not private.team_category_is_valid_v1(p_draft ->> 'categoria_attuale') then
    raise exception using errcode = '22023', message = 'TEAM_FIRST_TEAM_CATEGORY_REQUIRED';
  end if;
  update public.profilo_squadra set categoria_attuale = p_draft ->> 'categoria_attuale' where uuid_profilo = p_profile_id;
  if not found then raise exception using errcode = 'P0001', message = 'PROFILE_NOT_FOUND'; end if;
end;
$$;


ALTER FUNCTION private.save_team_step05_fields_v1(p_profile_id uuid, p_draft jsonb) OWNER TO postgres;

-- FUNCTION: private.set_owned_primary_subprofile_internal_v1(uuid, text)
CREATE FUNCTION private.set_owned_primary_subprofile_internal_v1(p_user_id uuid, p_profile_type text) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare
  v_profile_id uuid;
  v_exists boolean;
begin
  if p_user_id is null then
    raise exception using errcode = '22023', message = 'AUTH_REQUIRED';
  end if;

  if p_profile_type not in (
    'giocatore', 'squadra', 'staff-sportivo', 'arbitro',
    'torneo-evento', 'campi-impianti-sportivi',
    'servizi-consulenze', 'creators'
  ) then
    raise exception using errcode = '22023', message = 'UNSUPPORTED_PROFILE_TYPE';
  end if;

  select profilo.uuid
  into v_profile_id
  from public.profilo
  where profilo.uuid_utente = p_user_id
  for update;

  if v_profile_id is null then
    raise exception using errcode = 'P0001', message = 'BASE_PROFILE_NOT_FOUND';
  end if;

  v_exists := case p_profile_type
    when 'giocatore' then exists(select 1 from public.profilo_giocatore where uuid_profilo = v_profile_id)
    when 'squadra' then exists(select 1 from public.profilo_squadra where uuid_profilo = v_profile_id)
    when 'staff-sportivo' then exists(select 1 from public.profilo_staff_sportivo where uuid_profilo = v_profile_id)
    when 'arbitro' then exists(select 1 from public.profilo_arbitro where uuid_profilo = v_profile_id)
    when 'torneo-evento' then exists(select 1 from public.profilo_torneo_evento where uuid_profilo = v_profile_id)
    when 'campi-impianti-sportivi' then exists(select 1 from public.profilo_campi_impianti where uuid_profilo = v_profile_id)
    when 'servizi-consulenze' then exists(select 1 from public.profilo_servizi_consulenze where uuid_profilo = v_profile_id)
    when 'creators' then exists(select 1 from public.profilo_creator where uuid_profilo = v_profile_id)
  end;

  if not v_exists then
    raise exception using errcode = 'P0001', message = 'PROFILE_NOT_FOUND';
  end if;

  update public.profilo
  set
    tipologia_principale = p_profile_type,
    ultima_modifica_il = now(),
    ultima_modifica_da = p_user_id
  where uuid = v_profile_id;
end;
$$;


ALTER FUNCTION private.set_owned_primary_subprofile_internal_v1(p_user_id uuid, p_profile_type text) OWNER TO postgres;

-- FUNCTION: private.snapshot_referee_career_sections_v1(uuid, uuid)
CREATE FUNCTION private.snapshot_referee_career_sections_v1(p_submission_id uuid, p_profile_id uuid) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
begin
  update public.annuncio_arbitro as target
  set lista_esperienze = referee.lista_esperienze,
      qualifiche_licenze = referee.qualifiche_licenze,
      disponibilita_occupazione = referee.disponibilita
  from private.announcement_submission as submission,
       public.annuncio as announcement,
       public.profilo_arbitro as referee
  where submission.submission_id = p_submission_id
    and announcement.uuid = submission.announcement_id
    and target.uuid_annuncio = announcement.uuid
    and announcement.autore_annuncio = p_profile_id
    and referee.uuid_profilo = p_profile_id;
  if not found then raise exception using errcode = 'P0001', message = 'REFEREE_ANNOUNCEMENT_NOT_FOUND'; end if;
end;
$$;


ALTER FUNCTION private.snapshot_referee_career_sections_v1(p_submission_id uuid, p_profile_id uuid) OWNER TO postgres;

-- FUNCTION: private.snapshot_staff_step10_v1(uuid, uuid)
CREATE FUNCTION private.snapshot_staff_step10_v1(p_submission_id uuid, p_profile_id uuid) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
begin
  update public.annuncio_staff_sportivo as target
  set disponibile_remoto = staff.disponibile_remoto,
      lista_esperienze = staff.lista_esperienze,
      qualifiche_licenze = staff.qualifiche_licenze
  from private.announcement_submission as submission,
       public.annuncio as announcement,
       public.profilo_staff_sportivo as staff
  where submission.submission_id = p_submission_id
    and announcement.uuid = submission.announcement_id
    and target.uuid_annuncio = announcement.uuid
    and announcement.autore_annuncio = p_profile_id
    and staff.uuid_profilo = p_profile_id;
end;
$$;


ALTER FUNCTION private.snapshot_staff_step10_v1(p_submission_id uuid, p_profile_id uuid) OWNER TO postgres;

-- FUNCTION: private.staff_step11_detail_is_valid(jsonb)
CREATE FUNCTION private.staff_step11_detail_is_valid(p_detail jsonb) RETURNS boolean
    LANGUAGE plpgsql IMMUTABLE
    SET search_path TO ''
    AS $$
begin
  if pg_catalog.jsonb_typeof(p_detail) is distinct from 'object'
    or pg_catalog.jsonb_typeof(p_detail -> 'categorie_ricercate') is distinct from 'array' then
    return false;
  end if;
  if pg_catalog.jsonb_array_length(p_detail -> 'categorie_ricercate') > 32
    or coalesce(p_detail ->> 'disponibilita_spostamento', '') not in ('', 'Si', 'No', 'Da valutare') then
    return false;
  end if;
  if (p_detail -> 'categorie_ricercate') ? 'Qualsiasi'
    and pg_catalog.jsonb_array_length(p_detail -> 'categorie_ricercate') <> 1 then
    return false;
  end if;
  return not exists (
    select 1 from pg_catalog.jsonb_array_elements(p_detail -> 'categorie_ricercate') as chosen(value)
    where pg_catalog.jsonb_typeof(chosen.value) <> 'string'
      or chosen.value #>> '{}' <> all (array[
        'Prime squadre',
        'Settore giovanile',
        'Qualsiasi',
        'Calcio a 11 maschile::Settore giovanile',
        'Calcio a 11 maschile::Prime squadre',
        'Calcio a 11 maschile::Qualsiasi categoria',
        'Calcio a 11 maschile::Serie C',
        'Calcio a 11 maschile::Serie D',
        'Calcio a 11 maschile::Eccellenza',
        'Calcio a 11 maschile::Promozione',
        'Calcio a 11 maschile::Prima Categoria',
        'Calcio a 11 maschile::Seconda Categoria',
        'Calcio a 11 maschile::Terza Categoria',
        'Calcio a 11 maschile::FIGC-LND — Amatori',
        'Calcio a 11 maschile::CSI — Open Eccellenza',
        'Calcio a 11 maschile::CSI — Open A',
        'Calcio a 11 maschile::CSI — Open B',
        'Calcio a 11 maschile::CSI — Master',
        'Calcio a 11 maschile::UISP — Serie A1',
        'Calcio a 11 maschile::UISP — Serie A2',
        'Calcio a 11 maschile::Altra categoria',
        'Calcio a 8 maschile::Settore giovanile',
        'Calcio a 8 maschile::Prime squadre',
        'Calcio a 8 maschile::Qualsiasi categoria',
        'Calcio a 8 maschile::Lega Calcio a 8 — Serie A',
        'Calcio a 8 maschile::Lega Calcio a 8 — Serie A2',
        'Calcio a 8 maschile::Lega Calcio a 8 — Serie B',
        'Calcio a 8 maschile::UISP',
        'Calcio a 8 maschile::AICS',
        'Calcio a 8 maschile::ASI',
        'Calcio a 8 maschile::Altra categoria',
        'Calcio a 7 maschile::Settore giovanile',
        'Calcio a 7 maschile::Prime squadre',
        'Calcio a 7 maschile::Qualsiasi categoria',
        'Calcio a 7 maschile::FIGC-LND — Amatori',
        'Calcio a 7 maschile::CSI — Open / Amatori',
        'Calcio a 7 maschile::CSI — Open Eccellenza',
        'Calcio a 7 maschile::CSI — Open A',
        'Calcio a 7 maschile::CSI — Open B',
        'Calcio a 7 maschile::CSI — Open C',
        'Calcio a 7 maschile::CSI — Open Serie A',
        'Calcio a 7 maschile::CSI — Open Serie B',
        'Calcio a 7 maschile::CSI — Open Serie C',
        'Calcio a 7 maschile::CSI — Open Golden League',
        'Calcio a 7 maschile::CSI — Open Silver League',
        'Calcio a 7 maschile::CSI — Open Bronze League',
        'Calcio a 7 maschile::CSI — Master Senior',
        'Calcio a 7 maschile::Altra categoria',
        'Calcio a 5 maschile::Settore giovanile',
        'Calcio a 5 maschile::Prime squadre',
        'Calcio a 5 maschile::Qualsiasi categoria',
        'Calcio a 5 maschile::FIGC-LND — Serie A',
        'Calcio a 5 maschile::FIGC-LND — Serie A2 Élite',
        'Calcio a 5 maschile::FIGC-LND — Serie A2',
        'Calcio a 5 maschile::FIGC-LND — Serie B',
        'Calcio a 5 maschile::FIGC-LND — Serie C1',
        'Calcio a 5 maschile::FIGC-LND — Serie C2',
        'Calcio a 5 maschile::FIGC-LND — Serie C regionale',
        'Calcio a 5 maschile::FIGC-LND — Serie D',
        'Calcio a 5 maschile::CSI — Open',
        'Calcio a 5 maschile::Altra categoria',
        'Calcio a 11 femminile::Settore giovanile',
        'Calcio a 11 femminile::Prime squadre',
        'Calcio a 11 femminile::Qualsiasi categoria',
        'Calcio a 11 femminile::FIGC — Serie A Women',
        'Calcio a 11 femminile::FIGC — Serie B',
        'Calcio a 11 femminile::FIGC-LND — Serie C',
        'Calcio a 11 femminile::FIGC-LND — Eccellenza',
        'Calcio a 11 femminile::FIGC-LND — Promozione',
        'Calcio a 11 femminile::Altra categoria',
        'Calcio a 8 femminile::Settore giovanile',
        'Calcio a 8 femminile::Prime squadre',
        'Calcio a 8 femminile::Qualsiasi categoria',
        'Calcio a 8 femminile::UISP — Top League',
        'Calcio a 8 femminile::UISP — Fun League',
        'Calcio a 8 femminile::UISP',
        'Calcio a 8 femminile::Altra categoria',
        'Calcio a 7 femminile::Settore giovanile',
        'Calcio a 7 femminile::Prime squadre',
        'Calcio a 7 femminile::Qualsiasi categoria',
        'Calcio a 7 femminile::CSI — Open',
        'Calcio a 7 femminile::CSI — Open Eccellenza',
        'Calcio a 7 femminile::CSI — Open A',
        'Calcio a 7 femminile::CSI — Open B',
        'Calcio a 7 femminile::Altra categoria',
        'Calcio a 5 femminile::Settore giovanile',
        'Calcio a 5 femminile::Prime squadre',
        'Calcio a 5 femminile::Qualsiasi categoria',
        'Calcio a 5 femminile::FIGC-LND — Serie A',
        'Calcio a 5 femminile::FIGC-LND — Serie B',
        'Calcio a 5 femminile::FIGC-LND — Serie C / Campionato regionale',
        'Calcio a 5 femminile::FIGC-LND — Serie D',
        'Calcio a 5 femminile::Altra categoria'
      ]::text[])
  );
end;
$$;


ALTER FUNCTION private.staff_step11_detail_is_valid(p_detail jsonb) OWNER TO postgres;

-- FUNCTION: private.stamp_announcement_profile_hold_v1()
CREATE FUNCTION private.stamp_announcement_profile_hold_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare held boolean; begin
  select admin_hidden into held from public.profile_type_state
    where profile_id=new.autore_annuncio and profile_type=private.profile_type_for_announcement_v1(new.tipologia_annuncio) for share;
  new.profile_admin_hidden:=coalesce(held,false);
  return new;
end $$;


ALTER FUNCTION private.stamp_announcement_profile_hold_v1() OWNER TO postgres;

-- FUNCTION: private.stamp_annuncio_visibility_update()
CREATE FUNCTION private.stamp_annuncio_visibility_update() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare
  auth_id uuid;
  internal_id uuid;
begin
  if new.nascosto is distinct from old.nascosto then
    auth_id := (select auth.uid());
    if auth_id is not null then
      select u.utente_uuid into internal_id
      from public.utente u where u.auth_user_uuid = auth_id;
      if internal_id is null then
        raise exception using errcode = '42501', message = 'AUTH_USER_NOT_PROVISIONED';
      end if;
      new.ultima_modifica_da := internal_id;
    end if;
    -- Technical writers without an Auth identity retain their explicit actor.
    new.ultima_modifica_il := now();
  end if;
  return new;
end;
$$;


ALTER FUNCTION private.stamp_annuncio_visibility_update() OWNER TO postgres;

-- FUNCTION: private.sync_current_team_dependents_v1()
CREATE FUNCTION private.sync_current_team_dependents_v1() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare v_name text; v_hidden boolean;
begin
  if tg_table_name='profilo_squadra' then
    if tg_op='DELETE' then
      update public.profilo_giocatore set squadra_attuale_id=null, squadra_attuale_profilo_id=null where squadra_attuale_id=old.id;
      return old;
    end if;
    v_name:=private.public_profile_name_v1('squadra',new.nominativo_anonimo,new.nome_societa);
    v_hidden:=new.nascosto;
    update public.profilo_giocatore set squadra_attuale_nome=v_name,
      squadra_attuale_categoria=new.categoria_attuale, categoria_attuale=new.categoria_attuale,
      squadra_attuale_torneo=new.torneo_attuale_nome,
      squadra_attuale_id=case when v_hidden then null else new.id end,
      squadra_attuale_profilo_id=case when v_hidden then null else new.uuid_profilo end
      where squadra_attuale_id=old.id;
  else
    if tg_op='DELETE' then
      update public.profilo_squadra set torneo_attuale_id=null where torneo_attuale_id=old.id;
      return old;
    end if;
    update public.profilo_squadra set torneo_attuale_nome=new.nome_organizzazione,
      torneo_attuale_id=case when new.nascosto then null else new.id end where torneo_attuale_id=old.id;
  end if;
  return new;
end;
$$;


ALTER FUNCTION private.sync_current_team_dependents_v1() OWNER TO postgres;

-- FUNCTION: private.sync_legacy_distribution_v1()
CREATE FUNCTION private.sync_legacy_distribution_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$ begin
  if new.message_text='' and new.message_url is null then return new; end if;
  if exists(select 1 from private.distribution_record_v1 where legacy_id=new.announcement_id and channel_id is not null) then raise exception 'DISTRIBUTION_RELOAD_REQUIRED' using errcode='22023'; end if;
  insert into private.distribution_record_v1(publication_key,announcement_id,legacy_id,title,message_text,message_url,template_version,confirmed,posted_at,updated_by,updated_at)
  select private.distribution_key_v1(new.announcement_id),new.announcement_id,new.announcement_id,coalesce(a.titolo_annuncio,''),new.message_text,new.message_url,new.template_version,new.message_url is not null,
    case when new.message_url is not null then new.updated_at end,new.updated_by,coalesce(new.updated_at,now()) from public.annuncio a where a.uuid=new.announcement_id
  on conflict(legacy_id) do update set message_text=excluded.message_text,message_url=excluded.message_url,template_version=excluded.template_version,confirmed=excluded.confirmed,posted_at=excluded.posted_at,updated_by=excluded.updated_by,updated_at=excluded.updated_at,version=distribution_record_v1.version+1;
  insert into private.distribution_revision_v1(record_id,version,snapshot) select id,version,to_jsonb(r) from private.distribution_record_v1 r where legacy_id=new.announcement_id;
  return new;
end $$;


ALTER FUNCTION private.sync_legacy_distribution_v1() OWNER TO postgres;

-- FUNCTION: private.sync_profile_social_links_v1(uuid, text, jsonb)
CREATE FUNCTION private.sync_profile_social_links_v1(p_profile_id uuid, p_profile_type text, p_social_links jsonb) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $_$
declare
  v_subprofile_id bigint;
  v_platform text;
  v_link text;
begin
  if p_profile_id is null or p_profile_type not in (
    'giocatore', 'squadra', 'staff-sportivo', 'servizi-consulenze',
    'arbitro', 'creators', 'torneo-evento', 'campi-impianti-sportivi'
  ) then
    raise exception using errcode = '22023', message = 'INVALID_PROFILE_PAYLOAD';
  end if;
  if p_social_links is null then p_social_links := '{}'::jsonb; end if;
  if pg_catalog.jsonb_typeof(p_social_links) <> 'object' or exists (
    select 1 from pg_catalog.jsonb_object_keys(p_social_links) as link_key(name)
    where link_key.name not in ('website', 'instagram', 'facebook', 'youtube', 'linkedin')
  ) then
    raise exception using errcode = '22023', message = 'INVALID_PROFILE_SOCIAL_LINKS';
  end if;

  perform 1 from public.profilo where uuid = p_profile_id for update;
  if not found then raise exception using errcode = 'P0001', message = 'PROFILE_NOT_FOUND'; end if;
  case p_profile_type
    when 'giocatore' then select id into v_subprofile_id from public.profilo_giocatore where uuid_profilo = p_profile_id;
    when 'squadra' then select id into v_subprofile_id from public.profilo_squadra where uuid_profilo = p_profile_id;
    when 'staff-sportivo' then select id into v_subprofile_id from public.profilo_staff_sportivo where uuid_profilo = p_profile_id;
    when 'servizi-consulenze' then select id into v_subprofile_id from public.profilo_servizi_consulenze where uuid_profilo = p_profile_id;
    when 'arbitro' then select id into v_subprofile_id from public.profilo_arbitro where uuid_profilo = p_profile_id;
    when 'creators' then select id into v_subprofile_id from public.profilo_creator where uuid_profilo = p_profile_id;
    when 'torneo-evento' then select id into v_subprofile_id from public.profilo_torneo_evento where uuid_profilo = p_profile_id;
    when 'campi-impianti-sportivi' then select id into v_subprofile_id from public.profilo_campi_impianti where uuid_profilo = p_profile_id;
  end case;
  if v_subprofile_id is null then raise exception using errcode = 'P0001', message = 'PROFILE_NOT_FOUND'; end if;

  delete from public.link_social_profilo
  where uuid_profilo = p_profile_id and sottoprofilo = p_profile_type
    and piattaforma in ('website', 'instagram', 'facebook', 'youtube', 'linkedin');
  foreach v_platform in array array['website', 'instagram', 'facebook', 'youtube', 'linkedin'] loop
    if p_social_links ? v_platform and pg_catalog.jsonb_typeof(p_social_links -> v_platform) not in ('string', 'null') then
      raise exception using errcode = '22023', message = 'INVALID_PROFILE_SOCIAL_LINKS';
    end if;
    v_link := nullif(pg_catalog.btrim(p_social_links ->> v_platform), '');
    if v_link is not null and (pg_catalog.char_length(v_link) > 2048 or v_link !~* '^https?://[^[:space:]]+$') then
      raise exception using errcode = '22023', message = 'INVALID_PROFILE_SOCIAL_LINKS';
    end if;
    if v_link is not null then
      insert into public.link_social_profilo (uuid_profilo, id_sottoprofilo, sottoprofilo, piattaforma, sublink)
      values (p_profile_id, v_subprofile_id, p_profile_type, v_platform, v_link);
    end if;
  end loop;
end;
$_$;


ALTER FUNCTION private.sync_profile_social_links_v1(p_profile_id uuid, p_profile_type text, p_social_links jsonb) OWNER TO postgres;

-- FUNCTION: private.sync_profile_type_state_v1()
CREATE FUNCTION private.sync_profile_type_state_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare pid uuid:=case when tg_op='DELETE' then old.uuid_profilo else new.uuid_profilo end;
begin
  if tg_op='INSERT' then
    insert into public.profile_type_state(profile_id,profile_type,verified_at)
      values(pid,tg_argv[0],case when tg_argv[0] in ('servizi-consulenze','creators') then statement_timestamp() end)
      on conflict(profile_id,profile_type) do update set verified_at=case when not profile_type_state.verification_revoked and excluded.profile_type in ('servizi-consulenze','creators') then excluded.verified_at else profile_type_state.verified_at end,
        version=profile_type_state.version+1,updated_at=statement_timestamp();
  elsif tg_op='UPDATE' then
    if new.uuid_profilo is distinct from old.uuid_profilo then raise exception 'PROFILE_ID_IMMUTABLE' using errcode='22023'; end if;
    update public.profile_type_state set version=version+1,updated_at=statement_timestamp() where profile_id=pid and profile_type=tg_argv[0];
  else
    update public.profile_type_state set verified_at=null,version=version+1,updated_at=statement_timestamp() where profile_id=pid and profile_type=tg_argv[0];
  end if;
  return coalesce(new,old);
end $$;


ALTER FUNCTION private.sync_profile_type_state_v1() OWNER TO postgres;

-- FUNCTION: private.team_category_before_tournaments_v1(text)
CREATE FUNCTION private.team_category_before_tournaments_v1(p_value text) RETURNS boolean
    LANGUAGE sql IMMUTABLE
    SET search_path TO ''
    AS $$
  select coalesce(p_value in (
    'Calcio a 11 maschile::FIGC — Serie A',
    'Calcio a 11 maschile::FIGC — Serie B',
    'Calcio a 11 maschile::FIGC — Serie C',
    'Calcio a 11 maschile::FIGC-LND — Serie D',
    'Calcio a 11 maschile::FIGC-LND — Eccellenza',
    'Calcio a 11 maschile::FIGC-LND — Promozione',
    'Calcio a 11 maschile::FIGC-LND — Prima Categoria',
    'Calcio a 11 maschile::FIGC-LND — Seconda Categoria',
    'Calcio a 11 maschile::FIGC-LND — Terza Categoria',
    'Calcio a 11 maschile::FIGC-LND — Amatori',
    'Calcio a 11 maschile::CSI — Open Eccellenza',
    'Calcio a 11 maschile::CSI — Open A',
    'Calcio a 11 maschile::CSI — Open B',
    'Calcio a 11 maschile::CSI — Master',
    'Calcio a 11 maschile::UISP — Serie A1',
    'Calcio a 11 maschile::UISP — Serie A2',
    'Calcio a 11 maschile::Altra categoria',
    'Calcio a 8 maschile::Lega Calcio a 8 — Serie A',
    'Calcio a 8 maschile::Lega Calcio a 8 — Serie A2',
    'Calcio a 8 maschile::Lega Calcio a 8 — Serie B',
    'Calcio a 8 maschile::UISP',
    'Calcio a 8 maschile::AICS',
    'Calcio a 8 maschile::ASI',
    'Calcio a 8 maschile::Altra categoria',
    'Calcio a 7 maschile::FIGC-LND — Amatori',
    'Calcio a 7 maschile::CSI — Open / Amatori',
    'Calcio a 7 maschile::CSI — Open Eccellenza',
    'Calcio a 7 maschile::CSI — Open A',
    'Calcio a 7 maschile::CSI — Open B',
    'Calcio a 7 maschile::CSI — Open C',
    'Calcio a 7 maschile::CSI — Open Serie A',
    'Calcio a 7 maschile::CSI — Open Serie B',
    'Calcio a 7 maschile::CSI — Open Serie C',
    'Calcio a 7 maschile::CSI — Open Golden League',
    'Calcio a 7 maschile::CSI — Open Silver League',
    'Calcio a 7 maschile::CSI — Open Bronze League',
    'Calcio a 7 maschile::CSI — Master Senior',
    'Calcio a 7 maschile::Altra categoria',
    'Calcio a 5 maschile::FIGC-LND — Serie A',
    'Calcio a 5 maschile::FIGC-LND — Serie A2 Élite',
    'Calcio a 5 maschile::FIGC-LND — Serie A2',
    'Calcio a 5 maschile::FIGC-LND — Serie B',
    'Calcio a 5 maschile::FIGC-LND — Serie C1',
    'Calcio a 5 maschile::FIGC-LND — Serie C2',
    'Calcio a 5 maschile::FIGC-LND — Serie C regionale',
    'Calcio a 5 maschile::FIGC-LND — Serie D',
    'Calcio a 5 maschile::CSI — Open',
    'Calcio a 5 maschile::Altra categoria',
    'Calcio a 11 femminile::FIGC — Serie A Women',
    'Calcio a 11 femminile::FIGC — Serie B',
    'Calcio a 11 femminile::FIGC-LND — Serie C',
    'Calcio a 11 femminile::FIGC-LND — Eccellenza',
    'Calcio a 11 femminile::FIGC-LND — Promozione',
    'Calcio a 11 femminile::Altra categoria',
    'Calcio a 8 femminile::UISP — Top League',
    'Calcio a 8 femminile::UISP — Fun League',
    'Calcio a 8 femminile::UISP',
    'Calcio a 8 femminile::Altra categoria',
    'Calcio a 7 femminile::CSI — Open',
    'Calcio a 7 femminile::CSI — Open Eccellenza',
    'Calcio a 7 femminile::CSI — Open A',
    'Calcio a 7 femminile::CSI — Open B',
    'Calcio a 7 femminile::Altra categoria',
    'Calcio a 5 femminile::FIGC-LND — Serie A',
    'Calcio a 5 femminile::FIGC-LND — Serie B',
    'Calcio a 5 femminile::FIGC-LND — Serie C / Campionato regionale',
    'Calcio a 5 femminile::FIGC-LND — Serie D',
    'Calcio a 5 femminile::Altra categoria'
  ), false);
$$;


ALTER FUNCTION private.team_category_before_tournaments_v1(p_value text) OWNER TO postgres;

-- FUNCTION: private.team_category_is_valid_v1(text)
CREATE FUNCTION private.team_category_is_valid_v1(p_value text) RETURNS boolean
    LANGUAGE sql IMMUTABLE
    SET search_path TO ''
    AS $_$
  select private.team_category_before_tournaments_v1(p_value)
    or coalesce(p_value ~ '^Calcio a (11|8|7|5) (maschile|femminile)::Tornei$', false);
$_$;


ALTER FUNCTION private.team_category_is_valid_v1(p_value text) OWNER TO postgres;

-- FUNCTION: private.tournament_step12_detail_is_valid(jsonb)
CREATE FUNCTION private.tournament_step12_detail_is_valid(p_detail jsonb) RETURNS boolean
    LANGUAGE plpgsql IMMUTABLE
    SET search_path TO ''
    AS $$
begin
  if pg_catalog.jsonb_typeof(p_detail) is distinct from 'object'
    or pg_catalog.jsonb_typeof(p_detail -> 'tipologie_sport') is distinct from 'array' then
    return false;
  end if;

  if pg_catalog.jsonb_array_length(p_detail -> 'tipologie_sport') <> 1 then
    return false;
  end if;

  return p_detail -> 'tipologie_sport' ->> 0 in ('Calcio 11', 'Calcio 8', 'Calcio 7', 'Calcio 5');
end;
$$;


ALTER FUNCTION private.tournament_step12_detail_is_valid(p_detail jsonb) OWNER TO postgres;

-- FUNCTION: private.track_announcement_activity()
CREATE FUNCTION private.track_announcement_activity() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare v_id uuid; v_ann public.annuncio; v_hash text; v_changed uuid; v_type text;
begin if exists(select 1 from private.regional_publication_context where transaction_id=txid_current() and mode in ('backfill','admin_create')) then return null; end if;
  if tg_op='DELETE' then
    v_id:=coalesce((to_jsonb(old)->>'uuid_annuncio')::uuid,(to_jsonb(old)->>'uuid')::uuid);
  else
    v_id:=coalesce((to_jsonb(new)->>'uuid_annuncio')::uuid,(to_jsonb(new)->>'uuid')::uuid);
  end if;
  select * into v_ann from public.annuncio where uuid=v_id;
  if not found or v_ann.stato_annuncio is distinct from 'pubblicato' or v_ann.nascosto is distinct from false or v_ann.privato is distinct from false then return null; end if;
  v_type:=private.announcement_profile_type(v_ann.tipologia_annuncio);
  if v_type is null or v_ann.autore_annuncio is null then return null; end if;
  v_hash:=md5(private.announcement_content_snapshot(v_id)::text);
  if v_hash is null then return null; end if;
  insert into private.announcement_activity values(v_id,v_hash)
    on conflict(announcement_id) do update set content_hash=excluded.content_hash
    where private.announcement_activity.content_hash is distinct from excluded.content_hash returning announcement_id into v_changed;
  if v_changed is not null then
    perform private.refresh_profile_activity(v_ann.autore_annuncio,v_type);
    update private.profile_activity set last_activity=greatest(last_activity,transaction_timestamp())
      where profile_id=v_ann.autore_annuncio and profile_type=v_type;
  end if;
  return null;
end;
$$;


ALTER FUNCTION private.track_announcement_activity() OWNER TO postgres;

-- COMMENT: private.FUNCTION track_announcement_activity()
COMMENT ON FUNCTION private.track_announcement_activity() IS 'Internal deferred trigger. Runs as postgres so authenticated publication commits can update activity without granting access to private to browser roles.';

-- FUNCTION: private.track_announcement_whatsapp_origin_v1()
CREATE FUNCTION private.track_announcement_whatsapp_origin_v1() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$ begin
  insert into private.announcement_whatsapp_v1(announcement_id,known_website) values(new.uuid,true) on conflict do nothing;
  return new;
end $$;


ALTER FUNCTION private.track_announcement_whatsapp_origin_v1() OWNER TO postgres;

-- FUNCTION: private.track_profile_activity()
CREATE FUNCTION private.track_profile_activity() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare v_row jsonb; v_old jsonb; v_id uuid; v_type text;
begin
  if tg_op<>'DELETE' then v_row:=to_jsonb(new); else v_row:=to_jsonb(old); end if;
  if tg_op='UPDATE' then v_old:=to_jsonb(old); end if;
  v_id:=coalesce((v_row->>'uuid_profilo')::uuid,(v_row->>'uuid')::uuid);
  if tg_nargs>0 then
    perform private.refresh_profile_activity(v_id,tg_argv[0]);
  elsif v_row->>'sottoprofilo' is not null then
    perform private.refresh_profile_activity(v_id,v_row->>'sottoprofilo');
  else
    foreach v_type in array array['giocatore','squadra','staff-sportivo','arbitro','torneo-evento','campi-impianti-sportivi','servizi-consulenze','creators'] loop
      perform private.refresh_profile_activity(v_id,v_type);
    end loop;
  end if;
  -- Also refresh the old scope if an administrative update reassigned a sidecar row.
  if v_old is not null and (v_old->>'uuid_profilo',v_old->>'sottoprofilo') is distinct from (v_row->>'uuid_profilo',v_row->>'sottoprofilo') then
    v_id:=(v_old->>'uuid_profilo')::uuid;
    foreach v_type in array array['giocatore','squadra','staff-sportivo','arbitro','torneo-evento','campi-impianti-sportivi','servizi-consulenze','creators'] loop
      perform private.refresh_profile_activity(v_id,v_type);
    end loop;
  end if;
  return null;
end;
$$;


ALTER FUNCTION private.track_profile_activity() OWNER TO postgres;

-- COMMENT: private.FUNCTION track_profile_activity()
COMMENT ON FUNCTION private.track_profile_activity() IS 'Internal deferred trigger. Runs as postgres so Auth commits can refresh activity without granting access to private to Auth or browser roles.';

-- FUNCTION: public.admin_configure_professional_access_v1(uuid, text[])
CREATE FUNCTION public.admin_configure_professional_access_v1(p_profile_id uuid, p_allowed_regions text[]) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
begin
  if not private.professional_regions_are_valid_v1(p_allowed_regions)
    or pg_catalog.cardinality(p_allowed_regions) = 0 then
    raise exception using errcode = '22023', message = 'INVALID_PROFESSIONAL_REGIONS';
  end if;
  perform 1 from public.profilo where uuid = p_profile_id for update;
  if not found then
    raise exception using errcode = 'P0001', message = 'BASE_PROFILE_NOT_FOUND';
  end if;
  insert into public.restricted_profile_access (profile_id, profile_type, allowed_regions)
  values (p_profile_id, 'servizi-consulenze', p_allowed_regions)
  on conflict (profile_id, profile_type) do update set allowed_regions = excluded.allowed_regions;
end;
$$;


ALTER FUNCTION public.admin_configure_professional_access_v1(p_profile_id uuid, p_allowed_regions text[]) OWNER TO postgres;

-- FUNCTION: public.admin_consider_invitation_v1(uuid, boolean, boolean)
CREATE FUNCTION public.admin_consider_invitation_v1(p_id uuid, p_considered boolean, p_expected boolean) RETURNS jsonb
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select private.admin_consider_invitation_v1(p_id,p_considered,p_expected); $$;


ALTER FUNCTION public.admin_consider_invitation_v1(p_id uuid, p_considered boolean, p_expected boolean) OWNER TO postgres;

-- FUNCTION: public.admin_create_announcement_before_direct_v1(uuid, jsonb)
CREATE FUNCTION public.admin_create_announcement_before_direct_v1(p_submission uuid, p_payload jsonb) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    SET "TimeZone" TO 'UTC'
    AS $_$
declare actor record; receipt private.admin_creation_submission_v1; hash text; v_profile_id uuid; v_owner_id uuid;
  publication_time timestamptz := now(); origin_channel uuid; origin_record uuid; kind text; ann_type text; tab text; group_id uuid; ann_id uuid:=gen_random_uuid(); correlation uuid:=gen_random_uuid();
  profile_row jsonb; detail jsonb; item jsonb; value jsonb; result jsonb; source text; ann_locations jsonb; review jsonb;
begin
  select * into strict actor from private.require_admin_context_v1();
  if p_submission is null or jsonb_typeof(p_payload) is distinct from 'object' or octet_length(p_payload::text)>512000 or p_payload->'authorized' is distinct from 'true'::jsonb then raise exception 'ADMIN_CREATION_INVALID' using errcode='22023'; end if;
  
  if p_payload ? 'publication_date' then
    if jsonb_typeof(p_payload->'publication_date') is distinct from 'string'
      or (p_payload->>'publication_date') !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' then
      raise exception 'ADMIN_CREATION_DATE_INVALID' using errcode='22023';
    end if;
    begin
      if (p_payload->>'publication_date')::date < date '1900-01-01'
        or (p_payload->>'publication_date')::date > (now() at time zone 'Europe/Rome')::date then
        raise exception 'ADMIN_CREATION_DATE_INVALID' using errcode='22023';
      end if;
      publication_time := (p_payload->>'publication_date')::date::timestamp at time zone 'Europe/Rome';
    exception when invalid_datetime_format or datetime_field_overflow then
      raise exception 'ADMIN_CREATION_DATE_INVALID' using errcode='22023';
    end;
  end if;
  hash:=encode(sha256(convert_to(p_payload::text,'UTF8')),'hex');
  
  perform pg_advisory_xact_lock(hashtextextended('admin-create:'||actor.auth_user_uuid||':'||p_submission,0));
  select * into receipt from private.admin_creation_submission_v1 where actor_auth_uuid=actor.auth_user_uuid and submission_uuid=p_submission;
  if found then
    if receipt.payload_hash<>hash then raise exception 'ADMIN_CREATION_CONFLICT' using errcode='40001'; end if;
    return private.regional_publication_result(receipt.publication_uuid,true);
  end if;
  kind:=p_payload->>'profile_type'; ann_type:=p_payload->>'announcement_type';
  tab:=case ann_type when 'annuncio_creators' then 'annuncio_creator' else ann_type end;
  if kind not in ('giocatore','squadra','staff-sportivo','arbitro','torneo-evento','campi-impianti-sportivi','servizi-consulenze','creators') or kind is null or
    not (case kind when 'squadra' then ann_type in ('annuncio_squadra_cerca_giocatore','annuncio_squadra_cerca_staff','annuncio_squadra_cerca_partita','annuncio_squadra_cerca_sponsor')
      when 'staff-sportivo' then ann_type='annuncio_staff_sportivo' when 'torneo-evento' then ann_type='annuncio_torneo_evento'
      when 'campi-impianti-sportivi' then ann_type='annuncio_campo_impianto' when 'servizi-consulenze' then ann_type='annuncio_servizi_consulenze'
      when 'creators' then ann_type='annuncio_creators' else ann_type='annuncio_'||kind end) then raise exception 'ADMIN_CREATION_TYPE_INVALID' using errcode='22023'; end if;
  source:=coalesce(p_payload->>'source','manual');
  if source not in ('manual','whatsapp') or (source='whatsapp' and nullif(btrim(p_payload->>'original_text'),'') is null) or
    coalesce(length(p_payload->>'announcement_title'),0)>50 or coalesce(length(p_payload->>'original_text'),0)>50000 or
    coalesce(length(p_payload->>'message_url'),0)>2048 or coalesce(length(p_payload->>'reference_email'),0)>254 then raise exception 'ADMIN_CREATION_INVALID' using errcode='22023'; end if;
  if nullif(p_payload->>'message_url','') is not null and (p_payload->>'message_url') !~ '^https://([a-zA-Z0-9-]+\.)*(whatsapp\.com|wa\.me)(/[^[:space:]]*)?$' then raise exception 'ADMIN_CREATION_SOURCE_INVALID' using errcode='22023'; end if;
  
  if source='whatsapp' and nullif(btrim(p_payload->>'message_url'),'') is null then
    origin_channel:=private.require_whatsapp_import_channel_v1(p_payload->>'source_region');
  end if;
  if p_payload->>'author_mode'='registered' then
  
    v_profile_id:=(p_payload->>'profile_id')::uuid;
    select p.uuid_utente into v_owner_id from public.profilo p join public.utente u on u.utente_uuid=p.uuid_utente
      where p.uuid=v_profile_id and not p.nascosto and u.tipologia_utente='Utente' and u.registrato_il is not null for share of p,u;
    if not found then raise exception 'ADMIN_CREATION_AUTHOR_INVALID' using errcode='22023'; end if;
    select v into profile_row from jsonb_array_elements(private.admin_author_profiles_v1(v_owner_id)) v where v->>'type'=kind;
    if profile_row is null then raise exception 'PROFILE_NOT_ENABLED' using errcode='22023'; end if;
    profile_row:=profile_row->'draft';
  elsif p_payload->>'author_mode'='unregistered' then
    if kind in ('servizi-consulenze','creators') then raise exception 'PROFILE_ACCESS_DENIED' using errcode='42501'; end if;
    v_profile_id:=private.create_anonymous_publish_profile(kind,p_payload->'profile_draft',p_payload->'profile_locations');
    perform private.admin_apply_anonymous_profile_v1(kind,v_profile_id,p_payload->'profile_draft');
    update public.profilo set confermato_il=null,verificato_il=null where uuid=v_profile_id;
    perform private.sync_profile_social_links_v1(v_profile_id,kind,p_payload->'profile_social_links');
    profile_row:=p_payload->'profile_draft'; v_owner_id:=null;
  else raise exception 'ADMIN_CREATION_AUTHOR_INVALID' using errcode='22023'; end if;
  perform private.assert_required_subprofile_fields_v1(v_profile_id,kind);
  perform private.assert_updated_profile_fields_v1(v_profile_id,kind);
  detail:=p_payload->'detail'; ann_locations:=p_payload->'announcement_locations';
  if jsonb_typeof(detail) is distinct from 'object' or (ann_type<>'annuncio_squadra_cerca_sponsor' and not private.publish_locations_are_valid(ann_locations)) or (ann_type='annuncio_squadra_cerca_sponsor' and ann_locations is distinct from '[]'::jsonb) then raise exception 'INVALID_PUBLISH_PAYLOAD' using errcode='22023'; end if;
  if ann_type='annuncio_squadra_cerca_sponsor' and ann_locations<>'[]'::jsonb then raise exception 'INVALID_PUBLISH_PAYLOAD'; end if;
  if ann_type='annuncio_campo_impianto' and (jsonb_array_length(ann_locations)<>1 or nullif(btrim(ann_locations->0->>'citta'),'') is null) then raise exception 'INVALID_FACILITY_LOCATION' using errcode='22023'; end if;
  if ann_type in ('annuncio_campo_impianto','annuncio_torneo_evento') and (jsonb_typeof(detail->'tipologie_sport') is distinct from 'array' or jsonb_array_length(detail->'tipologie_sport')<>1) then raise exception 'INVALID_SPORT_SELECTION' using errcode='22023'; end if;
  if (case ann_type
    when 'annuncio_giocatore' then not coalesce(private.publish_text_array_is_valid(detail->'categorie_ricercate',true),false)
    when 'annuncio_squadra_cerca_giocatore' then not coalesce(private.publish_text_array_is_valid(detail->'ruoli_principali',true),false)
    when 'annuncio_squadra_cerca_staff' then not coalesce(private.publish_text_array_is_valid(detail->'figure_ricercate',true),false) or not coalesce(private.publish_text_is_valid(detail->>'requisiti',true,5000),false)
    when 'annuncio_squadra_cerca_partita' then not coalesce(private.publish_text_is_valid(detail->>'categorie_avversario',true,160),false)
    when 'annuncio_squadra_cerca_sponsor' then not coalesce(private.publish_text_is_valid(detail->>'categoria_settore',true,160),false) or not coalesce(private.publish_text_is_valid(detail->>'offerta_fornita',true,5000),false)
    when 'annuncio_servizi_consulenze' then not coalesce(private.publish_text_array_is_valid(detail->'figura_professionale',true),false) or not coalesce(private.publish_text_is_valid(detail->>'presentazione_servizi',true,5000),false)
    when 'annuncio_staff_sportivo' then not coalesce(private.publish_text_array_is_valid(detail->'tipologie_sport',true),false)
    when 'annuncio_arbitro' then not coalesce(private.publish_text_array_is_valid(detail->'tipologie_sport',true),false)
    when 'annuncio_torneo_evento' then not coalesce(private.publish_text_array_is_valid(detail->'tipologie_sport',true),false) or not coalesce(private.publish_text_is_valid(detail->>'nome_evento',true,160),false)
    when 'annuncio_campo_impianto' then not coalesce(private.publish_text_array_is_valid(detail->'tipologie_sport',true),false) or not coalesce(private.publish_text_is_valid(detail->>'indirizzo',true,160),false)
    else false end) then raise exception 'INVALID_ANNOUNCEMENT_DETAIL' using errcode='22023'; end if;
  if kind='servizi-consulenze' and exists(select 1 from jsonb_array_elements(ann_locations) loc where not exists(select 1 from public.restricted_profile_access a where a.profile_id=v_profile_id and a.profile_type=kind and loc->>'regione'=any(a.allowed_regions))) then raise exception 'PROFESSIONAL_ANNOUNCEMENT_AREA_NOT_ALLOWED' using errcode='42501'; end if;
  insert into private.regional_publication(submission_id,owner_id,created_at) values(null,v_owner_id,publication_time) returning id into group_id;
  insert into private.regional_publication_context values(txid_current(),'admin_create');
  insert into public.annuncio(uuid,creato_il,autore_annuncio,creato_da,tipologia_annuncio,titolo_annuncio,stato_annuncio,livello_annuncio,nascosto,privato,info_stato_annuncio)
    values(ann_id,publication_time,v_profile_id,v_owner_id,ann_type,nullif(btrim(p_payload->>'announcement_title'),''),'in_revisione','gratuito',false,false,'Inserito dalla dashboard. In attesa di revisione.');
  if kind in ('giocatore','squadra') then detail:=detail||jsonb_build_object('tipologie_sport',profile_row->'tipologie_sport'); end if;
  if kind='giocatore' then detail:=detail||jsonb_build_object('ruoli_principali',profile_row#>'{ruoli_sport,principali}','ruoli_secondari',profile_row#>'{ruoli_sport,specifici}'); end if;
  if kind in ('staff-sportivo','arbitro') then detail:=detail||jsonb_build_object('figure_professionali',coalesce(profile_row->'figure_professionali','[]'),'lista_esperienze',coalesce(profile_row->'lista_esperienze','[]'),'qualifiche_licenze',coalesce(profile_row->'qualifiche_licenze','[]'),'disponibilita_occupazione',profile_row->'disponibilita'); end if;
  perform private.admin_insert_announcement_detail_v1(tab,detail||jsonb_build_object('uuid_annuncio',ann_id));
  for item in select v from jsonb_array_elements(ann_locations) v loop
    insert into public.localita_annuncio(uuid_annuncio,regione,citta) values(ann_id,item->>'regione',nullif(item->>'citta',''));
  end loop;
  if p_payload#>>'{contacts,email}'<>'' then insert into public.contatto_annuncio(uuid_annuncio,tipo,valore,referente) values(ann_id,'email',p_payload#>>'{contacts,email}',nullif(p_payload#>>'{contacts,contactRole}','')); end if;
  if p_payload#>>'{contacts,phone}'<>'' then insert into public.contatto_annuncio(uuid_annuncio,tipo,valore,referente) values(ann_id,'telefono',p_payload#>>'{contacts,phone}',nullif(p_payload#>>'{contacts,contactRole}','')); end if;
  if p_payload->>'author_mode'='unregistered' and not exists(select 1 from public.contatto_annuncio where uuid_annuncio=ann_id) then raise exception 'CONTACT_REQUIRED' using errcode='22023'; end if;
  if nullif(p_payload#>>'{extras,generic_link}','') is not null then
    if not private.admin_review_url_valid_v1(p_payload#>>'{extras,generic_link}') then raise exception 'INVALID_LINK' using errcode='22023'; end if;
    insert into public.link_social_annuncio(uuid_annuncio,piattaforma,sublink) values(ann_id,'website',p_payload#>>'{extras,generic_link}');
  end if;
  if nullif(p_payload#>>'{extras,image_path}','') is not null then
    if not private.admin_announcement_image_path_valid_v1(p_payload#>>'{extras,image_path}',p_payload#>>'{extras,image_mime}') or
      split_part(p_payload#>>'{extras,image_path}','/',1)<>actor.auth_user_uuid::text or split_part(p_payload#>>'{extras,image_path}','/',2)<>p_submission::text then raise exception 'INVALID_IMAGE_PATH' using errcode='22023'; end if;
    insert into public.media_annuncio(uuid_annuncio,formato_media,link_media) values(ann_id,p_payload#>>'{extras,image_mime}',p_payload#>>'{extras,image_path}');
  end if;
  review:=private.project_admin_announcement_v1(private.admin_announcement_snapshot_v1(ann_id));
  if (review->>'complete')::boolean is distinct from true then raise exception 'ADMIN_CREATION_INCOMPLETE' using errcode='22023'; end if;
  perform private.regional_split_announcement(ann_id,group_id);
  delete from private.regional_publication_context where transaction_id=txid_current();
  insert into private.admin_creation_submission_v1(actor_auth_uuid,submission_uuid,publication_uuid,payload_hash,source,message_url,original_text,reference_email)
    values(actor.auth_user_uuid,p_submission,group_id,hash,source,case when source='whatsapp' then nullif(p_payload->>'message_url','') end,case when source='whatsapp' then p_payload->>'original_text' end,nullif(p_payload->>'reference_email',''));
  
  if origin_channel is not null then
    update private.admin_creation_submission_v1 set source_channel_id=origin_channel
      where actor_auth_uuid=actor.auth_user_uuid and submission_uuid=p_submission;
    insert into private.distribution_record_v1(publication_key,announcement_id,channel_id,title,message_text,template_version,source_hash,
      confirmed,manual,posted_at,updated_by,origin_import)
    values(private.distribution_key_v1(ann_id),ann_id,origin_channel,coalesce(p_payload->>'announcement_title',''),p_payload->>'original_text','2026-11-v1',
      private.distribution_hash_v1(private.distribution_detail_v1(ann_id,origin_channel)),true,true,statement_timestamp(),actor.auth_user_uuid,true)
    returning id into origin_record;
    insert into private.distribution_revision_v1(record_id,version,snapshot)
      select id,version,to_jsonb(r) from private.distribution_record_v1 r where id=origin_record;
    perform private.append_admin_audit_event_v1(actor.auth_user_uuid,actor.utente_uuid,'distribution.save','distribution',origin_record,'success',correlation,null,null,'{}','{}');
  end if;
  result:=private.regional_publication_result(group_id,false);
  
  perform private.append_admin_audit_event_v1(actor.auth_user_uuid,actor.utente_uuid,'announcement.create','announcement',(result->>'announcementId')::uuid,'success',correlation,null,null,'{}',
    jsonb_build_object('publication_id',group_id,'announcement_count',jsonb_array_length(result->'announcements'),'authorized',true));
  return result;
end $_$;


ALTER FUNCTION public.admin_create_announcement_before_direct_v1(p_submission uuid, p_payload jsonb) OWNER TO postgres;

-- FUNCTION: public.admin_create_announcement_v1(uuid, jsonb)
CREATE FUNCTION public.admin_create_announcement_v1(p_submission uuid, p_payload jsonb) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare result jsonb; item jsonb; moderation jsonb; snapshot jsonb; normalized jsonb;
begin
  if current_setting('role',true) is distinct from 'authenticated' then raise exception 'ADMIN_ACCESS_DENIED' using errcode='42501'; end if;
  perform private.require_admin_context_v1();
  if p_payload ? 'approve_immediately' and jsonb_typeof(p_payload->'approve_immediately') is distinct from 'boolean' then
    raise exception 'ADMIN_CREATION_INVALID' using errcode='22023';
  end if;
  normalized:=case when p_payload->'approve_immediately'='true'::jsonb then p_payload else p_payload-'approve_immediately' end;
  result:=public.admin_create_announcement_before_direct_v1(p_submission,normalized);
  if normalized->'approve_immediately'='true'::jsonb and result->'idempotent'='false'::jsonb then
    for item in select value from jsonb_array_elements(result->'announcements') loop
      snapshot:=private.admin_announcement_snapshot_v1((item->>'id')::uuid);
      moderation:=private.moderate_admin_announcement_v1((item->>'id')::uuid,'approve',
        'content-v1:'||encode(sha256(convert_to(snapshot::text,'UTF8')),'hex'),null);
      if moderation->>'status' is distinct from 'ok' then raise exception 'ADMIN_DIRECT_APPROVAL_FAILED' using errcode='22023'; end if;
    end loop;
    result:=private.regional_publication_result((result->>'publicationId')::uuid,false);
  end if;
  return result;
end $$;


ALTER FUNCTION public.admin_create_announcement_v1(p_submission uuid, p_payload jsonb) OWNER TO postgres;

-- FUNCTION: public.admin_create_announcement_v2(uuid, jsonb)
CREATE FUNCTION public.admin_create_announcement_v2(p_submission uuid, p_payload jsonb) RETURNS jsonb
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select public.admin_create_announcement_v1(p_submission,p_payload); $$;


ALTER FUNCTION public.admin_create_announcement_v2(p_submission uuid, p_payload jsonb) OWNER TO postgres;

-- FUNCTION: public.admin_create_announcement_v3(uuid, jsonb)
CREATE FUNCTION public.admin_create_announcement_v3(p_submission uuid, p_payload jsonb) RETURNS jsonb
    LANGUAGE sql
    SET search_path TO ''
    AS $$
  select public.admin_create_announcement_v1(p_submission,p_payload);
$$;


ALTER FUNCTION public.admin_create_announcement_v3(p_submission uuid, p_payload jsonb) OWNER TO postgres;

-- FUNCTION: public.admin_create_announcement_v4(uuid, jsonb)
CREATE FUNCTION public.admin_create_announcement_v4(p_submission uuid, p_payload jsonb) RETURNS jsonb
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select public.admin_create_announcement_v1(p_submission,p_payload); $$;


ALTER FUNCTION public.admin_create_announcement_v4(p_submission uuid, p_payload jsonb) OWNER TO postgres;

-- FUNCTION: public.admin_distribution_read_v1(text, jsonb)
CREATE FUNCTION public.admin_distribution_read_v1(p_operation text, p_query jsonb DEFAULT '{}'::jsonb) RETURNS jsonb
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select private.admin_distribution_read_v1(p_operation,p_query); $$;


ALTER FUNCTION public.admin_distribution_read_v1(p_operation text, p_query jsonb) OWNER TO postgres;

-- FUNCTION: public.admin_distribution_write_v1(text, jsonb)
CREATE FUNCTION public.admin_distribution_write_v1(p_operation text, p_input jsonb) RETURNS jsonb
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select private.admin_distribution_write_v1(p_operation,p_input); $$;


ALTER FUNCTION public.admin_distribution_write_v1(p_operation text, p_input jsonb) OWNER TO postgres;

-- FUNCTION: public.admin_export_announcements_v1(jsonb, jsonb)
CREATE FUNCTION public.admin_export_announcements_v1(p_query jsonb, p_selection jsonb) RETURNS jsonb
    LANGUAGE sql
    SET search_path TO ''
    AS $$
  select private.export_admin_announcements_v1(p_query,p_selection);
$$;


ALTER FUNCTION public.admin_export_announcements_v1(p_query jsonb, p_selection jsonb) OWNER TO postgres;

-- FUNCTION: public.admin_get_announcement_submission_v1(uuid)
CREATE FUNCTION public.admin_get_announcement_submission_v1(p_submission uuid) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare actor record; receipt private.admin_creation_submission_v1;
begin
  select * into strict actor from private.require_admin_context_v1();
  select * into receipt from private.admin_creation_submission_v1 where actor_auth_uuid=actor.auth_user_uuid and submission_uuid=p_submission;
  if not found then return null; end if;
  return private.regional_publication_result(receipt.publication_uuid,true);
end $$;


ALTER FUNCTION public.admin_get_announcement_submission_v1(p_submission uuid) OWNER TO postgres;

-- FUNCTION: public.admin_get_announcement_v1(uuid)
CREATE FUNCTION public.admin_get_announcement_v1(p_id uuid) RETURNS jsonb
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
  select private.get_admin_announcement_v1(p_id);
$$;


ALTER FUNCTION public.admin_get_announcement_v1(p_id uuid) OWNER TO postgres;

-- COMMENT: public.FUNCTION admin_get_announcement_v1(p_id uuid)
COMMENT ON FUNCTION public.admin_get_announcement_v1(p_id uuid) IS 'Admin-only projected detail. Current human session required; null means absent only after authorization. Full source fingerprint is a comparison, never authorization. No account/Auth payloads.';

-- FUNCTION: public.admin_get_announcement_whatsapp_v1(uuid)
CREATE FUNCTION public.admin_get_announcement_whatsapp_v1(p_id uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare w private.announcement_whatsapp_v1; detail jsonb;
begin
  if current_setting('role',true) is distinct from 'authenticated' then raise exception 'ADMIN_ACCESS_DENIED' using errcode='42501'; end if;
  perform private.require_admin_context_v1();
  detail:=private.get_admin_announcement_v1(p_id);
  if detail is null then return jsonb_build_object('status','not_found'); end if;
  if private.announcement_whatsapp_eligible_v1(p_id) is distinct from true then return jsonb_build_object('status','not_allowed'); end if;
  select * into w from private.announcement_whatsapp_v1 where announcement_id=p_id;
  return jsonb_build_object('status','ok','detail',detail,'export',jsonb_build_object(
    'text',coalesce(w.message_text,''),'url',coalesce(w.message_url,''),'version',coalesce(w.version,0),
    'templateVersion',coalesce(w.template_version,''),'contentFingerprint',w.content_fingerprint));
end $$;


ALTER FUNCTION public.admin_get_announcement_whatsapp_v1(p_id uuid) OWNER TO postgres;

-- FUNCTION: public.admin_get_audit_event_v1(uuid)
CREATE FUNCTION public.admin_get_audit_event_v1(p_id uuid) RETURNS jsonb
    LANGUAGE sql
    SET search_path TO ''
    AS $$
  select private.admin_get_audit_event_bridge_v1(p_id);
$$;


ALTER FUNCTION public.admin_get_audit_event_v1(p_id uuid) OWNER TO postgres;

-- FUNCTION: public.admin_get_context_v1()
CREATE FUNCTION public.admin_get_context_v1() RETURNS TABLE(auth_user_uuid uuid, utente_uuid uuid)
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
  select * from private.require_admin_context_v1();
$$;


ALTER FUNCTION public.admin_get_context_v1() OWNER TO postgres;

-- COMMENT: public.FUNCTION admin_get_context_v1()
COMMENT ON FUNCTION public.admin_get_context_v1() IS 'Minimal current Admin context. No actor parameters; role and session rechecked for each statement. No authorization cache across requests.';

-- FUNCTION: public.admin_get_creation_capabilities_v1()
CREATE FUNCTION public.admin_get_creation_capabilities_v1() RETURNS boolean
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$ begin
  if current_setting('role',true) is distinct from 'authenticated' then raise exception 'ADMIN_ACCESS_DENIED' using errcode='42501'; end if;
  perform private.require_admin_context_v1(); return true;
end $$;


ALTER FUNCTION public.admin_get_creation_capabilities_v1() OWNER TO postgres;

-- FUNCTION: public.admin_get_home_chart_v1(text)
CREATE FUNCTION public.admin_get_home_chart_v1(p_metric text) RETURNS jsonb
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$ select private.admin_get_home_chart_bridge_v1(p_metric); $$;


ALTER FUNCTION public.admin_get_home_chart_v1(p_metric text) OWNER TO postgres;

-- COMMENT: public.FUNCTION admin_get_home_chart_v1(p_metric text)
COMMENT ON FUNCTION public.admin_get_home_chart_v1(p_metric text) IS 'One selected Home aggregate. Europe/Rome calendar, currently retained records, no immutable historical backlog.';

-- FUNCTION: public.admin_get_home_summary_v1()
CREATE FUNCTION public.admin_get_home_summary_v1() RETURNS jsonb
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$ select private.admin_get_home_summary_bridge_v1(); $$;


ALTER FUNCTION public.admin_get_home_summary_v1() OWNER TO postgres;

-- COMMENT: public.FUNCTION admin_get_home_summary_v1()
COMMENT ON FUNCTION public.admin_get_home_summary_v1() IS 'Exact registered Utente accounts, non-trashed announcements and pending count. No financial source.';

-- FUNCTION: public.admin_get_invitation_code_v1(uuid, jsonb)
CREATE FUNCTION public.admin_get_invitation_code_v1(p_id uuid, p_query jsonb DEFAULT '{}'::jsonb) RETURNS jsonb
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select private.admin_invitations_v1(p_query,p_id); $$;


ALTER FUNCTION public.admin_get_invitation_code_v1(p_id uuid, p_query jsonb) OWNER TO postgres;

-- FUNCTION: public.admin_get_profile_v1(uuid, text)
CREATE FUNCTION public.admin_get_profile_v1(p_id uuid, p_type text) RETURNS jsonb
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select private.admin_people_read_v1('profiles','{}',p_id,p_type); $$;


ALTER FUNCTION public.admin_get_profile_v1(p_id uuid, p_type text) OWNER TO postgres;

-- FUNCTION: public.admin_get_report_v1(uuid)
CREATE FUNCTION public.admin_get_report_v1(p_id uuid) RETURNS jsonb
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select private.admin_reports_v1('{}',p_id); $$;


ALTER FUNCTION public.admin_get_report_v1(p_id uuid) OWNER TO postgres;

-- FUNCTION: public.admin_get_user_v1(uuid)
CREATE FUNCTION public.admin_get_user_v1(p_id uuid) RETURNS jsonb
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select private.admin_people_read_v1('users','{}',p_id); $$;


ALTER FUNCTION public.admin_get_user_v1(p_id uuid) OWNER TO postgres;

-- FUNCTION: public.admin_list_announcements_v1(jsonb)
CREATE FUNCTION public.admin_list_announcements_v1(p_query jsonb DEFAULT '{}'::jsonb) RETURNS jsonb
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
  select private.list_admin_announcements_v1(p_query);
$$;


ALTER FUNCTION public.admin_list_announcements_v1(p_query jsonb) OWNER TO postgres;

-- COMMENT: public.FUNCTION admin_list_announcements_v1(p_query jsonb)
COMMENT ON FUNCTION public.admin_list_announcements_v1(p_query jsonb) IS 'Admin-only bounded list. Current human authorization inside the private bridge. Public/anonymous author name only; no Auth IDs, contacts, media or detail payloads. Cursor is pagination, never authorization. Base-row fingerprint only.';

-- FUNCTION: public.admin_list_audit_events_v1(jsonb)
CREATE FUNCTION public.admin_list_audit_events_v1(p_query jsonb DEFAULT '{}'::jsonb) RETURNS jsonb
    LANGUAGE sql
    SET search_path TO ''
    AS $$
  select private.admin_list_audit_events_bridge_v1(p_query);
$$;


ALTER FUNCTION public.admin_list_audit_events_v1(p_query jsonb) OWNER TO postgres;

-- COMMENT: public.FUNCTION admin_list_audit_events_v1(p_query jsonb)
COMMENT ON FUNCTION public.admin_list_audit_events_v1(p_query jsonb) IS 'Admin audit, bounded keyset reads; current Auth email, Europe/Rome date bounds.';

-- FUNCTION: public.admin_list_invitation_codes_v1(jsonb)
CREATE FUNCTION public.admin_list_invitation_codes_v1(p_query jsonb DEFAULT '{}'::jsonb) RETURNS jsonb
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select private.admin_invitations_v1(p_query); $$;


ALTER FUNCTION public.admin_list_invitation_codes_v1(p_query jsonb) OWNER TO postgres;

-- FUNCTION: public.admin_list_profiles_v1(jsonb)
CREATE FUNCTION public.admin_list_profiles_v1(p_query jsonb DEFAULT '{}'::jsonb) RETURNS jsonb
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select private.admin_people_read_v1('profiles',p_query); $$;


ALTER FUNCTION public.admin_list_profiles_v1(p_query jsonb) OWNER TO postgres;

-- FUNCTION: public.admin_list_reports_v1(jsonb)
CREATE FUNCTION public.admin_list_reports_v1(p_query jsonb DEFAULT '{}'::jsonb) RETURNS jsonb
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select private.admin_reports_v1(p_query); $$;


ALTER FUNCTION public.admin_list_reports_v1(p_query jsonb) OWNER TO postgres;

-- FUNCTION: public.admin_list_users_v1(jsonb)
CREATE FUNCTION public.admin_list_users_v1(p_query jsonb DEFAULT '{}'::jsonb) RETURNS jsonb
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select private.admin_people_read_v1('users',p_query); $$;


ALTER FUNCTION public.admin_list_users_v1(p_query jsonb) OWNER TO postgres;

-- FUNCTION: public.admin_moderate_announcement_v1(uuid, text, text, text)
CREATE FUNCTION public.admin_moderate_announcement_v1(p_id uuid, p_operation text, p_fingerprint text, p_reason text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE sql
    SET search_path TO ''
    AS $$
  select private.moderate_admin_announcement_v1(p_id,p_operation,p_fingerprint,p_reason);
$$;


ALTER FUNCTION public.admin_moderate_announcement_v1(p_id uuid, p_operation text, p_fingerprint text, p_reason text) OWNER TO postgres;

-- FUNCTION: public.admin_moderate_profile_v1(uuid, text, text, integer, text)
CREATE FUNCTION public.admin_moderate_profile_v1(p_id uuid, p_type text, p_operation text, p_version integer, p_reason text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select private.admin_moderate_profile_v1(p_id,p_type,p_operation,p_version,p_reason); $$;


ALTER FUNCTION public.admin_moderate_profile_v1(p_id uuid, p_type text, p_operation text, p_version integer, p_reason text) OWNER TO postgres;

-- FUNCTION: public.admin_record_server_audit_v1(text, text, uuid, uuid, uuid, uuid, text)
CREATE FUNCTION public.admin_record_server_audit_v1(p_action text, p_outcome text, p_correlation_uuid uuid, p_actor_auth_user_uuid uuid DEFAULT NULL::uuid, p_actor_utente_uuid uuid DEFAULT NULL::uuid, p_resource_uuid uuid DEFAULT NULL::uuid, p_failure_code text DEFAULT NULL::text) RETURNS uuid
    LANGUAGE sql
    SET search_path TO ''
    AS $$
  select private.record_admin_server_audit_v1(p_action,p_outcome,p_correlation_uuid,
    p_actor_auth_user_uuid,p_actor_utente_uuid,p_resource_uuid,p_failure_code);
$$;


ALTER FUNCTION public.admin_record_server_audit_v1(p_action text, p_outcome text, p_correlation_uuid uuid, p_actor_auth_user_uuid uuid, p_actor_utente_uuid uuid, p_resource_uuid uuid, p_failure_code text) OWNER TO postgres;

-- COMMENT: public.FUNCTION admin_record_server_audit_v1(p_action text, p_outcome text, p_correlation_uuid uuid, p_actor_auth_user_uuid uuid, p_actor_utente_uuid uuid, p_resource_uuid uuid, p_failure_code text)
COMMENT ON FUNCTION public.admin_record_server_audit_v1(p_action text, p_outcome text, p_correlation_uuid uuid, p_actor_auth_user_uuid uuid, p_actor_utente_uuid uuid, p_resource_uuid uuid, p_failure_code text) IS 'Backend-only audit attestation. Auth successes and bounded failures only. Server derives actor from verified user context; secret key is never human authorization. No mutation/export success or arbitrary payload.';

-- FUNCTION: public.admin_resolve_whatsapp_import_channel_v1(text)
CREATE FUNCTION public.admin_resolve_whatsapp_import_channel_v1(p_region text) RETURNS uuid
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$ begin
  if current_setting('role',true) is distinct from 'authenticated' then raise exception 'ADMIN_ACCESS_DENIED' using errcode='42501'; end if;
  perform private.require_admin_context_v1();
  return private.require_whatsapp_import_channel_v1(p_region);
end $$;


ALTER FUNCTION public.admin_resolve_whatsapp_import_channel_v1(p_region text) OWNER TO postgres;

-- FUNCTION: public.admin_save_announcement_whatsapp_v1(uuid, text, text, text, bigint, text)
CREATE FUNCTION public.admin_save_announcement_whatsapp_v1(p_id uuid, p_text text, p_url text, p_template_version text, p_version bigint, p_fingerprint text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $_$
declare actor record; w private.announcement_whatsapp_v1; detail jsonb; link text:=nullif(btrim(p_url),'');
begin
  if current_setting('role',true) is distinct from 'authenticated' then raise exception 'ADMIN_ACCESS_DENIED' using errcode='42501'; end if;
  select * into actor from private.require_admin_context_v1();
  if p_text is null or btrim(p_text)='' or length(p_text)>50000 or p_version is null or p_version<0 or p_version>9007199254740990
    or p_template_version is null or p_template_version !~ '^[0-9]{4}-[0-9]{2}-v[0-9]{1,4}$'
    or p_url is null or length(p_url)>2048 or p_fingerprint is null or p_fingerprint !~ '^content-v1:[0-9a-f]{64}$'
    or (link is not null and link !~ '^https://([a-zA-Z0-9-]+\.)*(whatsapp\.com|wa\.me)(/[^[:space:]]*)?$') then
    return jsonb_build_object('status','invalid');
  end if;
  perform 1 from public.annuncio where uuid=p_id for update;
  if not found then return jsonb_build_object('status','not_found'); end if;
  if private.announcement_whatsapp_eligible_v1(p_id) is distinct from true then return jsonb_build_object('status','not_allowed'); end if;
  detail:=private.get_admin_announcement_v1(p_id);
  if detail->>'contentFingerprint' is distinct from p_fingerprint then return jsonb_build_object('status','conflict'); end if;
  insert into private.announcement_whatsapp_v1(announcement_id) values(p_id) on conflict do nothing;
  select * into w from private.announcement_whatsapp_v1 where announcement_id=p_id for update;
  if w.message_text=p_text and w.message_url is not distinct from link and w.template_version=p_template_version and w.content_fingerprint=p_fingerprint then
    return jsonb_build_object('status','ok');
  end if;
  if w.version<>p_version then return jsonb_build_object('status','conflict'); end if;
  update private.announcement_whatsapp_v1 set message_text=p_text,message_url=link,template_version=p_template_version,
    content_fingerprint=p_fingerprint,version=version+1,updated_by=actor.auth_user_uuid,updated_at=statement_timestamp() where announcement_id=p_id;
  perform private.append_admin_audit_event_v1(actor.auth_user_uuid,actor.utente_uuid,'announcement.whatsapp_export','announcement',p_id,'success',gen_random_uuid(),null,null,'{}',jsonb_build_object('confirmed',link is not null));
  return jsonb_build_object('status','ok');
end $_$;


ALTER FUNCTION public.admin_save_announcement_whatsapp_v1(p_id uuid, p_text text, p_url text, p_template_version text, p_version bigint, p_fingerprint text) OWNER TO postgres;

-- FUNCTION: public.admin_search_announcement_authors_v1(text)
CREATE FUNCTION public.admin_search_announcement_authors_v1(p_query text) RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare result jsonb; q text:=btrim(p_query);
begin
  perform private.require_admin_context_v1();
  if q is null or length(q)<2 or length(q)>254 then return '[]'; end if;
  select coalesce(jsonb_agg(item),'[]') into result from (
    select jsonb_build_object('id',u.utente_uuid,'name',coalesce(nullif(u.indirizzo_email,''),u.utente_uuid::text),'email',coalesce(u.indirizzo_email,''),'profiles',private.admin_author_profiles_v1(u.utente_uuid)) item
    from public.utente u where u.tipologia_utente='Utente' and u.registrato_il is not null and (
      position(lower(q) in lower(coalesce(u.indirizzo_email,'')))>0 or u.utente_uuid::text=q or exists(select 1 from public.profilo p where p.uuid_utente=u.utente_uuid and p.uuid::text=q and not p.nascosto) or
      exists(select 1 from public.profilo p where p.uuid_utente=u.utente_uuid and not p.nascosto and position(lower(q) in lower(private.admin_author_profiles_v1(u.utente_uuid)::text))>0))
    order by u.indirizzo_email nulls last,u.utente_uuid limit 20
  ) rows;
  return result;
end $$;


ALTER FUNCTION public.admin_search_announcement_authors_v1(p_query text) OWNER TO postgres;

-- FUNCTION: public.admin_set_restricted_profile_access_v1(uuid, text, boolean)
CREATE FUNCTION public.admin_set_restricted_profile_access_v1(p_profile_id uuid, p_profile_type text, p_enabled boolean) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare
  v_internal_user_id uuid;
  v_exists boolean;
begin
  if p_profile_type not in ('servizi-consulenze', 'creators') or p_enabled is null then
    raise exception using errcode = '22023', message = 'INVALID_RESTRICTED_PROFILE_ACCESS';
  end if;
  select base.uuid_utente into v_internal_user_id
  from public.profilo as base
  where base.uuid = p_profile_id
  for update;
  if v_internal_user_id is null then raise exception using errcode = 'P0001', message = 'BASE_PROFILE_NOT_FOUND'; end if;

  if p_enabled then
    insert into public.restricted_profile_access (profile_id, profile_type)
    values (p_profile_id, p_profile_type)
    on conflict do nothing;
  else
    v_exists := case p_profile_type
      when 'servizi-consulenze' then exists(select 1 from public.profilo_servizi_consulenze where uuid_profilo = p_profile_id)
      when 'creators' then exists(select 1 from public.profilo_creator where uuid_profilo = p_profile_id)
    end;
    if v_exists then
      perform private.delete_owned_subprofile_internal_v1(v_internal_user_id, p_profile_type);
    end if;
    delete from public.restricted_profile_access
    where profile_id = p_profile_id and profile_type = p_profile_type;
  end if;
end;
$$;


ALTER FUNCTION public.admin_set_restricted_profile_access_v1(p_profile_id uuid, p_profile_type text, p_enabled boolean) OWNER TO postgres;

-- FUNCTION: public.admin_update_report_v1(uuid, text, text, integer)
CREATE FUNCTION public.admin_update_report_v1(p_id uuid, p_status text, p_note text, p_version integer) RETURNS jsonb
    LANGUAGE sql
    SET search_path TO ''
    AS $$ select private.admin_update_report_v1(p_id,p_status,p_note,p_version); $$;


ALTER FUNCTION public.admin_update_report_v1(p_id uuid, p_status text, p_note text, p_version integer) OWNER TO postgres;

-- FUNCTION: public.cancel_registration(uuid)
CREATE FUNCTION public.cancel_registration(p_token uuid) RETURNS void
    LANGUAGE sql
    SET search_path TO ''
    AS $$
  delete from private.registration_intent where token = p_token;
$$;


ALTER FUNCTION public.cancel_registration(p_token uuid) OWNER TO postgres;

-- FUNCTION: public.complete_registration_v1(uuid)
CREATE FUNCTION public.complete_registration_v1(p_token uuid) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_auth_user_id uuid;
  v_email text;
  v_email_confirmed_at timestamptz;
  v_is_anonymous boolean;
  v_registered_at timestamptz;
  v_payload jsonb;
begin
  perform private.assert_not_admin_account_v1((select auth.uid()));
  v_auth_user_id := (select auth.uid());

  if v_auth_user_id is null then
    raise exception using errcode = '42501', message = 'AUTH_REQUIRED';
  end if;

  if p_token is null then
    raise exception using errcode = '22023', message = 'INVALID_REGISTRATION_INTENT';
  end if;

  select
    lower(btrim(auth_user.email)),
    auth_user.email_confirmed_at,
    auth_user.is_anonymous
  into
    v_email,
    v_email_confirmed_at,
    v_is_anonymous
  from auth.users as auth_user
  where auth_user.id = v_auth_user_id
  for update;

  if v_email is null or coalesce(v_is_anonymous, false) then
    raise exception using errcode = '42501', message = 'AUTH_REQUIRED';
  end if;

  if v_email_confirmed_at is null then
    raise exception using errcode = '42501', message = 'EMAIL_NOT_VERIFIED';
  end if;

  -- Keep the same lock order as publishing and Auth email synchronization:
  -- normalized email first, then the corresponding public.utente row.
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('utente-email:' || v_email, 0)
  );

  select app_user.registrato_il
  into v_registered_at
  from public.utente as app_user
  where app_user.auth_user_uuid = v_auth_user_id
  for update;

  if v_registered_at is not null then
    raise exception using errcode = 'P0001', message = 'ACCOUNT_ALREADY_REGISTERED';
  end if;

  delete from private.registration_intent
  where token = p_token
    and expires_at > now()
    and normalized_email = v_email
  returning payload into v_payload;

  if v_payload is null then
    raise exception using errcode = '22023', message = 'INVALID_REGISTRATION_INTENT';
  end if;

  perform private.provision_auth_user(v_auth_user_id, v_email, v_payload);
end;
$$;


ALTER FUNCTION public.complete_registration_v1(p_token uuid) OWNER TO postgres;

-- COMMENT: public.FUNCTION complete_registration_v1(p_token uuid)
COMMENT ON FUNCTION public.complete_registration_v1(p_token uuid) IS 'Completes an official registration for the current verified Auth user by consuming a server-created registration intent.';

-- FUNCTION: public.consume_publish_email_otp_request_v1(text)
CREATE FUNCTION public.consume_publish_email_otp_request_v1(p_email_hash text) RETURNS jsonb
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $_$
declare
  v_now timestamptz;
  v_first_request timestamptz;
  v_last_request timestamptz;
  v_request_count bigint;
begin
  if p_email_hash is null or p_email_hash !~ '^[0-9a-f]{64}$' then
    raise exception 'Invalid email hash.' using errcode = '22023';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('publish-email-otp:' || p_email_hash, 0)
  );

  v_now := pg_catalog.clock_timestamp();

  delete from private.publish_email_otp_request
  where requested_at <= v_now - interval '24 hours';

  select
    pg_catalog.count(*),
    pg_catalog.min(requested_at),
    pg_catalog.max(requested_at)
  into
    v_request_count,
    v_first_request,
    v_last_request
  from private.publish_email_otp_request
  where email_hash = p_email_hash;

  if v_request_count >= 5 and v_first_request is not null then
    return pg_catalog.jsonb_build_object(
      'status', 'rate_limited',
      'limit', 'daily',
      'retryAt', v_first_request + interval '24 hours'
    );
  end if;

  if v_last_request is not null and v_last_request + interval '60 seconds' > v_now then
    return pg_catalog.jsonb_build_object(
      'status', 'rate_limited',
      'limit', 'cooldown',
      'retryAt', v_last_request + interval '60 seconds'
    );
  end if;

  insert into private.publish_email_otp_request (email_hash, requested_at)
  values (p_email_hash, v_now);

  return pg_catalog.jsonb_build_object(
    'status', 'allowed',
    'retryAt', v_now + interval '60 seconds'
  );
end;
$_$;


ALTER FUNCTION public.consume_publish_email_otp_request_v1(p_email_hash text) OWNER TO postgres;

-- FUNCTION: public.delete_owned_subprofile(uuid, text)
CREATE FUNCTION public.delete_owned_subprofile(p_user_id uuid, p_profile_type text) RETURNS text
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare
  v_internal_user_id uuid;
  v_profile_id uuid;
  v_ordinary_count integer;
  v_next_primary text;
begin
  v_internal_user_id := private.registered_internal_user_id(p_user_id);
  select base.uuid into v_profile_id from public.profilo as base
  where base.uuid_utente = v_internal_user_id for update;
  if v_profile_id is null then raise exception using errcode = 'P0001', message = 'BASE_PROFILE_NOT_FOUND'; end if;

  if p_profile_type not in ('servizi-consulenze', 'creators') then
    select
      (select count(*) from public.profilo_giocatore where uuid_profilo = v_profile_id)
      + (select count(*) from public.profilo_squadra where uuid_profilo = v_profile_id)
      + (select count(*) from public.profilo_staff_sportivo where uuid_profilo = v_profile_id)
      + (select count(*) from public.profilo_arbitro where uuid_profilo = v_profile_id)
      + (select count(*) from public.profilo_torneo_evento where uuid_profilo = v_profile_id)
      + (select count(*) from public.profilo_campi_impianti where uuid_profilo = v_profile_id)
    into v_ordinary_count;
    if v_ordinary_count <= 1 then raise exception using errcode = 'P0001', message = 'LAST_PROFILE_REQUIRED'; end if;
  end if;

  v_next_primary := private.delete_owned_subprofile_internal_v1(v_internal_user_id, p_profile_type);
  if p_profile_type in ('servizi-consulenze', 'creators') then
    delete from public.restricted_profile_access
    where profile_id = v_profile_id and profile_type = p_profile_type;
  end if;
  return v_next_primary;
end;
$$;


ALTER FUNCTION public.delete_owned_subprofile(p_user_id uuid, p_profile_type text) OWNER TO postgres;

-- FUNCTION: public.get_notifications_v1(uuid, integer, timestamp with time zone, bigint)
CREATE FUNCTION public.get_notifications_v1(p_user uuid, p_limit integer DEFAULT 20, p_cursor_date timestamp with time zone DEFAULT NULL::timestamp with time zone, p_cursor_id bigint DEFAULT NULL::bigint) RETURNS jsonb
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare v_items jsonb; v_cursor jsonb; v_count bigint;
begin
  if p_limit not in (0,3,20) or p_limit is null or (p_cursor_date is null) <> (p_cursor_id is null) then
    raise exception 'Invalid notification pagination' using errcode = '22023';
  end if;
  select count(*) into v_count from private.notifiche where destinatario = p_user and letto_il is null;
  with page as (
    select n.* from private.notifiche n where n.destinatario = p_user
      and (p_cursor_date is null or (n.creato_il,n.id) < (p_cursor_date,p_cursor_id))
    order by n.creato_il desc,n.id desc limit p_limit + 1
  ), shown as (select * from page order by creato_il desc,id desc limit p_limit)
  select coalesce(jsonb_agg(jsonb_build_object(
    'id',s.id::text,'type',s.tipo,'createdAt',s.creato_il,'readAt',s.letto_il,
    'actor',private.notification_display_ref(s.dati->'actor'),
    'target',private.notification_display_ref(s.dati->'target',s.tipo = 'stato_annuncio'),
    'targetKind',s.dati->'target'->>'kind','state',case when not exists(select 1 from public.annuncio where uuid=(s.dati->'target'->>'id')::uuid and s.dati->'target'->>'kind'='annuncio' and eliminato_il is not null) then s.dati->>'state' end,'info',case when not exists(select 1 from public.annuncio where uuid=(s.dati->'target'->>'id')::uuid and s.dati->'target'->>'kind'='annuncio' and eliminato_il is not null) then s.dati->>'info' end,
    'email',i.email,'phone',i.telefono) order by s.creato_il desc,s.id desc),'[]'::jsonb),
    case when (select count(*) from page) > p_limit and p_limit > 0 then
      (select jsonb_build_object('date',creato_il,'id',id::text) from shown order by creato_il,id limit 1) else null end
  into v_items,v_cursor from shown s left join private.manifestazioni_interesse i
    on i.id = s.interesse_id and i.uuid_utente_destinatario = p_user;
  return jsonb_build_object('items',v_items,'nextCursor',v_cursor,'unreadCount',v_count);
end;
$$;


ALTER FUNCTION public.get_notifications_v1(p_user uuid, p_limit integer, p_cursor_date timestamp with time zone, p_cursor_id bigint) OWNER TO postgres;

-- FUNCTION: public.get_notifications_v2(uuid, integer, timestamp with time zone, bigint, text)
CREATE FUNCTION public.get_notifications_v2(p_user uuid, p_limit integer DEFAULT 20, p_cursor_date timestamp with time zone DEFAULT NULL::timestamp with time zone, p_cursor_id bigint DEFAULT NULL::bigint, p_type text DEFAULT NULL::text) RETURNS jsonb
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare v_items jsonb; v_cursor jsonb; v_count bigint;
begin
  if p_limit not in (0,3,20) or p_limit is null or (p_cursor_date is null) <> (p_cursor_id is null) then
    raise exception 'Invalid notification pagination' using errcode = '22023';
  end if;
  if p_type is not null and p_type not in ('interesse','follower','annuncio_seguito','stato_annuncio','segnalazione','profilo_speciale','novita') then
    raise exception 'Invalid notification type' using errcode = '22023';
  end if;
  select count(*) into v_count from private.notifiche where destinatario = p_user and letto_il is null;
  with page as (
    select n.* from private.notifiche n where n.destinatario = p_user
      and (p_type is null or n.tipo = p_type)
      and (p_cursor_date is null or (n.creato_il,n.id) < (p_cursor_date,p_cursor_id))
    order by n.creato_il desc,n.id desc limit p_limit + 1
  ), shown as (select * from page order by creato_il desc,id desc limit p_limit)
  select coalesce(jsonb_agg(jsonb_build_object(
    'id',s.id::text,'type',s.tipo,'createdAt',s.creato_il,'readAt',s.letto_il,
    'actor',private.notification_display_ref(s.dati->'actor'),
    'target',private.notification_display_ref(s.dati->'target',s.tipo = 'stato_annuncio'),
    'targetKind',s.dati->'target'->>'kind','state',case when not exists(select 1 from public.annuncio where uuid=(s.dati->'target'->>'id')::uuid and s.dati->'target'->>'kind'='annuncio' and eliminato_il is not null) then s.dati->>'state' end,'info',case when not exists(select 1 from public.annuncio where uuid=(s.dati->'target'->>'id')::uuid and s.dati->'target'->>'kind'='annuncio' and eliminato_il is not null) then s.dati->>'info' end,
    'email',i.email,'phone',i.telefono) order by s.creato_il desc,s.id desc),'[]'::jsonb),
    case when (select count(*) from page) > p_limit and p_limit > 0 then
      (select jsonb_build_object('date',creato_il,'id',id::text) from shown order by creato_il,id limit 1) else null end
  into v_items,v_cursor from shown s left join private.manifestazioni_interesse i
    on i.id = s.interesse_id and i.uuid_utente_destinatario = p_user;
  return jsonb_build_object('items',v_items,'nextCursor',v_cursor,'unreadCount',v_count);
end;
$$;


ALTER FUNCTION public.get_notifications_v2(p_user uuid, p_limit integer, p_cursor_date timestamp with time zone, p_cursor_id bigint, p_type text) OWNER TO postgres;

-- FUNCTION: public.get_owned_priority_checkout_v1(uuid)
CREATE FUNCTION public.get_owned_priority_checkout_v1(p_announcement_id uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_auth_user_id uuid;
  v_result jsonb;
begin
  v_auth_user_id := (select auth.uid());
  if v_auth_user_id is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  select pg_catalog.jsonb_build_object(
    'status', 'ready',
    'announcementId', submission.announcement_id,
    'submissionId', submission.submission_id,
    'checkoutSessionId', submission.stripe_checkout_session_id,
    'checkoutStatus', submission.stripe_checkout_status,
    'paymentStatus', submission.stripe_payment_status,
    'checkoutAttempt', submission.stripe_checkout_attempt,
    'paidAt', submission.paid_at,
    'refundRequiredAt', submission.refund_required_at,
    'refundedAt', submission.refunded_at,
    'announcementStatus', announcement.stato_annuncio
  )
  into v_result
  from private.announcement_submission as submission
  join public.utente as app_user
    on app_user.utente_uuid = submission.utente_id
  join public.annuncio as announcement
    on announcement.uuid = submission.announcement_id
  where announcement.eliminato_il is null and submission.announcement_id = p_announcement_id
    and submission.requested_visibility = 'prioritario'
    and app_user.auth_user_uuid = v_auth_user_id;

  if not found then
    return pg_catalog.jsonb_build_object('status', 'not_found');
  end if;

  return v_result;
end;
$$;


ALTER FUNCTION public.get_owned_priority_checkout_v1(p_announcement_id uuid) OWNER TO postgres;

-- FUNCTION: public.get_owned_regional_publication_v1(uuid)
CREATE FUNCTION public.get_owned_regional_publication_v1(p_id uuid) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare g uuid;
begin
  select p.id into g from private.regional_publication p join public.utente u on u.utente_uuid=p.owner_id where p.id=p_id and u.auth_user_uuid=auth.uid();
  if g is null then return null; end if;
  return private.regional_publication_result(g,true);
end $$;


ALTER FUNCTION public.get_owned_regional_publication_v1(p_id uuid) OWNER TO postgres;

-- FUNCTION: public.get_profile_activity_v1(uuid[])
CREATE FUNCTION public.get_profile_activity_v1(p_ids uuid[]) RETURNS TABLE(profile_id uuid, profile_type text, last_activity timestamp with time zone)
    LANGUAGE plpgsql STABLE
    SET search_path TO ''
    AS $$
begin
  if coalesce(cardinality(p_ids),0)>200 then raise exception using errcode='22023',message='INVALID_ACTIVITY_BATCH'; end if;
  return query select a.profile_id,a.profile_type,a.last_activity from private.profile_activity a where a.profile_id=any(p_ids);
end;
$$;


ALTER FUNCTION public.get_profile_activity_v1(p_ids uuid[]) OWNER TO postgres;

-- FUNCTION: public.get_registration_email_identity_v1(text)
CREATE FUNCTION public.get_registration_email_identity_v1(p_email text) RETURNS TABLE(identity_status text, auth_user_uuid uuid)
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $_$
declare
  v_normalized_email text;
  v_auth_match_count bigint;
  v_auth_user_id uuid;
  v_email_confirmed_at timestamptz;
  v_public_user_id uuid;
  v_public_auth_user_id uuid;
  v_public_email text;
  v_registered_at timestamptz;
begin
  v_normalized_email := pg_catalog.lower(pg_catalog.btrim(p_email));

  if v_normalized_email is null
    or pg_catalog.char_length(v_normalized_email) > 254
    or v_normalized_email !~ '^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$'
  then
    raise exception using errcode = '22023', message = 'INVALID_EMAIL';
  end if;

  select pg_catalog.count(*)
  into v_auth_match_count
  from auth.users as auth_user
  where auth_user.instance_id = '00000000-0000-0000-0000-000000000000'::uuid
    and pg_catalog.lower(auth_user.email::text) = v_normalized_email
    and auth_user.aud = 'authenticated'
    and auth_user.is_sso_user = false;

  if v_auth_match_count > 1 then
    raise exception using errcode = '23505', message = 'DUPLICATE_AUTH_EMAIL';
  end if;

  select auth_user.id, auth_user.email_confirmed_at
  into v_auth_user_id, v_email_confirmed_at
  from auth.users as auth_user
  where auth_user.instance_id = '00000000-0000-0000-0000-000000000000'::uuid
    and pg_catalog.lower(auth_user.email::text) = v_normalized_email
    and auth_user.aud = 'authenticated'
    and auth_user.is_sso_user = false;

  if v_auth_user_id is null then
    if exists (
      select 1
      from public.utente as app_user
      where pg_catalog.lower(pg_catalog.btrim(app_user.indirizzo_email)) = v_normalized_email
    ) then
      raise exception using errcode = '28000', message = 'PUBLIC_USER_WITHOUT_AUTH_IDENTITY';
    end if;

    identity_status := 'new_email';
    auth_user_uuid := null;
    return next;
    return;
  end if;

  select
    app_user.utente_uuid,
    app_user.auth_user_uuid,
    app_user.indirizzo_email,
    app_user.registrato_il
  into
    v_public_user_id,
    v_public_auth_user_id,
    v_public_email,
    v_registered_at
  from public.utente as app_user
  where app_user.auth_user_uuid = v_auth_user_id;

  if v_public_user_id is null then
    select
      app_user.utente_uuid,
      app_user.auth_user_uuid,
      app_user.indirizzo_email,
      app_user.registrato_il
    into
      v_public_user_id,
      v_public_auth_user_id,
      v_public_email,
      v_registered_at
    from public.utente as app_user
    where pg_catalog.lower(pg_catalog.btrim(app_user.indirizzo_email)) = v_normalized_email;
  end if;

  if v_public_user_id is not null
    and v_public_auth_user_id is distinct from v_auth_user_id
  then
    raise exception using errcode = '28000', message = 'EMAIL_ACCOUNT_MISMATCH';
  end if;

  if v_public_email is not null
    and pg_catalog.lower(pg_catalog.btrim(v_public_email)) is distinct from v_normalized_email
  then
    raise exception using errcode = '28000', message = 'AUTH_PUBLIC_EMAIL_MISMATCH';
  end if;

  auth_user_uuid := v_auth_user_id;

  if v_registered_at is null then
    identity_status := 'recovery_required';
  elsif v_email_confirmed_at is null then
    identity_status := 'signup_pending';
  else
    identity_status := 'registered';
  end if;

  return next;
end;
$_$;


ALTER FUNCTION public.get_registration_email_identity_v1(p_email text) OWNER TO postgres;

-- COMMENT: public.FUNCTION get_registration_email_identity_v1(p_email text)
COMMENT ON FUNCTION public.get_registration_email_identity_v1(p_email text) IS 'Server-only classification of a normalized email across auth.users and public.utente.';

-- FUNCTION: public.json_array_to_object(json[])
CREATE FUNCTION public.json_array_to_object(_arr json[]) RETURNS jsonb
    LANGUAGE sql IMMUTABLE
    AS $$
  SELECT COALESCE(
    (SELECT jsonb_object_agg(p.k, p.v)
     FROM unnest(_arr) AS elem
     CROSS JOIN LATERAL jsonb_each(elem::jsonb) AS p(k, v)
    ),
    '{}'::jsonb
  );
$$;


ALTER FUNCTION public.json_array_to_object(_arr json[]) OWNER TO postgres;

-- FUNCTION: public.jsonb_array_to_object(jsonb[])
CREATE FUNCTION public.jsonb_array_to_object(_arr jsonb[]) RETURNS jsonb
    LANGUAGE sql IMMUTABLE
    AS $$
  SELECT COALESCE(
    (SELECT jsonb_object_agg(p.k, p.v)
     FROM unnest(_arr) AS elem
     CROSS JOIN LATERAL jsonb_each(elem) AS p(k, v)
    ),
    '{}'::jsonb
  );
$$;


ALTER FUNCTION public.jsonb_array_to_object(_arr jsonb[]) OWNER TO postgres;

-- FUNCTION: public.latest_regional_announcement_ids_v1()
CREATE FUNCTION public.latest_regional_announcement_ids_v1() RETURNS TABLE(id uuid)
    LANGUAGE sql STABLE
    SET search_path TO ''
    AS $$
  select uuid from (
    select distinct on(coalesce(gruppo_pubblicazione,uuid)) uuid,creato_il,coalesce(gruppo_pubblicazione,uuid) as publication
    from public.annuncio where stato_annuncio='pubblicato' and nascosto is false and profile_admin_hidden is false and privato is false and eliminato_il is null
      and tipologia_annuncio in ('annuncio_giocatore','annuncio_squadra_cerca_giocatore','annuncio_squadra_cerca_staff','annuncio_squadra_cerca_partita','annuncio_squadra_cerca_sponsor','annuncio_staff_sportivo','annuncio_arbitro','annuncio_torneo_evento','annuncio_campo_impianto','annuncio_servizi_consulenze','annuncio_creators')
    order by coalesce(gruppo_pubblicazione,uuid),regione_pubblicazione nulls last,uuid
  ) representatives order by creato_il desc nulls last,uuid desc limit 6;
$$;


ALTER FUNCTION public.latest_regional_announcement_ids_v1() OWNER TO postgres;

-- FUNCTION: public.mark_notifications_read_v1(uuid, bigint[])
CREATE FUNCTION public.mark_notifications_read_v1(p_user uuid, p_ids bigint[]) RETURNS bigint
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare v_count bigint;
begin
  if coalesce(cardinality(p_ids),0) > 20 then raise exception 'Too many notification IDs' using errcode = '22023'; end if;
  update private.notifiche set letto_il = clock_timestamp() where destinatario = p_user and id = any(p_ids) and letto_il is null;
  select count(*) into v_count from private.notifiche where destinatario = p_user and letto_il is null;
  return v_count;
end;
$$;


ALTER FUNCTION public.mark_notifications_read_v1(p_user uuid, p_ids bigint[]) OWNER TO postgres;

-- FUNCTION: public.prepare_registration(text, jsonb)
CREATE FUNCTION public.prepare_registration(p_email text, p_payload jsonb) RETURNS uuid
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $_$
declare
  v_code text;
begin
  v_code := nullif(pg_catalog.upper(pg_catalog.btrim(p_payload ->> 'inviteCode')), '');
  if v_code is not null and (
    v_code !~ '^[0-9A-F]{16}$'
    or not exists (
      select 1 from public.utente as inviter
      where inviter.codice_invito = v_code
        and inviter.registrato_il is not null
        and pg_catalog.lower(pg_catalog.btrim(inviter.indirizzo_email))
          is distinct from pg_catalog.lower(pg_catalog.btrim(p_email))
    )
  ) then
    raise exception using errcode = '22023', message = 'INVALID_INVITATION_CODE';
  end if;

  return public.prepare_registration_core_v1(p_email, p_payload);
end;
$_$;


ALTER FUNCTION public.prepare_registration(p_email text, p_payload jsonb) OWNER TO postgres;

-- FUNCTION: public.prepare_registration_core_v1(text, jsonb)
CREATE FUNCTION public.prepare_registration_core_v1(p_email text, p_payload jsonb) RETURNS uuid
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare
  v_token uuid;
  v_selected jsonb;
  v_profiles jsonb;
  v_primary text;
  v_selected_count integer;
  v_registrable_count integer;
begin
  if p_email is null
     or lower(btrim(p_email)) <> p_email
     or char_length(p_email) not between 3 and 254 then
    raise exception using errcode = '22023', message = 'invalid registration email';
  end if;

  if p_payload is null
     or jsonb_typeof(p_payload) <> 'object'
     or p_payload ->> 'version' <> '1' then
    raise exception using errcode = '22023', message = 'invalid registration payload';
  end if;

  v_selected := p_payload -> 'selectedProfileTypes';
  v_profiles := p_payload -> 'profiles';
  v_primary := p_payload ->> 'primaryProfileType';

  if jsonb_typeof(v_selected) <> 'array'
     or jsonb_typeof(v_profiles) <> 'array' then
    raise exception using errcode = '22023', message = 'invalid registration collections';
  end if;

  v_selected_count := jsonb_array_length(v_selected);
  if v_selected_count not between 1 and 5 then
    raise exception using errcode = '22023', message = 'invalid registration profile count';
  end if;

  if exists (
    select 1
    from jsonb_array_elements_text(v_selected) as selected(profile_type)
    where selected.profile_type not in (
      'giocatore', 'squadra', 'staff-sportivo', 'servizi-consulenze',
      'arbitro', 'creators', 'torneo-evento', 'campi-impianti-sportivi'
    )
  ) or (
    select count(distinct selected.profile_type)
    from jsonb_array_elements_text(v_selected) as selected(profile_type)
  ) <> v_selected_count then
    raise exception using errcode = '22023', message = 'invalid or duplicate registration profile type';
  end if;

  if v_primary is null or v_primary not in (
    'giocatore', 'squadra', 'staff-sportivo', 'arbitro',
    'torneo-evento', 'campi-impianti-sportivi'
  ) or not (v_selected ? v_primary) then
    raise exception using errcode = '22023', message = 'invalid primary profile type';
  end if;

  select count(*)::integer
  into v_registrable_count
  from jsonb_array_elements_text(v_selected) as selected(profile_type)
  where selected.profile_type in (
    'giocatore', 'squadra', 'staff-sportivo', 'arbitro',
    'torneo-evento', 'campi-impianti-sportivi'
  );

  if v_registrable_count = 0
     or jsonb_array_length(v_profiles) <> v_registrable_count
     or exists (
       select 1
       from jsonb_array_elements(v_profiles) as profile(value)
       where jsonb_typeof(profile.value) <> 'object'
          or profile.value ->> 'type' not in (
            'giocatore', 'squadra', 'staff-sportivo', 'arbitro',
            'torneo-evento', 'campi-impianti-sportivi'
          )
          or jsonb_typeof(profile.value -> 'draft') <> 'object'
          or jsonb_typeof(profile.value -> 'locations') <> 'array'
     )
     or (
       select count(distinct profile.value ->> 'type')
       from jsonb_array_elements(v_profiles) as profile(value)
     ) <> v_registrable_count
     or exists (
       select selected.profile_type
       from jsonb_array_elements_text(v_selected) as selected(profile_type)
       where selected.profile_type in (
         'giocatore', 'squadra', 'staff-sportivo', 'arbitro',
         'torneo-evento', 'campi-impianti-sportivi'
       )
       except
       select profile.value ->> 'type'
       from jsonb_array_elements(v_profiles) as profile(value)
     ) then
    raise exception using errcode = '22023', message = 'registration profiles do not match selection';
  end if;

  delete from private.registration_intent
  where expires_at <= now();

  insert into private.registration_intent (normalized_email, payload)
  values (p_email, p_payload)
  returning token into v_token;

  return v_token;
end;
$$;


ALTER FUNCTION public.prepare_registration_core_v1(p_email text, p_payload jsonb) OWNER TO postgres;

-- FUNCTION: public.publish_announcement_core_v1(uuid, jsonb, text, text)
CREATE FUNCTION public.publish_announcement_core_v1(p_submission_id uuid, p_payload jsonb, p_terms_version text, p_privacy_version text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $_$
declare
  v_existing private.announcement_submission%rowtype;
  v_existing_auth_user_id uuid;
  v_auth_user_id uuid;
  v_utente_id uuid;
  v_utente_auth_user_id uuid;
  v_utente_email text;
  v_registered_at timestamptz;
  v_is_anonymous boolean;
  v_db_email text;
  v_jwt_email text;
  v_normalized_email text;
  v_contact_email text;
  v_contact_phone text;
  v_contact_role text;
  v_email_confirmed_at timestamptz;
  v_profile_id uuid;
  v_profile_type text;
  v_announcement_type text;
  v_announcement_id uuid;
  v_last_anonymous_publish timestamptz;
  v_now timestamptz := pg_catalog.statement_timestamp();
  v_detail jsonb;
  v_profile_sports text[];
  v_profile_roles jsonb;
  v_profile_figures text[];
  v_profile_experiences jsonb;
  v_profile_availability text;
begin
  if p_submission_id is null
    or p_payload is null
    or pg_catalog.jsonb_typeof(p_payload) <> 'object'
    or pg_catalog.pg_column_size(p_payload) > 256000
    or not private.publish_object_has_only_keys(
      p_payload,
      array[
        'profile_type',
        'announcement_type',
        'profile_draft',
        'profile_locations',
        'detail',
        'announcement_locations',
        'contacts'
      ],
      array[
        'profile_type',
        'announcement_type',
        'profile_draft',
        'profile_locations',
        'detail',
        'announcement_locations',
        'contacts'
      ]
    )
    -- These values are consent-receipt evidence, so callers cannot choose
    -- arbitrary versions by invoking the authenticated RPC directly.
    or p_terms_version is distinct from '2026-09-23'
    or p_privacy_version is distinct from '2026-09-23' then
    raise exception using errcode = '22023', message = 'INVALID_PUBLISH_PAYLOAD';
  end if;

  v_profile_type := p_payload ->> 'profile_type';
  v_announcement_type := p_payload ->> 'announcement_type';
  v_detail := p_payload -> 'detail';

  if v_profile_type is null
    or v_announcement_type is null
    or v_profile_type not in (
    'giocatore',
    'squadra',
    'staff-sportivo',
    'arbitro',
    'torneo-evento',
    'campi-impianti-sportivi',
    'creators', 'servizi-consulenze') then
    raise exception using errcode = '22023', message = 'PROFILE_TYPE_UNAVAILABLE';
  end if;

  if not (
    (v_profile_type = 'giocatore' and v_announcement_type = 'annuncio_giocatore')
    or (v_profile_type = 'squadra' and v_announcement_type in (
      'annuncio_squadra_cerca_giocatore',
      'annuncio_squadra_cerca_staff',
      'annuncio_squadra_cerca_partita',
      'annuncio_squadra_cerca_sponsor'
    ))
    or (v_profile_type = 'staff-sportivo' and v_announcement_type = 'annuncio_staff_sportivo')
    or (v_profile_type = 'arbitro' and v_announcement_type = 'annuncio_arbitro')
    or (v_profile_type = 'torneo-evento' and v_announcement_type = 'annuncio_torneo_evento')
    or (v_profile_type = 'campi-impianti-sportivi' and v_announcement_type = 'annuncio_campo_impianto')
    or (v_profile_type = 'creators' and v_announcement_type = 'annuncio_creators')
    or (v_profile_type = 'servizi-consulenze' and v_announcement_type = 'annuncio_servizi_consulenze')
  ) or v_detail is null
    or pg_catalog.jsonb_typeof(v_detail) <> 'object'
    or pg_catalog.pg_column_size(v_detail) > 128000
    or (v_announcement_type <> 'annuncio_squadra_cerca_sponsor' and not private.publish_locations_are_valid(p_payload -> 'announcement_locations'))
    or not private.publish_object_has_only_keys(
      p_payload -> 'contacts',
      array['email', 'phone', 'contactRole'],
      array['email', 'phone', 'contactRole']
    )
    or pg_catalog.jsonb_typeof(p_payload -> 'contacts' -> 'email') not in ('string', 'null')
    or pg_catalog.jsonb_typeof(p_payload -> 'contacts' -> 'phone') not in ('string', 'null')
    or pg_catalog.jsonb_typeof(p_payload -> 'contacts' -> 'contactRole') not in ('string', 'null') then
    raise exception using errcode = '22023', message = 'INVALID_PUBLISH_PAYLOAD';
  end if;

  v_contact_email := nullif(
    pg_catalog.lower(pg_catalog.btrim(p_payload -> 'contacts' ->> 'email')),
    ''
  );
  v_contact_phone := nullif(pg_catalog.btrim(p_payload -> 'contacts' ->> 'phone'), '');
  v_contact_role := nullif(pg_catalog.btrim(p_payload -> 'contacts' ->> 'contactRole'), '');
  if not private.publish_text_is_valid(v_contact_role, false, 120) then
    raise exception using errcode = '22023', message = 'INVALID_PUBLISH_PAYLOAD';
  end if;
  if v_contact_role is not null and v_contact_email is null and v_contact_phone is null then
    raise exception using errcode = '22023', message = 'INVALID_PUBLISH_PAYLOAD';
  end if;

  if (
      v_contact_email is not null
      and (
        not private.publish_text_is_valid(v_contact_email, true, 254)
        or v_contact_email !~ '^[^@[:space:]]+@[^@[:space:]]+[.][^@[:space:]]+$'
      )
    )
    or (
      v_contact_phone is not null
      and (
        pg_catalog.char_length(v_contact_phone) > 40
        or v_contact_phone !~ '^[+0-9().[:space:]-]+$'
        or pg_catalog.char_length(pg_catalog.regexp_replace(v_contact_phone, '[^0-9]', '', 'g')) not between 6 and 20
      )
    ) then
    raise exception using errcode = '22023', message = 'INVALID_PUBLISH_PAYLOAD';
  end if;

  if (
    case v_announcement_type
    when 'annuncio_giocatore' then
      not private.publish_text_array_is_valid(v_detail -> 'categorie_ricercate', true)
      or not private.publish_text_is_valid(v_detail ->> 'descrizione_aggiuntiva', false, 5000)
    when 'annuncio_squadra_cerca_giocatore' then
      not private.publish_text_array_is_valid(v_detail -> 'ruoli_principali', true)
      or not private.publish_text_array_is_valid(v_detail -> 'ruoli_secondari')
      or not private.publish_text_array_is_valid(v_detail -> 'annate_ricercate')
      or not private.publish_text_is_valid(v_detail ->> 'stagione', false, 80)
      or not private.publish_text_is_valid(v_detail ->> 'descrizione_aggiuntiva', false, 5000)
    when 'annuncio_squadra_cerca_staff' then
      not private.publish_text_is_valid(v_detail ->> 'figura_ricercata', true, 160)
      or not private.publish_text_is_valid(v_detail ->> 'settore', false, 160)
      or not private.publish_text_is_valid(v_detail ->> 'requisiti', true, 5000)
      or not private.publish_text_is_valid(v_detail ->> 'descrizione_aggiuntiva', false, 5000)
      or (
        nullif(pg_catalog.btrim(v_detail ->> 'compenso_mensile'), '') is not null
        and pg_catalog.btrim(v_detail ->> 'compenso_mensile') !~ '^[0-9]{1,8}([.][0-9]{1,2})?$'
      )
      or (
        nullif(pg_catalog.btrim(v_detail ->> 'periodo_dal'), '') is not null
        and pg_catalog.btrim(v_detail ->> 'periodo_dal') !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
      )
      or (
        nullif(pg_catalog.btrim(v_detail ->> 'periodo_al'), '') is not null
        and pg_catalog.btrim(v_detail ->> 'periodo_al') !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
      )
      or (
        nullif(pg_catalog.btrim(v_detail ->> 'periodo_dal'), '') is not null
        and nullif(pg_catalog.btrim(v_detail ->> 'periodo_al'), '') is not null
        and (v_detail ->> 'periodo_dal') > (v_detail ->> 'periodo_al')
      )
    when 'annuncio_squadra_cerca_partita' then
      not private.publish_text_array_is_valid(v_detail -> 'categorie_avversario', true, 1, 160)
      or not private.publish_text_is_valid(v_detail ->> 'disponibilita_trasferta', false, 40)
      or not private.publish_text_is_valid(v_detail ->> 'descrizione_aggiuntiva', false, 5000)
      or (
        nullif(pg_catalog.btrim(v_detail ->> 'periodo_dal'), '') is not null
        and pg_catalog.btrim(v_detail ->> 'periodo_dal') !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
      )
      or (
        nullif(pg_catalog.btrim(v_detail ->> 'periodo_al'), '') is not null
        and pg_catalog.btrim(v_detail ->> 'periodo_al') !~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
      )
      or (
        nullif(pg_catalog.btrim(v_detail ->> 'periodo_dal'), '') is not null
        and nullif(pg_catalog.btrim(v_detail ->> 'periodo_al'), '') is not null
        and (v_detail ->> 'periodo_dal') > (v_detail ->> 'periodo_al')
      )
      or (
        (nullif(pg_catalog.btrim(v_detail ->> 'orario_dalle'), '') is null)
        <> (nullif(pg_catalog.btrim(v_detail ->> 'orario_alle'), '') is null)
      )
      or (
        nullif(pg_catalog.btrim(v_detail ->> 'orario_dalle'), '') is not null
        and pg_catalog.btrim(v_detail ->> 'orario_dalle') !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'
      )
      or (
        nullif(pg_catalog.btrim(v_detail ->> 'orario_alle'), '') is not null
        and pg_catalog.btrim(v_detail ->> 'orario_alle') !~ '^([01][0-9]|2[0-3]):[0-5][0-9]$'
      )
    when 'annuncio_squadra_cerca_sponsor' then
      not private.publish_text_is_valid(v_detail ->> 'categoria_settore', true, 160)
      or not private.publish_text_is_valid(v_detail ->> 'supporto_cercato', false, 5000)
      or not private.publish_text_is_valid(v_detail ->> 'offerta_fornita', true, 5000)
      or not private.publish_text_is_valid(v_detail ->> 'descrizione_aggiuntiva', false, 5000)
    when 'annuncio_staff_sportivo' then
      not private.publish_text_array_is_valid(v_detail -> 'tipologie_sport', true)
      or not private.publish_text_array_is_valid(v_detail -> 'categorie_ricercate')
      or not private.publish_text_is_valid(v_detail ->> 'disponibilita_spostamento', false, 40)
      or not private.publish_text_is_valid(v_detail ->> 'descrizione_aggiuntiva', false, 5000)
    when 'annuncio_arbitro' then
      not private.publish_text_array_is_valid(v_detail -> 'tipologie_sport', true)
      or not private.publish_text_array_is_valid(v_detail -> 'categorie_ricercate')
      or not private.publish_text_is_valid(v_detail ->> 'automunito', false, 40)
      or not private.publish_text_is_valid(v_detail ->> 'disponibilita_spostamento', false, 40)
      or not private.publish_text_is_valid(v_detail ->> 'descrizione_aggiuntiva', false, 5000)
    when 'annuncio_servizi_consulenze' then
      not case when pg_catalog.jsonb_typeof(v_detail -> 'figura_professionale') = 'array'
        then pg_catalog.jsonb_array_length(v_detail -> 'figura_professionale') > 0
        else false end
      or not private.publish_text_array_is_valid(v_detail -> 'figura_professionale')
      or not private.publish_text_is_valid(v_detail ->> 'specializzazione', false, 160)
      or not private.publish_text_is_valid(v_detail ->> 'presentazione_servizi', true, 5000)
      or not private.publish_text_is_valid(v_detail ->> 'descrizione_aggiuntiva', false, 5000)
      or not private.publish_text_array_is_valid(coalesce(v_detail -> 'tipologie_sport', '[]'::jsonb))
    when 'annuncio_creators' then
      not private.publish_text_is_valid(v_detail ->> 'titolo_post', true, 160)
      or not private.publish_text_is_valid(v_detail ->> 'descrizione_post', false, 5000)
    when 'annuncio_torneo_evento' then
      not private.publish_text_is_valid(v_detail ->> 'nome_evento', true, 160)
      or not private.publish_text_array_is_valid(v_detail -> 'tipologie_sport', true)
      or not private.publish_text_is_valid(v_detail ->> 'modalita_iscrizione', false, 40)
      or not private.publish_text_is_valid(v_detail ->> 'descrizione_aggiuntiva', false, 5000)
      or coalesce(nullif(pg_catalog.btrim(v_detail ->> 'tipo_partecipazione'), ''), '')
        not in ('giocatore', 'squadra')
      or (
        nullif(pg_catalog.btrim(v_detail ->> 'annate_ammesse_da'), '') is not null
        and pg_catalog.btrim(v_detail ->> 'annate_ammesse_da') !~ '^[0-9]{4}$'
      )
      or (
        nullif(pg_catalog.btrim(v_detail ->> 'annate_ammesse_a'), '') is not null
        and pg_catalog.btrim(v_detail ->> 'annate_ammesse_a') !~ '^[0-9]{4}$'
      )
      or (
        nullif(pg_catalog.btrim(v_detail ->> 'annate_ammesse_da'), '') is not null
        and nullif(pg_catalog.btrim(v_detail ->> 'annate_ammesse_a'), '') is not null
        and (v_detail ->> 'annate_ammesse_da') > (v_detail ->> 'annate_ammesse_a')
      )
      or (
        nullif(pg_catalog.btrim(v_detail ->> 'numero_squadre'), '') is not null
        and pg_catalog.btrim(v_detail ->> 'numero_squadre') !~ '^[1-9][0-9]{0,5}$'
      )
      or (
        nullif(pg_catalog.btrim(v_detail ->> 'costo_partecipazione'), '') is not null
        and pg_catalog.btrim(v_detail ->> 'costo_partecipazione') !~ '^[0-9]{1,8}([.][0-9]{1,2})?$'
      )
      or not private.publish_prizes_are_valid(v_detail -> 'lista_premi_trofei')
    when 'annuncio_campo_impianto' then
      not private.publish_text_array_is_valid(v_detail -> 'tipologie_sport', true)
      or not private.publish_text_is_valid(v_detail ->> 'orari', false, 5000)
      or not private.publish_text_is_valid(v_detail ->> 'servizi_inclusi', false, 5000)
      or not private.publish_text_is_valid(v_detail ->> 'descrizione_aggiuntiva', false, 5000)
      or (
        nullif(pg_catalog.btrim(v_detail ->> 'costo_partenza'), '') is not null
        and pg_catalog.btrim(v_detail ->> 'costo_partenza') !~ '^[0-9]{1,8}([.][0-9]{1,2})?$'
      )
      else true
    end
  ) then
    raise exception using errcode = '22023', message = 'INVALID_PUBLISH_PAYLOAD';
  end if;

  v_auth_user_id := (select auth.uid());
  if v_auth_user_id is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  select
    pg_catalog.lower(pg_catalog.btrim(auth_user.email)),
    auth_user.email_confirmed_at
  into v_db_email, v_email_confirmed_at
  from auth.users as auth_user
  where auth_user.id = v_auth_user_id;

  if not found
    or not private.publish_text_is_valid(v_db_email, true, 254)
    or v_email_confirmed_at is null then
    raise exception using errcode = '28000', message = 'EMAIL_VERIFICATION_REQUIRED';
  end if;

  v_normalized_email := v_db_email;
  v_jwt_email := pg_catalog.lower(pg_catalog.btrim((select auth.jwt()) ->> 'email'));
  if v_jwt_email is distinct from v_db_email then
    raise exception using errcode = '28000', message = 'EMAIL_ACCOUNT_MISMATCH';
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('publish-submission:' || p_submission_id::text, 0)
  );

  select *
  into v_existing
  from private.announcement_submission
  where submission_id = p_submission_id;

  if found then
    select public_user.auth_user_uuid
    into v_existing_auth_user_id
    from public.utente as public_user
    where public_user.utente_uuid = v_existing.utente_id;

    if v_existing_auth_user_id is distinct from v_auth_user_id then
      raise exception using errcode = '22023', message = 'SUBMISSION_ID_CONFLICT';
    end if;

    -- Keep the submission receipt after an announcement is deleted: it is both
    -- the idempotency key and the source of the anonymous 24-hour limit.
    if v_existing.announcement_id is null then
      raise exception using errcode = '55000', message = 'SUBMISSION_ALREADY_CONSUMED';
    end if;

    return pg_catalog.jsonb_build_object(
      'status', 'success',
      'announcementId', v_existing.announcement_id,
      'idempotent', true
    );
  end if;

  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended('utente-email:' || v_normalized_email, 0)
  );

  select
    public_user.utente_uuid,
    public_user.auth_user_uuid,
    public_user.indirizzo_email,
    public_user.registrato_il
  into
    v_utente_id,
    v_utente_auth_user_id,
    v_utente_email,
    v_registered_at
  from public.utente as public_user
  where public_user.auth_user_uuid = v_auth_user_id
  for update;

  if found then
    if pg_catalog.lower(pg_catalog.btrim(v_utente_email)) is distinct from v_normalized_email
      or exists (
        select 1
        from public.utente as duplicate_email_user
        where pg_catalog.lower(pg_catalog.btrim(duplicate_email_user.indirizzo_email)) = v_normalized_email
          and duplicate_email_user.utente_uuid <> v_utente_id
      ) then
      raise exception using errcode = '28000', message = 'EMAIL_ACCOUNT_MISMATCH';
    end if;
  else
    select
      public_user.utente_uuid,
      public_user.auth_user_uuid,
      public_user.indirizzo_email,
      public_user.registrato_il
    into
      v_utente_id,
      v_utente_auth_user_id,
      v_utente_email,
      v_registered_at
    from public.utente as public_user
    where pg_catalog.lower(pg_catalog.btrim(public_user.indirizzo_email)) = v_normalized_email
    for update;

    if found then
      if v_utente_auth_user_id is not null
        and v_utente_auth_user_id is distinct from v_auth_user_id then
        raise exception using errcode = '28000', message = 'EMAIL_ACCOUNT_MISMATCH';
      end if;

      update public.utente
      set
        auth_user_uuid = v_auth_user_id,
        indirizzo_email = v_normalized_email,
        ultima_modifica_il = v_now
      where utente_uuid = v_utente_id
      returning registrato_il into v_registered_at;
    else
      insert into public.utente (
        auth_user_uuid,
        indirizzo_email,
        tipologia_utente,
        creato_il,
        ultima_modifica_il,
        registrato_il
      ) values (
        v_auth_user_id,
        v_normalized_email,
        'Utente',
        v_now,
        v_now,
        null
      )
      returning utente_uuid, registrato_il
      into v_utente_id, v_registered_at;
    end if;
  end if;

  v_is_anonymous := v_registered_at is null;

  if v_is_anonymous and v_contact_email is null and v_contact_phone is null then
    raise exception using errcode = '22023', message = 'INVALID_PUBLISH_PAYLOAD';
  end if;

  if v_is_anonymous then
    select pg_catalog.max(submission.created_at)
    into v_last_anonymous_publish
    from private.announcement_submission as submission
    where submission.anonymous_at_publish
      and submission.normalized_email = v_normalized_email
      and submission.created_at > v_now - interval '24 hours';

    if v_last_anonymous_publish is not null then
      return pg_catalog.jsonb_build_object(
        'status', 'rate_limited',
        'retryAt', v_last_anonymous_publish + interval '24 hours'
      );
    end if;

    v_profile_id := private.create_anonymous_publish_profile(
      v_profile_type,
      p_payload -> 'profile_draft',
      p_payload -> 'profile_locations'
    );
  else
    select uuid
    into v_profile_id
    from public.profilo
    where uuid_utente = v_utente_id
      and nascosto = false
    for share;

    if v_profile_id is null then
      raise exception using errcode = 'P0001', message = 'PROFILE_NOT_ENABLED';
    end if;
  end if;

  case v_profile_type
    when 'giocatore' then
      select tipologie_sport, ruoli_sport
      into v_profile_sports, v_profile_roles
      from public.profilo_giocatore
      where uuid_profilo = v_profile_id and nascosto = false
      for share;
      if not found
        or not private.publish_text_array_is_valid(pg_catalog.to_jsonb(v_profile_sports), true)
        or pg_catalog.jsonb_typeof(v_profile_roles) <> 'object'
        or not private.publish_text_array_is_valid(v_profile_roles -> 'principali', true)
        or not private.publish_text_array_is_valid(v_profile_roles -> 'specifici') then
        raise exception using errcode = 'P0001', message = 'PROFILE_NOT_ENABLED';
      end if;
    when 'squadra' then
      select tipologie_sport
      into v_profile_sports
      from public.profilo_squadra
      where uuid_profilo = v_profile_id and nascosto = false
      for share;
      if not found
        or not private.publish_text_array_is_valid(pg_catalog.to_jsonb(v_profile_sports), true) then
        raise exception using errcode = 'P0001', message = 'PROFILE_NOT_ENABLED';
      end if;
    when 'staff-sportivo' then
      select figure_professionali, storico_esperienze, disponibilita
      into v_profile_figures, v_profile_experiences, v_profile_availability
      from public.profilo_staff_sportivo
      where uuid_profilo = v_profile_id and nascosto = false
      for share;
      if not found
        or not private.publish_text_array_is_valid(pg_catalog.to_jsonb(v_profile_figures), true) then
        raise exception using errcode = 'P0001', message = 'PROFILE_NOT_ENABLED';
      end if;
    when 'arbitro' then
      select storico_esperienze, disponibilita
      into v_profile_experiences, v_profile_availability
      from public.profilo_arbitro
      where uuid_profilo = v_profile_id and nascosto = false
      for share;
      if not found then
        raise exception using errcode = 'P0001', message = 'PROFILE_NOT_ENABLED';
      end if;
    when 'servizi-consulenze' then
      perform 1 from public.profilo_servizi_consulenze
      where uuid_profilo = v_profile_id and nascosto = false
      for share;
      if not found then raise exception using errcode = 'P0001', message = 'PROFILE_NOT_ENABLED'; end if;
    when 'creators' then
      perform 1
      from public.profilo_creator
      where uuid_profilo = v_profile_id
        and nascosto = false
        and nullif(pg_catalog.btrim(nome_creator), '') is not null
      for share;
      if not found then
        raise exception using errcode = 'P0001', message = 'PROFILE_NOT_ENABLED';
      end if;
    when 'torneo-evento' then
      perform 1
      from public.profilo_torneo_evento
      where uuid_profilo = v_profile_id and nascosto = false
      for share;
      if not found then
        raise exception using errcode = 'P0001', message = 'PROFILE_NOT_ENABLED';
      end if;
    when 'campi-impianti-sportivi' then
      perform 1
      from public.profilo_campi_impianti
      where uuid_profilo = v_profile_id and nascosto = false
      for share;
      if not found then
        raise exception using errcode = 'P0001', message = 'PROFILE_NOT_ENABLED';
      end if;
  end case;

  insert into public.annuncio (
    autore_annuncio,
    creato_da,
    creato_il,
    info_stato_annuncio,
    livello_annuncio,
    nascosto,
    privato,
    stato_annuncio,
    tipologia_annuncio,
    ultima_modifica_da,
    ultima_modifica_il
  ) values (
    v_profile_id,
    v_utente_id,
    v_now,
    'Annuncio ricevuto e in attesa di revisione.',
    'gratuito',
    false,
    false,
    'in_revisione',
    v_announcement_type,
    v_utente_id,
    v_now
  )
  returning uuid into v_announcement_id;

  case v_announcement_type
    when 'annuncio_giocatore' then
      insert into public.annuncio_giocatore (
        uuid_annuncio, tipologie_sport, ruoli_principali, ruoli_secondari,
        descrizione_aggiuntiva
      ) values (
        v_announcement_id,
        coalesce(v_profile_sports, array[]::text[]),
        array(select jsonb_array_elements_text(coalesce(v_profile_roles -> 'principali', '[]'::jsonb))),
        array(select jsonb_array_elements_text(coalesce(v_profile_roles -> 'specifici', '[]'::jsonb))),
        v_detail ->> 'descrizione_aggiuntiva'
      );

    when 'annuncio_squadra_cerca_giocatore' then
      insert into public.annuncio_squadra_cerca_giocatore (
        uuid_annuncio, tipologie_sport, ruoli_principali, ruoli_secondari,
        annate_ricercate, stagione, descrizione_aggiuntiva
      ) values (
        v_announcement_id,
        coalesce(v_profile_sports, array[]::text[]),
        array(select jsonb_array_elements_text(coalesce(v_detail -> 'ruoli_principali', '[]'::jsonb))),
        array(select jsonb_array_elements_text(coalesce(v_detail -> 'ruoli_secondari', '[]'::jsonb))),
        array(select jsonb_array_elements_text(coalesce(v_detail -> 'annate_ricercate', '[]'::jsonb))),
        v_detail ->> 'stagione',
        v_detail ->> 'descrizione_aggiuntiva'
      );

    when 'annuncio_squadra_cerca_staff' then
      insert into public.annuncio_squadra_cerca_staff (
        uuid_annuncio, figura_ricercata, settore, compenso_mensile,
        requisiti, periodo_dal, periodo_al, descrizione_aggiuntiva
      ) values (
        v_announcement_id,
        v_detail ->> 'figura_ricercata',
        v_detail ->> 'settore',
        nullif(pg_catalog.btrim(v_detail ->> 'compenso_mensile'), '')::numeric,
        v_detail ->> 'requisiti',
        nullif(pg_catalog.btrim(v_detail ->> 'periodo_dal'), '')::date,
        nullif(pg_catalog.btrim(v_detail ->> 'periodo_al'), '')::date,
        v_detail ->> 'descrizione_aggiuntiva'
      );

    when 'annuncio_squadra_cerca_partita' then
      insert into public.annuncio_squadra_cerca_partita (
        uuid_annuncio, categorie_avversario, periodo_dal, periodo_al,
        orario_dalle, orario_alle, disponibilita_trasferta,
        descrizione_aggiuntiva
      ) values (
        v_announcement_id,
        array(select jsonb_array_elements_text(coalesce(v_detail -> 'categorie_avversario', '[]'::jsonb))),
        nullif(pg_catalog.btrim(v_detail ->> 'periodo_dal'), '')::date,
        nullif(pg_catalog.btrim(v_detail ->> 'periodo_al'), '')::date,
        nullif(pg_catalog.btrim(v_detail ->> 'orario_dalle'), '')::time,
        nullif(pg_catalog.btrim(v_detail ->> 'orario_alle'), '')::time,
        v_detail ->> 'disponibilita_trasferta',
        v_detail ->> 'descrizione_aggiuntiva'
      );

    when 'annuncio_squadra_cerca_sponsor' then
      insert into public.annuncio_squadra_cerca_sponsor (
        uuid_annuncio, categoria_settore, supporto_cercato,
        offerta_fornita, descrizione_aggiuntiva
      ) values (
        v_announcement_id,
        v_detail ->> 'categoria_settore',
        v_detail ->> 'supporto_cercato',
        v_detail ->> 'offerta_fornita',
        v_detail ->> 'descrizione_aggiuntiva'
      );

    when 'annuncio_staff_sportivo' then
      insert into public.annuncio_staff_sportivo (
        uuid_annuncio, tipologie_sport, figure_professionali,
        categorie_ricercate, descrizione_aggiuntiva, lista_esperienze,
        disponibilita_occupazione, disponibilita_spostamento
      ) values (
        v_announcement_id,
        array(select jsonb_array_elements_text(coalesce(v_detail -> 'tipologie_sport', '[]'::jsonb))),
        coalesce(v_profile_figures, array[]::text[]),
        array(select jsonb_array_elements_text(coalesce(v_detail -> 'categorie_ricercate', '[]'::jsonb))),
        v_detail ->> 'descrizione_aggiuntiva',
        v_profile_experiences,
        v_profile_availability,
        v_detail ->> 'disponibilita_spostamento'
      );

    when 'annuncio_arbitro' then
      insert into public.annuncio_arbitro (
        uuid_annuncio, tipologie_sport, categorie_ricercate,
        descrizione_aggiuntiva, lista_esperienze, disponibilita_occupazione,
        disponibilita_spostamento, automunito
      ) values (
        v_announcement_id,
        array(select jsonb_array_elements_text(coalesce(v_detail -> 'tipologie_sport', '[]'::jsonb))),
        array(select jsonb_array_elements_text(coalesce(v_detail -> 'categorie_ricercate', '[]'::jsonb))),
        v_detail ->> 'descrizione_aggiuntiva',
        v_profile_experiences,
        v_profile_availability,
        v_detail ->> 'disponibilita_spostamento',
        v_detail ->> 'automunito'
      );

    when 'annuncio_servizi_consulenze' then
      insert into public.annuncio_servizi_consulenze (
        uuid_annuncio, figura_professionale, specializzazione,
        presentazione_servizi, tipologie_sport, descrizione_aggiuntiva
      ) values (
        v_announcement_id,
        array(select pg_catalog.jsonb_array_elements_text(v_detail -> 'figura_professionale')),
        v_detail ->> 'specializzazione',
        v_detail ->> 'presentazione_servizi',
        v_detail -> 'tipologie_sport',
        v_detail ->> 'descrizione_aggiuntiva'
      );
    when 'annuncio_creators' then
      insert into public.annuncio_creator (
        uuid_annuncio, titolo_post, descrizione_post
      ) values (
        v_announcement_id,
        v_detail ->> 'titolo_post',
        v_detail ->> 'descrizione_post'
      );

    when 'annuncio_torneo_evento' then
      insert into public.annuncio_torneo_evento (
        uuid_annuncio, nome_evento, tipologie_sport, modalita_iscrizione,
        annate_ammesse_da, annate_ammesse_a, numero_squadre,
        costo_partecipazione, tipo_partecipazione, lista_premi_trofei,
        descrizione_aggiuntiva
      ) values (
        v_announcement_id,
        v_detail ->> 'nome_evento',
        array(select jsonb_array_elements_text(coalesce(v_detail -> 'tipologie_sport', '[]'::jsonb))),
        v_detail ->> 'modalita_iscrizione',
        nullif(pg_catalog.btrim(v_detail ->> 'annate_ammesse_da'), ''),
        nullif(pg_catalog.btrim(v_detail ->> 'annate_ammesse_a'), ''),
        nullif(pg_catalog.btrim(v_detail ->> 'numero_squadre'), '')::integer,
        nullif(pg_catalog.btrim(v_detail ->> 'costo_partecipazione'), '')::numeric,
        v_detail ->> 'tipo_partecipazione',
        v_detail -> 'lista_premi_trofei',
        v_detail ->> 'descrizione_aggiuntiva'
      );

    when 'annuncio_campo_impianto' then
      insert into public.annuncio_campo_impianto (
        uuid_annuncio, tipologie_sport, orari, costo_partenza,
        servizi_inclusi, descrizione_aggiuntiva
      ) values (
        v_announcement_id,
        array(select jsonb_array_elements_text(coalesce(v_detail -> 'tipologie_sport', '[]'::jsonb))),
        case
          when nullif(pg_catalog.btrim(v_detail ->> 'orari'), '') is null then null
          else jsonb_build_object('descrizione', v_detail ->> 'orari')
        end,
        nullif(pg_catalog.btrim(v_detail ->> 'costo_partenza'), '')::numeric,
        v_detail ->> 'servizi_inclusi',
        v_detail ->> 'descrizione_aggiuntiva'
      );
  end case;

  insert into public.localita_annuncio (uuid_annuncio, regione, citta)
  select
    v_announcement_id,
    pg_catalog.btrim(location.value ->> 'regione'),
    nullif(pg_catalog.btrim(location.value ->> 'citta'), '')
  from pg_catalog.jsonb_array_elements(p_payload -> 'announcement_locations') as location(value) where v_announcement_type <> 'annuncio_squadra_cerca_sponsor';

  if v_contact_email is not null then
    insert into public.contatto_annuncio (uuid_annuncio, tipo, valore, referente)
    values (v_announcement_id, 'email', v_contact_email, v_contact_role);
  end if;

  if v_contact_phone is not null then
    insert into public.contatto_annuncio (uuid_annuncio, tipo, valore, referente)
    values (v_announcement_id, 'telefono', v_contact_phone, v_contact_role);
  end if;

  insert into private.announcement_submission (
    submission_id,
    announcement_id,
    utente_id,
    normalized_email,
    anonymous_at_publish,
    terms_version,
    privacy_version,
    data_confirmed_at,
    terms_accepted_at,
    privacy_accepted_at,
    created_at
  ) values (
    p_submission_id,
    v_announcement_id,
    v_utente_id,
    v_normalized_email,
    v_is_anonymous,
    pg_catalog.btrim(p_terms_version),
    pg_catalog.btrim(p_privacy_version),
    v_now,
    v_now,
    v_now,
    v_now
  );

  return pg_catalog.jsonb_build_object(
    'status', 'success',
    'announcementId', v_announcement_id,
    'idempotent', false
  );
end;
$_$;


ALTER FUNCTION public.publish_announcement_core_v1(p_submission_id uuid, p_payload jsonb, p_terms_version text, p_privacy_version text) OWNER TO postgres;

-- FUNCTION: public.publish_announcement_v1(uuid, jsonb, text, text)
CREATE FUNCTION public.publish_announcement_v1(p_submission_id uuid, p_payload jsonb, p_terms_version text, p_privacy_version text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $_$
declare
  v_auth_user_id uuid;
  v_internal_user_id uuid;
  v_profile_update jsonb;
  v_premium jsonb;
  v_core_payload jsonb;
  v_result jsonb;
  v_announcement_id uuid;
  v_profile_type text;
  v_image_path text;
  v_image_mime text;
  v_generic_link text;
  v_video_highlights text;
  v_current_year integer := extract(year from current_date)::integer;
begin
  v_auth_user_id := (select auth.uid());
  if v_auth_user_id is null then
    raise exception using errcode = '28000', message = 'AUTH_REQUIRED';
  end if;

  if p_payload is null
    or pg_catalog.jsonb_typeof(p_payload) <> 'object'
    or pg_catalog.pg_column_size(p_payload) > 256000
    or not private.publish_object_has_only_keys(
      p_payload,
      array[
        'profile_type', 'announcement_type', 'profile_draft',
        'profile_locations', 'profile_update', 'detail',
        'announcement_locations', 'contacts', 'premium'
      ],
      array[
        'profile_type', 'announcement_type', 'profile_draft',
        'profile_locations', 'profile_update', 'detail',
        'announcement_locations', 'contacts', 'premium'
      ]
    ) then
    raise exception using errcode = '22023', message = 'INVALID_PUBLISH_PAYLOAD';
  end if;

  v_profile_type := p_payload ->> 'profile_type';
  v_profile_update := p_payload -> 'profile_update';
  v_premium := p_payload -> 'premium';
  v_core_payload := p_payload - 'profile_update' - 'premium';

  if pg_catalog.jsonb_typeof(v_premium) <> 'object'
    or not private.publish_object_has_only_keys(
      v_premium,
      array['generic_link', 'video_highlights', 'image_path', 'image_mime'],
      array['generic_link', 'video_highlights', 'image_path', 'image_mime']
    ) then
    raise exception using errcode = '22023', message = 'INVALID_PUBLISH_PAYLOAD';
  end if;

  v_generic_link := nullif(pg_catalog.btrim(v_premium ->> 'generic_link'), '');
  v_video_highlights := nullif(pg_catalog.btrim(v_premium ->> 'video_highlights'), '');
  v_image_path := nullif(pg_catalog.btrim(v_premium ->> 'image_path'), '');
  v_image_mime := nullif(pg_catalog.btrim(v_premium ->> 'image_mime'), '');

  if not private.publish_text_is_valid(v_generic_link, false, 2048)
    or not private.publish_text_is_valid(v_video_highlights, false, 2048)
    or (v_generic_link is not null and v_generic_link !~* '^https?://')
    or (v_video_highlights is not null and v_video_highlights !~* '^https?://')
    or (v_profile_type <> 'giocatore' and v_video_highlights is not null)
    or ((v_image_path is null) <> (v_image_mime is null))
    or (
      v_image_path is not null
      and (
        v_image_mime not in ('image/png', 'image/jpeg', 'image/webp')
        or v_image_path not like v_auth_user_id::text || '/' || p_submission_id::text || '/%'
        or pg_catalog.char_length(v_image_path) > 300
      )
    ) then
    raise exception using errcode = '22023', message = 'INVALID_PUBLISH_PAYLOAD';
  end if;

  if v_profile_type = 'torneo-evento' and (
    (
      nullif(p_payload -> 'detail' ->> 'annate_ammesse_da', '') is not null
      and not case
        when p_payload -> 'detail' ->> 'annate_ammesse_da' ~ '^[0-9]{4}$'
          then (p_payload -> 'detail' ->> 'annate_ammesse_da')::integer between 1900 and v_current_year
        else false
      end
    )
    or (
      nullif(p_payload -> 'detail' ->> 'annate_ammesse_a', '') is not null
      and not case
        when p_payload -> 'detail' ->> 'annate_ammesse_a' ~ '^[0-9]{4}$'
          then (p_payload -> 'detail' ->> 'annate_ammesse_a')::integer between 1900 and v_current_year
        else false
      end
    )
  ) then
    raise exception using errcode = '22023', message = 'INVALID_PUBLISH_PAYLOAD';
  end if;

  -- Delegate retries to the original function before applying profile changes.
  if exists (
    select 1
    from private.announcement_submission
    where submission_id = p_submission_id
  ) then
    return public.publish_announcement_core_v1(
      p_submission_id,
      v_core_payload,
      p_terms_version,
      p_privacy_version
    );
  end if;

  v_result := public.publish_announcement_core_v1(
    p_submission_id,
    v_core_payload,
    p_terms_version,
    p_privacy_version
  );

  if v_result ->> 'status' <> 'success' or (v_result ->> 'idempotent')::boolean then
    return v_result;
  end if;

  v_announcement_id := (v_result ->> 'announcementId')::uuid;

  if v_profile_update is not null and v_profile_update <> 'null'::jsonb then
    if pg_catalog.jsonb_typeof(v_profile_update) <> 'object'
      or not private.publish_object_has_only_keys(
        v_profile_update,
        array['profile_type', 'draft', 'locations'],
        array['profile_type', 'draft', 'locations']
      )
      or v_profile_update ->> 'profile_type' is distinct from v_profile_type then
      raise exception using errcode = '22023', message = 'INVALID_PUBLISH_PAYLOAD';
    end if;

    select app_user.utente_uuid
    into v_internal_user_id
    from public.utente as app_user
    where app_user.auth_user_uuid = v_auth_user_id
      and app_user.registrato_il is not null
    for update;

    if v_internal_user_id is null then
      raise exception using errcode = '42501', message = 'PROFILE_UPDATE_NOT_ALLOWED';
    end if;

    perform private.save_owned_subprofile_internal_v1(
      v_internal_user_id,
      v_profile_type,
      v_profile_update -> 'draft',
      v_profile_update -> 'locations'
    );
    perform private.save_player_categories_v2(
      v_internal_user_id,
      v_profile_type,
      v_profile_update -> 'draft'
    );
  end if;

  if v_profile_type = 'giocatore' then
    if not private.publish_text_array_is_valid(p_payload -> 'detail' -> 'categorie_ricercate') then
      raise exception using errcode = '22023', message = 'INVALID_PUBLISH_PAYLOAD';
    end if;

    update public.annuncio_giocatore
    set categorie_ricercate = array(
      select pg_catalog.jsonb_array_elements_text(
        coalesce(p_payload -> 'detail' -> 'categorie_ricercate', '[]'::jsonb)
      )
    )
    where uuid_annuncio = v_announcement_id;

    if p_payload -> 'profile_draft' is not null
      and p_payload -> 'profile_draft' <> 'null'::jsonb then
      if not private.publish_text_array_is_valid(p_payload -> 'profile_draft' -> 'categorie_ricercate') then
        raise exception using errcode = '22023', message = 'INVALID_PUBLISH_PAYLOAD';
      end if;
      update public.profilo_giocatore as player
      set categorie_ricercate = array(
        select pg_catalog.jsonb_array_elements_text(
          coalesce(p_payload -> 'profile_draft' -> 'categorie_ricercate', '[]'::jsonb)
        )
      )
      from public.annuncio as created_announcement
      where created_announcement.uuid = v_announcement_id
        and player.uuid_profilo = created_announcement.autore_annuncio;
    end if;
  end if;

  if v_generic_link is not null then
    insert into public.link_social_annuncio (uuid_annuncio, piattaforma, sublink)
    values (v_announcement_id, 'link_annuncio', v_generic_link);
  end if;

  if v_video_highlights is not null then
    insert into public.link_social_annuncio (uuid_annuncio, piattaforma, sublink)
    values (v_announcement_id, 'video_highlights', v_video_highlights);
  end if;

  if v_image_path is not null then
    insert into public.media_annuncio (uuid_annuncio, formato_media, link_media)
    values (v_announcement_id, v_image_mime, v_image_path);
  end if;

  return v_result;
end;
$_$;


ALTER FUNCTION public.publish_announcement_v1(p_submission_id uuid, p_payload jsonb, p_terms_version text, p_privacy_version text) OWNER TO postgres;

-- FUNCTION: public.publish_announcement_v2(uuid, jsonb, text, text, text)
CREATE FUNCTION public.publish_announcement_v2(p_submission_id uuid, p_payload jsonb, p_terms_version text, p_privacy_version text, p_visibility text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
begin
  if (select enabled from private.regional_publication_release where singleton) then
    return public.publish_announcement_v3(p_submission_id,p_payload,p_terms_version,p_privacy_version,p_visibility);
  end if;
  return private.publish_single_announcement_v2(p_submission_id,p_payload,p_terms_version,p_privacy_version,p_visibility);
end $$;


ALTER FUNCTION public.publish_announcement_v2(p_submission_id uuid, p_payload jsonb, p_terms_version text, p_privacy_version text, p_visibility text) OWNER TO postgres;

-- FUNCTION: public.publish_announcement_v3(uuid, jsonb, text, text, text)
CREATE FUNCTION public.publish_announcement_v3(p_submission_id uuid, p_payload jsonb, p_terms_version text, p_privacy_version text, p_visibility text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare g private.regional_publication; result jsonb; source uuid; a public.annuncio; member record;
begin
  if auth.uid() is null then raise exception 'AUTH_REQUIRED' using errcode='28000'; end if;
  if not (select enabled from private.regional_publication_release where singleton) then raise exception 'REGIONAL_PUBLICATION_NOT_ENABLED'; end if;
  if p_submission_id is null or p_visibility is distinct from 'gratuito' then raise exception 'INVALID_PUBLISH_PAYLOAD'; end if;
  perform pg_advisory_xact_lock(hashtextextended('publish-submission:'||p_submission_id,0));
  select * into g from private.regional_publication where submission_id=p_submission_id;
  if found then
    if not exists(select 1 from public.utente where utente_uuid=g.owner_id and auth_user_uuid=auth.uid()) then raise exception 'SUBMISSION_ID_CONFLICT' using errcode='42501'; end if;
    result:=private.regional_publication_result(g.id,true);
    if result->>'status'='consumed' then raise exception 'SUBMISSION_ALREADY_CONSUMED'; end if;
    return result;
  end if;
  -- A legacy deleted receipt must never recreate an announcement.
  insert into private.regional_publication(submission_id) values(p_submission_id) returning * into g;
  insert into private.regional_publication_context values(txid_current(),'publish');
  result:=private.publish_single_announcement_v2(p_submission_id,p_payload,p_terms_version,p_privacy_version,p_visibility);
  if result->>'status' is distinct from 'success' then
    delete from private.regional_publication_context where transaction_id=txid_current();
    delete from private.regional_publication where id=g.id;
    return result;
  end if;
  source:=(result->>'announcementId')::uuid;
  select * into strict a from public.annuncio where uuid=source for update;
  if a.gruppo_pubblicazione is not null then raise exception 'PUBLISH_RECEIPT_CONFLICT'; end if;
  update private.regional_publication set owner_id=coalesce(a.creato_da,
    (select utente_id from private.announcement_submission where submission_id=p_submission_id),
    (select uuid_utente from public.profilo where uuid=a.autore_annuncio)),created_at=coalesce(a.creato_il,now()) where id=g.id;
  perform private.regional_split_announcement(source,g.id);
  delete from private.regional_publication_context where transaction_id=txid_current();
  for member in select announcement_id from private.regional_publication_item where publication_id=g.id order by region nulls last loop
    perform private.regional_emit_notification(member.announcement_id,true,null);
  end loop;
  return private.regional_publication_result(g.id,false);
end $$;


ALTER FUNCTION public.publish_announcement_v3(p_submission_id uuid, p_payload jsonb, p_terms_version text, p_privacy_version text, p_visibility text) OWNER TO postgres;

-- FUNCTION: public.record_priority_checkout_event_v1(uuid, uuid, text, text, text, text, text, boolean)
CREATE FUNCTION public.record_priority_checkout_event_v1(p_announcement_id uuid, p_submission_id uuid, p_session_id text, p_price_id text, p_checkout_status text, p_payment_status text, p_payment_intent_id text, p_paid boolean) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_receipt private.announcement_submission%rowtype;
  v_now timestamptz := pg_catalog.statement_timestamp();
  v_is_anonymous boolean;
  v_effective_paid boolean;
begin
  if p_announcement_id is null
    or p_submission_id is null
    or p_session_id is null
    or p_price_id is null
    or p_checkout_status is null
    or p_payment_status is null
    or p_paid is null
    or p_session_id !~ '^cs_'
    or p_price_id !~ '^price_'
    or not private.publish_text_is_valid(p_session_id, true, 255)
    or not private.publish_text_is_valid(p_price_id, true, 255)
    or not private.publish_text_is_valid(p_checkout_status, true, 80)
    or not private.publish_text_is_valid(p_payment_status, true, 80)
    or (
      p_payment_intent_id is not null
      and (
        p_payment_intent_id !~ '^pi_'
        or not private.publish_text_is_valid(p_payment_intent_id, true, 255)
      )
    ) then
    raise exception using errcode = '22023', message = 'INVALID_CHECKOUT_EVENT';
  end if;

  select *
  into v_receipt
  from private.announcement_submission
  where submission_id = p_submission_id
    and coalesce(announcement_id, requested_announcement_id) = p_announcement_id
    and requested_visibility = 'prioritario'
  for update;

  if not found then
    return pg_catalog.jsonb_build_object('status', 'ignored', 'reason', 'not_found');
  end if;

  if v_receipt.stripe_checkout_session_id is not null
    and v_receipt.stripe_checkout_session_id <> p_session_id then
    return pg_catalog.jsonb_build_object('status', 'ignored', 'reason', 'stale_session');
  end if;

  if v_receipt.stripe_price_id is not null
    and v_receipt.stripe_price_id <> p_price_id then
    raise exception using errcode = 'P0001', message = 'PRIORITY_CHECKOUT_NOT_FOUND';
  end if;

  v_effective_paid := v_receipt.paid_at is not null or p_paid;

  select app_user.registrato_il is null
  into v_is_anonymous
  from public.utente as app_user
  where app_user.utente_uuid = v_receipt.utente_id;

  update private.announcement_submission
  set
    stripe_checkout_session_id = p_session_id,
    stripe_price_id = p_price_id,
    stripe_checkout_status = case
      when v_effective_paid then 'complete'
      when v_receipt.stripe_checkout_status = 'async_payment_failed'
        and p_checkout_status = 'complete' then v_receipt.stripe_checkout_status
      else p_checkout_status
    end,
    stripe_payment_status = case
      when v_effective_paid then 'paid'
      else p_payment_status
    end,
    stripe_payment_intent_id = coalesce(v_receipt.stripe_payment_intent_id, p_payment_intent_id),
    paid_at = case when v_effective_paid then coalesce(v_receipt.paid_at, v_now) else null end,
    anonymous_at_publish = case when v_effective_paid then coalesce(v_is_anonymous, false) else false end,
    created_at = case when p_paid and v_receipt.paid_at is null then v_now else created_at end,
    refund_required_at = case
      when p_paid and (
        v_receipt.announcement_id is null
        or exists (
          select 1
          from public.annuncio as rejected_announcement
          where rejected_announcement.uuid = v_receipt.announcement_id
            and rejected_announcement.stato_annuncio = 'rifiutato'
        )
      ) then coalesce(refund_required_at, v_now)
      else refund_required_at
    end
  where submission_id = p_submission_id;

  if p_paid and v_receipt.announcement_id is not null then
    update public.annuncio
    set
      stato_annuncio = 'in_revisione',
      info_stato_annuncio = case when oscurato_da_admin then info_stato_annuncio else 'Pagamento ricevuto. Annuncio in attesa di revisione.' end,
      nascosto = case when oscurato_da_admin then true else false end,
      privato = case when eliminato_il is not null then privato else false end,
      ultima_modifica_il = v_now
    where uuid = v_receipt.announcement_id
      and stato_annuncio = 'in_attesa_pagamento';
  end if;

  return pg_catalog.jsonb_build_object(
    'status', 'success',
    'paid', v_effective_paid,
    'paymentFailed', not v_effective_paid and (
      p_checkout_status = 'async_payment_failed'
      or v_receipt.stripe_checkout_status = 'async_payment_failed'
    ),
    'announcementAvailable', v_receipt.announcement_id is not null
  );
end;
$$;


ALTER FUNCTION public.record_priority_checkout_event_v1(p_announcement_id uuid, p_submission_id uuid, p_session_id text, p_price_id text, p_checkout_status text, p_payment_status text, p_payment_intent_id text, p_paid boolean) OWNER TO postgres;

-- FUNCTION: public.record_priority_checkout_event_v1(uuid, uuid, text, text, integer, integer, text, text, text, boolean)
CREATE FUNCTION public.record_priority_checkout_event_v1(p_announcement_id uuid, p_submission_id uuid, p_session_id text, p_price_id text, p_amount_subtotal integer, p_amount_total integer, p_checkout_status text, p_payment_status text, p_payment_intent_id text, p_paid boolean) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_receipt private.announcement_submission%rowtype;
  v_now timestamptz := pg_catalog.statement_timestamp();
  v_is_anonymous boolean;
  v_effective_paid boolean;
begin
  if p_announcement_id is null
    or p_submission_id is null
    or p_session_id is null
    or p_price_id is null
    or p_amount_subtotal is null
    or p_amount_total is null
    or p_checkout_status is null
    or p_payment_status is null
    or p_paid is null
    or p_session_id !~ '^cs_'
    or p_price_id !~ '^price_'
    or not private.publish_text_is_valid(p_session_id, true, 255)
    or not private.publish_text_is_valid(p_price_id, true, 255)
    or not private.publish_text_is_valid(p_checkout_status, true, 80)
    or not private.publish_text_is_valid(p_payment_status, true, 80)
    or p_amount_subtotal < 0
    or p_amount_total not between 0 and p_amount_subtotal
    or (
      p_payment_intent_id is not null
      and (
        p_payment_intent_id !~ '^pi_'
        or not private.publish_text_is_valid(p_payment_intent_id, true, 255)
      )
    ) then
    raise exception using errcode = '22023', message = 'INVALID_CHECKOUT_EVENT';
  end if;

  select *
  into v_receipt
  from private.announcement_submission
  where submission_id = p_submission_id
    and coalesce(announcement_id, requested_announcement_id) = p_announcement_id
    and requested_visibility = 'prioritario'
  for update;

  if not found then
    return pg_catalog.jsonb_build_object('status', 'ignored', 'reason', 'not_found');
  end if;

  if v_receipt.stripe_checkout_session_id is not null
    and v_receipt.stripe_checkout_session_id <> p_session_id then
    return pg_catalog.jsonb_build_object('status', 'ignored', 'reason', 'stale_session');
  end if;

  if v_receipt.stripe_price_id is not null
    and v_receipt.stripe_price_id <> p_price_id then
    raise exception using errcode = 'P0001', message = 'PRIORITY_CHECKOUT_NOT_FOUND';
  end if;

  v_effective_paid := v_receipt.paid_at is not null or p_paid;

  select app_user.registrato_il is null
  into v_is_anonymous
  from public.utente as app_user
  where app_user.utente_uuid = v_receipt.utente_id;

  update private.announcement_submission
  set
    stripe_checkout_session_id = p_session_id,
    stripe_price_id = p_price_id,
    stripe_amount_subtotal = p_amount_subtotal,
    stripe_amount_total = p_amount_total,
    stripe_checkout_status = case
      when v_effective_paid then 'complete'
      when v_receipt.stripe_checkout_status = 'async_payment_failed'
        and p_checkout_status = 'complete' then v_receipt.stripe_checkout_status
      else p_checkout_status
    end,
    stripe_payment_status = case
      when v_effective_paid then 'paid'
      else p_payment_status
    end,
    stripe_payment_intent_id = coalesce(v_receipt.stripe_payment_intent_id, p_payment_intent_id),
    paid_at = case when v_effective_paid then coalesce(v_receipt.paid_at, v_now) else null end,
    anonymous_at_publish = case when v_effective_paid then coalesce(v_is_anonymous, false) else false end,
    created_at = case when p_paid and v_receipt.paid_at is null then v_now else created_at end,
    refund_required_at = case
      when p_paid and p_amount_total > 0 and (
        v_receipt.announcement_id is null
        or exists (
          select 1
          from public.annuncio as rejected_announcement
          where rejected_announcement.uuid = v_receipt.announcement_id
            and rejected_announcement.stato_annuncio = 'rifiutato'
        )
      ) then coalesce(refund_required_at, v_now)
      else refund_required_at
    end
  where submission_id = p_submission_id;

  if p_paid and v_receipt.announcement_id is not null then
    update public.annuncio
    set
      stato_annuncio = 'in_revisione',
      info_stato_annuncio = case when oscurato_da_admin then info_stato_annuncio else 'Pagamento ricevuto. Annuncio in attesa di revisione.' end,
      nascosto = case when oscurato_da_admin then true else false end,
      privato = case when eliminato_il is not null then privato else false end,
      ultima_modifica_il = v_now
    where uuid = v_receipt.announcement_id
      and stato_annuncio = 'in_attesa_pagamento';
  end if;

  return pg_catalog.jsonb_build_object(
    'status', 'success',
    'paid', v_effective_paid,
    'paymentFailed', not v_effective_paid and (
      p_checkout_status = 'async_payment_failed'
      or v_receipt.stripe_checkout_status = 'async_payment_failed'
    ),
    'announcementAvailable', v_receipt.announcement_id is not null
  );
end;
$$;


ALTER FUNCTION public.record_priority_checkout_event_v1(p_announcement_id uuid, p_submission_id uuid, p_session_id text, p_price_id text, p_amount_subtotal integer, p_amount_total integer, p_checkout_status text, p_payment_status text, p_payment_intent_id text, p_paid boolean) OWNER TO postgres;

-- FUNCTION: public.record_priority_checkout_session_v1(uuid, uuid, text, text, text, text, integer)
CREATE FUNCTION public.record_priority_checkout_session_v1(p_announcement_id uuid, p_submission_id uuid, p_session_id text, p_price_id text, p_checkout_status text, p_payment_status text, p_attempt integer) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_updated_submission_id uuid;
begin perform 1 from private.announcement_submission where announcement_id=p_announcement_id order by submission_id for update nowait; perform 1 from public.annuncio where uuid=p_announcement_id for update nowait; if exists(select 1 from public.annuncio where uuid=p_announcement_id and eliminato_il is not null) then raise exception using errcode='42501',message='ANNOUNCEMENT_TRASH_PROTECTED'; end if;
  if p_announcement_id is null
    or p_submission_id is null
    or p_session_id is null
    or p_price_id is null
    or p_checkout_status is null
    or p_payment_status is null
    or p_attempt is null
    or p_session_id !~ '^cs_'
    or p_price_id !~ '^price_'
    or not private.publish_text_is_valid(p_session_id, true, 255)
    or not private.publish_text_is_valid(p_price_id, true, 255)
    or not private.publish_text_is_valid(p_checkout_status, true, 80)
    or not private.publish_text_is_valid(p_payment_status, true, 80)
    or p_attempt not between 1 and 1000 then
    raise exception using errcode = '22023', message = 'INVALID_CHECKOUT_SESSION';
  end if;

  update private.announcement_submission
  set
    stripe_checkout_session_id = p_session_id,
    stripe_price_id = p_price_id,
    stripe_checkout_status = p_checkout_status,
    stripe_payment_status = p_payment_status,
    stripe_checkout_attempt = pg_catalog.greatest(stripe_checkout_attempt, p_attempt)
  where submission_id = p_submission_id
    and announcement_id = p_announcement_id
    and requested_visibility = 'prioritario'
    and (
      stripe_checkout_session_id is null
      or stripe_checkout_session_id = p_session_id
      or (paid_at is null and p_attempt > stripe_checkout_attempt)
    )
  returning submission_id into v_updated_submission_id;

  if v_updated_submission_id is null then
    raise exception using errcode = 'P0001', message = 'PRIORITY_CHECKOUT_NOT_FOUND';
  end if;

  return pg_catalog.jsonb_build_object('status', 'success');
end;
$$;


ALTER FUNCTION public.record_priority_checkout_session_v1(p_announcement_id uuid, p_submission_id uuid, p_session_id text, p_price_id text, p_checkout_status text, p_payment_status text, p_attempt integer) OWNER TO postgres;

-- FUNCTION: public.record_priority_checkout_session_v1(uuid, uuid, text, text, integer, integer, text, text, integer)
CREATE FUNCTION public.record_priority_checkout_session_v1(p_announcement_id uuid, p_submission_id uuid, p_session_id text, p_price_id text, p_amount_subtotal integer, p_amount_total integer, p_checkout_status text, p_payment_status text, p_attempt integer) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_updated_submission_id uuid;
begin perform 1 from private.announcement_submission where announcement_id=p_announcement_id order by submission_id for update nowait; perform 1 from public.annuncio where uuid=p_announcement_id for update nowait; if exists(select 1 from public.annuncio where uuid=p_announcement_id and eliminato_il is not null) then raise exception using errcode='42501',message='ANNOUNCEMENT_TRASH_PROTECTED'; end if;
  if p_announcement_id is null
    or p_submission_id is null
    or p_session_id is null
    or p_price_id is null
    or p_amount_subtotal is null
    or p_amount_total is null
    or p_checkout_status is null
    or p_payment_status is null
    or p_attempt is null
    or p_session_id !~ '^cs_'
    or p_price_id !~ '^price_'
    or not private.publish_text_is_valid(p_session_id, true, 255)
    or not private.publish_text_is_valid(p_price_id, true, 255)
    or not private.publish_text_is_valid(p_checkout_status, true, 80)
    or not private.publish_text_is_valid(p_payment_status, true, 80)
    or p_amount_subtotal < 0
    or p_amount_total not between 0 and p_amount_subtotal
    or p_attempt not between 1 and 1000 then
    raise exception using errcode = '22023', message = 'INVALID_CHECKOUT_SESSION';
  end if;

  update private.announcement_submission
  set
    stripe_checkout_session_id = p_session_id,
    stripe_price_id = p_price_id,
    stripe_amount_subtotal = p_amount_subtotal,
    stripe_amount_total = p_amount_total,
    stripe_checkout_status = p_checkout_status,
    stripe_payment_status = p_payment_status,
    stripe_checkout_attempt = greatest(stripe_checkout_attempt, p_attempt)
  where submission_id = p_submission_id
    and announcement_id = p_announcement_id
    and requested_visibility = 'prioritario'
    and (
      stripe_checkout_session_id is null
      or stripe_checkout_session_id = p_session_id
      or (paid_at is null and p_attempt > stripe_checkout_attempt)
    )
  returning submission_id into v_updated_submission_id;

  if v_updated_submission_id is null then
    raise exception using errcode = 'P0001', message = 'PRIORITY_CHECKOUT_NOT_FOUND';
  end if;

  return pg_catalog.jsonb_build_object('status', 'success');
end;
$$;


ALTER FUNCTION public.record_priority_checkout_session_v1(p_announcement_id uuid, p_submission_id uuid, p_session_id text, p_price_id text, p_amount_subtotal integer, p_amount_total integer, p_checkout_status text, p_payment_status text, p_attempt integer) OWNER TO postgres;

-- FUNCTION: public.record_priority_refund_v1(text, text, text)
CREATE FUNCTION public.record_priority_refund_v1(p_payment_intent_id text, p_refund_id text, p_refund_status text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_announcement_id uuid;
begin
  if p_payment_intent_id is null
    or p_refund_id is null
    or p_refund_status is null
    or p_payment_intent_id !~ '^pi_'
    or p_refund_id !~ '^re_'
    or not private.publish_text_is_valid(p_payment_intent_id, true, 255)
    or not private.publish_text_is_valid(p_refund_id, true, 255)
    or not private.publish_text_is_valid(p_refund_status, true, 80) then
    raise exception using errcode = '22023', message = 'INVALID_REFUND_EVENT';
  end if;

  update private.announcement_submission
  set
    stripe_refund_id = p_refund_id,
    stripe_refund_status = p_refund_status,
    refunded_at = case
      when p_refund_status = 'succeeded' then coalesce(refunded_at, pg_catalog.statement_timestamp())
      else refunded_at
    end
  where stripe_payment_intent_id = p_payment_intent_id
    and requested_visibility = 'prioritario'
  returning announcement_id into v_announcement_id;

  if not found then
    return pg_catalog.jsonb_build_object('status', 'ignored');
  end if;

  if p_refund_status = 'succeeded' and v_announcement_id is not null then
    update public.annuncio
    set
      livello_annuncio = 'gratuito',
      priorita_attiva = false,
      info_stato_annuncio = case
        when stato_annuncio = 'rifiutato' then 'Annuncio non approvato. Rimborso completato.'
        else info_stato_annuncio
      end,
      ultima_modifica_il = pg_catalog.statement_timestamp()
    where uuid = v_announcement_id;
  end if;

  return pg_catalog.jsonb_build_object('status', 'success');
end;
$$;


ALTER FUNCTION public.record_priority_refund_v1(p_payment_intent_id text, p_refund_id text, p_refund_status text) OWNER TO postgres;

-- FUNCTION: public.record_priority_refund_v1(text, text, text, integer, text)
CREATE FUNCTION public.record_priority_refund_v1(p_payment_intent_id text, p_refund_id text, p_refund_status text, p_amount integer, p_currency text) RETURNS jsonb
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO ''
    AS $$
declare
  v_announcement_id uuid;
  v_receipt private.announcement_submission%rowtype;
begin
  if p_payment_intent_id is null
    or p_refund_id is null
    or p_refund_status is null
    or p_amount is null
    or p_currency is null
    or p_payment_intent_id !~ '^pi_'
    or p_refund_id !~ '^re_'
    or not private.publish_text_is_valid(p_payment_intent_id, true, 255)
    or not private.publish_text_is_valid(p_refund_id, true, 255)
    or not private.publish_text_is_valid(p_refund_status, true, 80)
    or not private.publish_text_is_valid(p_currency, true, 3)
    or p_amount <= 0 then
    raise exception using errcode = '22023', message = 'INVALID_REFUND_EVENT';
  end if;

  select *
  into v_receipt
  from private.announcement_submission
  where stripe_payment_intent_id = p_payment_intent_id
    and requested_visibility = 'prioritario'
  for update;

  if not found then
    return pg_catalog.jsonb_build_object('status', 'ignored', 'reason', 'not_found');
  end if;

  if p_currency <> 'eur' or p_amount <> v_receipt.stripe_amount_total then
    return pg_catalog.jsonb_build_object('status', 'ignored', 'reason', 'not_full_refund');
  end if;

  update private.announcement_submission
  set
    stripe_refund_id = p_refund_id,
    stripe_refund_status = p_refund_status,
    refunded_at = case
      when p_refund_status = 'succeeded' then coalesce(refunded_at, pg_catalog.statement_timestamp())
      else refunded_at
    end
  where stripe_payment_intent_id = p_payment_intent_id
    and requested_visibility = 'prioritario'
  returning announcement_id into v_announcement_id;

  if p_refund_status = 'succeeded' and v_announcement_id is not null then
    update public.annuncio
    set
      livello_annuncio = 'gratuito',
      priorita_attiva = false,
      info_stato_annuncio = case
        when stato_annuncio = 'rifiutato' then 'Annuncio non approvato. Rimborso completato.'
        else info_stato_annuncio
      end,
      ultima_modifica_il = pg_catalog.statement_timestamp()
    where uuid = v_announcement_id;
  end if;

  return pg_catalog.jsonb_build_object('status', 'success');
end;
$$;


ALTER FUNCTION public.record_priority_refund_v1(p_payment_intent_id text, p_refund_id text, p_refund_status text, p_amount integer, p_currency text) OWNER TO postgres;

-- FUNCTION: public.regional_legacy_image_cleanup_candidates_v1()
CREATE FUNCTION public.regional_legacy_image_cleanup_candidates_v1() RETURNS TABLE(path text)
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO ''
    AS $$
  select distinct media->>'link_media'
  from private.regional_publication_backup b cross join lateral jsonb_array_elements(coalesce(b.snapshot->'media_annuncio','[]'::jsonb)) media
  where b.reason='remove_legacy_test_payment' and nullif(media->>'link_media','') is not null
    and not exists(select 1 from public.media_annuncio m where m.link_media=media->>'link_media');
$$;


ALTER FUNCTION public.regional_legacy_image_cleanup_candidates_v1() OWNER TO postgres;

-- FUNCTION: public.rls_auto_enable()
CREATE FUNCTION public.rls_auto_enable() RETURNS event_trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog'
    AS $$
DECLARE
  cmd record;
BEGIN
  FOR cmd IN
    SELECT *
    FROM pg_event_trigger_ddl_commands()
    WHERE command_tag IN ('CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO')
      AND object_type IN ('table','partitioned table')
  LOOP
     IF cmd.schema_name IS NOT NULL AND cmd.schema_name IN ('public') AND cmd.schema_name NOT IN ('pg_catalog','information_schema') AND cmd.schema_name NOT LIKE 'pg_toast%' AND cmd.schema_name NOT LIKE 'pg_temp%' THEN
      BEGIN
        EXECUTE format('alter table if exists %s enable row level security', cmd.object_identity);
        RAISE LOG 'rls_auto_enable: enabled RLS on %', cmd.object_identity;
      EXCEPTION
        WHEN OTHERS THEN
          RAISE LOG 'rls_auto_enable: failed to enable RLS on %', cmd.object_identity;
      END;
     ELSE
        RAISE LOG 'rls_auto_enable: skip % (either system schema or not in enforced list: %.)', cmd.object_identity, cmd.schema_name;
     END IF;
  END LOOP;
END;
$$;


ALTER FUNCTION public.rls_auto_enable() OWNER TO postgres;

-- FUNCTION: public.save_owned_profile_social_links_v1(uuid, text, jsonb)
CREATE FUNCTION public.save_owned_profile_social_links_v1(p_user_id uuid, p_profile_type text, p_social_links jsonb) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare
  v_internal_user_id uuid;
  v_profile_id uuid;
begin
  v_internal_user_id := private.registered_internal_user_id(p_user_id);

  select uuid
  into v_profile_id
  from public.profilo
  where uuid_utente = v_internal_user_id;

  perform private.sync_profile_social_links_v1(
    v_profile_id,
    p_profile_type,
    p_social_links
  );
end;
$$;


ALTER FUNCTION public.save_owned_profile_social_links_v1(p_user_id uuid, p_profile_type text, p_social_links jsonb) OWNER TO postgres;

-- FUNCTION: public.save_owned_subprofile(uuid, text, jsonb, jsonb)
CREATE FUNCTION public.save_owned_subprofile(p_user_id uuid, p_profile_type text, p_draft jsonb, p_locations jsonb) RETURNS jsonb
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare
  v_internal_user_id uuid;
  v_result jsonb;
begin
  v_internal_user_id := private.registered_internal_user_id(p_user_id);
  v_result := private.save_owned_subprofile_internal_v1(
    v_internal_user_id,
    p_profile_type,
    p_draft,
    p_locations
  );
  perform private.save_player_categories_v2(
    v_internal_user_id,
    p_profile_type,
    p_draft
  );
  return v_result;
end;
$$;


ALTER FUNCTION public.save_owned_subprofile(p_user_id uuid, p_profile_type text, p_draft jsonb, p_locations jsonb) OWNER TO postgres;

-- FUNCTION: public.save_owned_subprofile_with_social_links_v1(uuid, text, jsonb, jsonb, jsonb)
CREATE FUNCTION public.save_owned_subprofile_with_social_links_v1(p_user_id uuid, p_profile_type text, p_draft jsonb, p_locations jsonb, p_social_links jsonb) RETURNS jsonb
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare
  v_result jsonb;
begin
  v_result := public.save_owned_subprofile(
    p_user_id,
    p_profile_type,
    p_draft,
    p_locations
  );

  perform public.save_owned_profile_social_links_v1(
    p_user_id,
    p_profile_type,
    p_social_links
  );

  return v_result;
end;
$$;


ALTER FUNCTION public.save_owned_subprofile_with_social_links_v1(p_user_id uuid, p_profile_type text, p_draft jsonb, p_locations jsonb, p_social_links jsonb) OWNER TO postgres;

-- FUNCTION: public.set_owned_primary_subprofile(uuid, text)
CREATE FUNCTION public.set_owned_primary_subprofile(p_user_id uuid, p_profile_type text) RETURNS void
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare
  v_internal_user_id uuid;
begin
  v_internal_user_id := private.registered_internal_user_id(p_user_id);

  perform private.set_owned_primary_subprofile_internal_v1(
    v_internal_user_id,
    p_profile_type
  );
end;
$$;


ALTER FUNCTION public.set_owned_primary_subprofile(p_user_id uuid, p_profile_type text) OWNER TO postgres;

-- FUNCTION: public.set_profile_follow_v2(uuid, uuid, text, text, boolean)
CREATE FUNCTION public.set_profile_follow_v2(p_user uuid, p_target uuid, p_target_type text, p_source_type text, p_followed boolean) RETURNS jsonb
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $$
declare v_own uuid; v_source text; v_day date; v_used integer;
begin
    if p_followed and private.profile_is_admin_hidden_v1(p_target,p_target_type) then raise exception 'FOLLOW_PROFILE_UNAVAILABLE' using errcode='22023'; end if;
  if p_followed is null or p_target_type is null or p_target_type not in ('giocatore','squadra','staff-sportivo','arbitro','torneo-evento','campi-impianti-sportivi','servizi-consulenze','creators') then
    raise exception using errcode='22023',message='FOLLOW_PROFILE_UNAVAILABLE';
  end if;
  select p.uuid into v_own from public.profilo p join public.utente u on u.utente_uuid=p.uuid_utente
    where u.utente_uuid=p_user and u.registrato_il is not null;
  if v_own is null then raise exception using errcode='P0001',message='FOLLOW_PROFILE_UNAVAILABLE'; end if;
  if v_own=p_target then raise exception using errcode='P0001',message='FOLLOW_SELF'; end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('follow:'||p_user::text,0));
  -- Subprofile deletion writers lock their parent too. Use a consistent order.
  perform 1 from public.profilo where uuid in(v_own,p_target) order by uuid for update;
  if not p_followed then
    delete from public.profilo_follow where uuid_profilo_follower=v_own and uuid_profilo_seguito=p_target and sottoprofilo_seguito=p_target_type;
    return jsonb_build_object('active',false,'sourceType',null);
  end if;
  select sottoprofilo_follower into v_source from public.profilo_follow
    where uuid_profilo_follower=v_own and uuid_profilo_seguito=p_target and sottoprofilo_seguito=p_target_type;
  if found then return jsonb_build_object('active',true,'sourceType',v_source); end if;
  if private.profile_is_admin_hidden_v1(v_own,p_source_type) or private.notification_profile_ref(v_own,p_source_type) is null or p_source_type is null
    or private.notification_profile_ref(p_target,p_target_type) is null
    or not exists(select 1 from public.profilo p join public.utente u on u.utente_uuid=p.uuid_utente where p.uuid=p_target and u.registrato_il is not null) then
    raise exception using errcode='P0001',message='FOLLOW_PROFILE_UNAVAILABLE';
  end if;
  v_day := (clock_timestamp() at time zone 'Europe/Rome')::date;
  select used into v_used from private.follow_daily_usage where sender=p_user and day=v_day;
  if coalesce(v_used,0)>=30 then raise exception using errcode='P0001',message='FOLLOW_DAILY_LIMIT'; end if;
  insert into public.profilo_follow(uuid_profilo_follower,uuid_profilo_seguito,sottoprofilo_follower,sottoprofilo_seguito)
    values(v_own,p_target,p_source_type,p_target_type);
  insert into private.follow_daily_usage values(p_user,v_day,1)
    on conflict(sender,day) do update set used=private.follow_daily_usage.used+1;
  return jsonb_build_object('active',true,'sourceType',p_source_type);
end;
$$;


ALTER FUNCTION public.set_profile_follow_v2(p_user uuid, p_target uuid, p_target_type text, p_source_type text, p_followed boolean) OWNER TO postgres;

-- FUNCTION: public.submit_manifestazione_interesse_v1(uuid, text, text, uuid, text, text, text, boolean, boolean, text)
CREATE FUNCTION public.submit_manifestazione_interesse_v1(p_sender_user_uuid uuid, p_sender_profile_type text, p_target_kind text, p_target_uuid uuid, p_target_profile_type text, p_email text, p_phone text, p_ownership_consent boolean, p_sharing_consent boolean, p_consent_version text) RETURNS jsonb
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $_$
declare
  v_now timestamptz;
  v_day_start timestamptz;
  v_day_end timestamptz;
  v_sender_profile uuid;
  v_sender_child bigint;
  v_recipient_profile uuid;
  v_recipient_user uuid;
  v_last_interest timestamptz;
  v_email text := nullif(pg_catalog.lower(pg_catalog.btrim(p_email)), '');
  v_phone text := nullif(pg_catalog.btrim(p_phone), '');
begin
  if p_sender_user_uuid is null or p_target_uuid is null or p_target_kind is null
    or p_target_kind not in ('profilo', 'annuncio')
    or (p_target_kind = 'annuncio' and p_target_profile_type is not null)
    or p_ownership_consent is distinct from true or p_sharing_consent is distinct from true
    or p_consent_version is distinct from '2026-10-05-v1' then
    raise exception 'Invalid interest parameters or consents.' using errcode = '22023';
  end if;
  if (v_email is null and v_phone is null)
    or (v_email is not null and (pg_catalog.char_length(v_email) > 254 or v_email !~ '^[^\s@]+@[^\s@]+\.[^\s@]+$'))
    or (v_phone is not null and (pg_catalog.char_length(v_phone) > 40 or v_phone !~ '^[+\d().\s-]+$'
      or pg_catalog.char_length(pg_catalog.regexp_replace(v_phone, '\D', '', 'g')) not between 6 and 20)) then
    raise exception 'Invalid interest contacts.' using errcode = '22023';
  end if;

  -- One lock per app user covers both target cooldowns and the GLOBAL daily
  -- quota, even when simultaneous submissions select different subprofiles.
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended('interesse:' || p_sender_user_uuid::text, 0));
  v_now := pg_catalog.clock_timestamp();
  v_day_start := pg_catalog.date_trunc('day', v_now at time zone 'Europe/Rome') at time zone 'Europe/Rome';
  v_day_end := (pg_catalog.date_trunc('day', v_now at time zone 'Europe/Rome') + interval '1 day') at time zone 'Europe/Rome';

  select p.uuid into v_sender_profile from public.profilo p join public.utente u on u.utente_uuid = p.uuid_utente
    where u.utente_uuid = p_sender_user_uuid and u.registrato_il is not null and p.nascosto is false for share of p, u;
  if v_sender_profile is null then return pg_catalog.jsonb_build_object('status', 'invalid_sender'); end if;
  v_sender_child := private.interest_subprofile_id(v_sender_profile, p_sender_profile_type);
  if v_sender_child is null then return pg_catalog.jsonb_build_object('status', 'invalid_sender'); end if;

  if p_target_kind = 'annuncio' then
    select autore_annuncio into v_recipient_profile from public.annuncio
      where uuid = p_target_uuid and stato_annuncio = 'pubblicato' and profile_admin_hidden is false and nascosto is false and privato is false for share;
  else
    v_recipient_profile := p_target_uuid;
    if private.interest_subprofile_id(v_recipient_profile, p_target_profile_type) is null then
      return pg_catalog.jsonb_build_object('status', 'invalid_target');
    end if;
  end if;
  select p.uuid_utente into v_recipient_user from public.profilo p join public.utente u on u.utente_uuid = p.uuid_utente
    where p.uuid = v_recipient_profile and p.nascosto is false and u.registrato_il is not null for share of p, u;
  if v_recipient_user is null then return pg_catalog.jsonb_build_object('status', 'invalid_target'); end if;
  if v_recipient_user = p_sender_user_uuid then return pg_catalog.jsonb_build_object('status', 'own_target'); end if;

  select max(creato_il) into v_last_interest from private.manifestazioni_interesse
    where uuid_utente_mittente = p_sender_user_uuid
      and ((p_target_kind = 'annuncio' and uuid_annuncio = p_target_uuid)
        or (p_target_kind = 'profilo' and uuid_profilo_destinatario = p_target_uuid and sottoprofilo_destinatario = p_target_profile_type));
  -- A day is a duration here: 60 x 24 hours, independent of DST/session TZ.
  if v_last_interest + interval '1440 hours' > v_now then
    return pg_catalog.jsonb_build_object('status', 'target_limit', 'retryAt', v_last_interest + interval '1440 hours');
  end if;
  if (select count(*) from private.manifestazioni_interesse
      where uuid_utente_mittente = p_sender_user_uuid and creato_il >= v_day_start and creato_il < v_day_end) >= 10 then
    return pg_catalog.jsonb_build_object('status', 'daily_limit', 'retryAt', v_day_end);
  end if;

  insert into private.manifestazioni_interesse (
    uuid_utente_mittente, uuid_profilo_mittente, sottoprofilo_mittente, id_sottoprofilo_mittente,
    uuid_utente_destinatario, uuid_annuncio, uuid_profilo_destinatario, sottoprofilo_destinatario,
    email, telefono, conferma_titolarita, consenso_condivisione, versione_consensi, creato_il
  ) values (
    p_sender_user_uuid, v_sender_profile, p_sender_profile_type, v_sender_child,
    v_recipient_user, case when p_target_kind = 'annuncio' then p_target_uuid end,
    case when p_target_kind = 'profilo' then p_target_uuid end, p_target_profile_type,
    v_email, v_phone, p_ownership_consent, p_sharing_consent, p_consent_version, v_now
  );
  return pg_catalog.jsonb_build_object('status', 'success');
end;
$_$;


ALTER FUNCTION public.submit_manifestazione_interesse_v1(p_sender_user_uuid uuid, p_sender_profile_type text, p_target_kind text, p_target_uuid uuid, p_target_profile_type text, p_email text, p_phone text, p_ownership_consent boolean, p_sharing_consent boolean, p_consent_version text) OWNER TO postgres;

-- FUNCTION: public.submit_segnalazione_v1(text, uuid, uuid, text, text)
CREATE FUNCTION public.submit_segnalazione_v1(p_target_kind text, p_target_uuid uuid, p_reporter_user_uuid uuid, p_anonymous_key_hash text, p_reason text) RETURNS jsonb
    LANGUAGE plpgsql
    SET search_path TO ''
    AS $_$
declare
  v_now timestamptz := pg_catalog.clock_timestamp();
  v_reason text := nullif(pg_catalog.btrim(p_reason), '');
  v_identity_key text;
  v_last_report timestamptz;
begin
  if p_target_kind is null or p_target_kind not in ('annuncio', 'profilo') then
    raise exception 'Invalid report target kind.' using errcode = '22023';
  end if;

  if p_target_uuid is null then
    raise exception 'Invalid report target.' using errcode = '22023';
  end if;

  if pg_catalog.num_nonnulls(p_reporter_user_uuid, p_anonymous_key_hash) <> 1 then
    raise exception 'Invalid reporter identity.' using errcode = '22023';
  end if;

  if p_anonymous_key_hash is not null
    and p_anonymous_key_hash !~ '^[0-9a-f]{64}$' then
    raise exception 'Invalid anonymous reporter hash.' using errcode = '22023';
  end if;

  if v_reason is not null and pg_catalog.char_length(v_reason) > 300 then
    raise exception 'Report reason is too long.' using errcode = '22023';
  end if;

  if p_target_kind = 'annuncio' then
    if not exists (
      select 1
      from public.annuncio
      where uuid = p_target_uuid
        and stato_annuncio = 'pubblicato'
        and nascosto is false
        and privato is false
    ) then
      return pg_catalog.jsonb_build_object('status', 'invalid_target');
    end if;
  elsif not exists (
    select 1
    from public.profilo
    where uuid = p_target_uuid
      and nascosto is false
      and uuid_utente is not null
  ) then
    return pg_catalog.jsonb_build_object('status', 'invalid_target');
  end if;

  if p_reporter_user_uuid is not null and not exists (
    select 1 from public.utente where utente_uuid = p_reporter_user_uuid
  ) then
    raise exception 'Invalid reporter user.' using errcode = '22023';
  end if;

  v_identity_key := case
    when p_reporter_user_uuid is not null then 'utente:' || p_reporter_user_uuid::text
    else 'anonimo:' || p_anonymous_key_hash
  end;

  -- Serialize reports for the same identity and target so concurrent requests
  -- cannot bypass the 24-hour quota.
  perform pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(
      'segnalazione:' || p_target_kind || ':' || p_target_uuid::text || ':' || v_identity_key,
      0
    )
  );

  if p_target_kind = 'annuncio' and p_reporter_user_uuid is not null then
    select creato_il into v_last_report
    from private.segnalazioni
    where uuid_annuncio = p_target_uuid
      and uuid_utente_segnalatore = p_reporter_user_uuid
    order by creato_il desc
    limit 1;
  elsif p_target_kind = 'annuncio' then
    select creato_il into v_last_report
    from private.segnalazioni
    where uuid_annuncio = p_target_uuid
      and chiave_anonima_hash = p_anonymous_key_hash
    order by creato_il desc
    limit 1;
  elsif p_reporter_user_uuid is not null then
    select creato_il into v_last_report
    from private.segnalazioni
    where uuid_profilo = p_target_uuid
      and uuid_utente_segnalatore = p_reporter_user_uuid
    order by creato_il desc
    limit 1;
  else
    select creato_il into v_last_report
    from private.segnalazioni
    where uuid_profilo = p_target_uuid
      and chiave_anonima_hash = p_anonymous_key_hash
    order by creato_il desc
    limit 1;
  end if;

  if v_last_report is not null and v_last_report + interval '24 hours' > v_now then
    return pg_catalog.jsonb_build_object(
      'status', 'rate_limited',
      'retryAt', v_last_report + interval '24 hours'
    );
  end if;

  insert into private.segnalazioni (
    uuid_annuncio,
    uuid_profilo,
    uuid_utente_segnalatore,
    chiave_anonima_hash,
    motivazione,
    creato_il
  ) values (
    case when p_target_kind = 'annuncio' then p_target_uuid end,
    case when p_target_kind = 'profilo' then p_target_uuid end,
    p_reporter_user_uuid,
    p_anonymous_key_hash,
    v_reason,
    v_now
  );

  return pg_catalog.jsonb_build_object('status', 'success');
end;
$_$;


ALTER FUNCTION public.submit_segnalazione_v1(p_target_kind text, p_target_uuid uuid, p_reporter_user_uuid uuid, p_anonymous_key_hash text, p_reason text) OWNER TO postgres;

-- COMMENT: public.FUNCTION submit_segnalazione_v1(p_target_kind text, p_target_uuid uuid, p_reporter_user_uuid uuid, p_anonymous_key_hash text, p_reason text)
COMMENT ON FUNCTION public.submit_segnalazione_v1(p_target_kind text, p_target_uuid uuid, p_reporter_user_uuid uuid, p_anonymous_key_hash text, p_reason text) IS 'Inserisce una segnalazione e applica una quota di 24 ore per identita e bersaglio.';

-- TABLE: private.admin_audit_event_v1
CREATE TABLE private.admin_audit_event_v1 (
    event_uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    occurred_at timestamp with time zone DEFAULT statement_timestamp() NOT NULL,
    correlation_uuid uuid NOT NULL,
    actor_auth_user_uuid uuid,
    actor_utente_uuid uuid,
    action text NOT NULL,
    resource_type text NOT NULL,
    resource_uuid uuid,
    outcome text NOT NULL,
    reason text,
    failure_code text,
    changes jsonb DEFAULT '{}'::jsonb NOT NULL,
    details jsonb DEFAULT '{}'::jsonb NOT NULL,
    CONSTRAINT admin_audit_actor_v1 CHECK ((((actor_utente_uuid IS NULL) OR (actor_auth_user_uuid IS NOT NULL)) AND (((outcome COLLATE "C") <> 'success'::text) OR ((actor_auth_user_uuid IS NOT NULL) AND (actor_utente_uuid IS NOT NULL))))),
    CONSTRAINT admin_audit_event_v1_occurred_at_check CHECK (isfinite(occurred_at)),
    CONSTRAINT admin_audit_payload_v1 CHECK ((private.admin_audit_payload_valid_v1(action, outcome, reason, failure_code, changes, details) IS TRUE)),
    CONSTRAINT admin_audit_resource_v1 CHECK (
CASE
    WHEN (action = 'distribution.save'::text) THEN ((resource_type = 'distribution'::text) AND ((outcome = 'failure'::text) OR (resource_uuid IS NOT NULL)))
    WHEN (action = 'distribution.channel_save'::text) THEN ((resource_type = 'distribution_channel'::text) AND ((outcome = 'failure'::text) OR (resource_uuid IS NOT NULL)))
    ELSE
    CASE
        WHEN (action = ANY (ARRAY['auth.login'::text, 'auth.logout'::text, 'auth.access_denied'::text])) THEN ((resource_type = 'session'::text) AND ((outcome = 'failure'::text) OR (resource_uuid IS NOT NULL)))
        WHEN (action = 'announcement.export'::text) THEN ((resource_type = 'announcement_export'::text) AND (resource_uuid IS NULL))
        WHEN (action = 'report.update'::text) THEN ((resource_type = 'report'::text) AND ((outcome = 'failure'::text) OR (resource_uuid IS NOT NULL)))
        WHEN (action = 'invitation.consider'::text) THEN ((resource_type = 'invitation'::text) AND ((outcome = 'failure'::text) OR (resource_uuid IS NOT NULL)))
        WHEN (action = ANY (ARRAY['profile.verify'::text, 'profile.unverify'::text, 'profile.hide'::text, 'profile.show'::text])) THEN ((resource_type = 'profile'::text) AND ((outcome = 'failure'::text) OR (resource_uuid IS NOT NULL)))
        ELSE ((resource_type = 'announcement'::text) AND ((outcome = 'failure'::text) OR (resource_uuid IS NOT NULL)))
    END
END)
);


ALTER TABLE private.admin_audit_event_v1 OWNER TO postgres;

-- COMMENT: private.TABLE admin_audit_event_v1
COMMENT ON TABLE private.admin_audit_event_v1 IS 'Private Admin audit. No direct API access. UTC instants; retained for 12 calendar months. Actor identifiers survive account deletion; correlation is not unique.';

-- TABLE: private.admin_creation_submission_v1
CREATE TABLE private.admin_creation_submission_v1 (
    actor_auth_uuid uuid NOT NULL,
    submission_uuid uuid NOT NULL,
    publication_uuid uuid NOT NULL,
    payload_hash text NOT NULL,
    source text NOT NULL,
    message_url text,
    original_text text,
    reference_email text,
    authorized_at timestamp with time zone DEFAULT statement_timestamp() NOT NULL,
    source_channel_id uuid,
    CONSTRAINT admin_creation_submission_v1_check CHECK (((COALESCE(length(original_text), 0) <= 50000) AND (COALESCE(length(message_url), 0) <= 2048) AND (COALESCE(length(reference_email), 0) <= 254))),
    CONSTRAINT admin_creation_submission_v1_check1 CHECK (((source = 'whatsapp'::text) OR ((message_url IS NULL) AND (original_text IS NULL)))),
    CONSTRAINT admin_creation_submission_v1_payload_hash_check CHECK ((payload_hash ~ '^[a-f0-9]{64}$'::text)),
    CONSTRAINT admin_creation_submission_v1_source_check CHECK ((source = ANY (ARRAY['manual'::text, 'whatsapp'::text])))
);


ALTER TABLE private.admin_creation_submission_v1 OWNER TO postgres;

-- TABLE: private.admin_session_policy_v1
CREATE TABLE private.admin_session_policy_v1 (
    singleton boolean DEFAULT true NOT NULL,
    verified_at timestamp with time zone,
    timebox_seconds integer,
    inactivity_timeout_seconds integer,
    single_session_per_user boolean DEFAULT false NOT NULL,
    unsupported_auth_settings boolean DEFAULT true NOT NULL,
    CONSTRAINT admin_session_policy_v1_inactivity_timeout_seconds_check CHECK ((inactivity_timeout_seconds > 0)),
    CONSTRAINT admin_session_policy_v1_singleton_check CHECK (singleton),
    CONSTRAINT admin_session_policy_v1_timebox_seconds_check CHECK ((timebox_seconds > 0))
);


ALTER TABLE private.admin_session_policy_v1 OWNER TO postgres;

-- COMMENT: private.TABLE admin_session_policy_v1
COMMENT ON TABLE private.admin_session_policy_v1 IS 'Operator-verified mirror of effective Auth settings, not a replacement for them. NULL verified_at disables Admin. Single-session/tag/AAL policies require integration before activation.';

-- TABLE: private.admin_trash_release_v1
CREATE TABLE private.admin_trash_release_v1 (
    singleton boolean DEFAULT true NOT NULL,
    enabled boolean DEFAULT false NOT NULL,
    CONSTRAINT admin_trash_release_v1_singleton_check CHECK (singleton)
);


ALTER TABLE private.admin_trash_release_v1 OWNER TO postgres;

-- TABLE: private.announcement_activity
CREATE TABLE private.announcement_activity (
    announcement_id uuid NOT NULL,
    content_hash text NOT NULL
);

ALTER TABLE ONLY private.announcement_activity FORCE ROW LEVEL SECURITY;


ALTER TABLE private.announcement_activity OWNER TO postgres;

-- TABLE: private.announcement_submission
CREATE TABLE private.announcement_submission (
    submission_id uuid NOT NULL,
    announcement_id uuid,
    utente_id uuid NOT NULL,
    normalized_email text NOT NULL,
    anonymous_at_publish boolean NOT NULL,
    terms_version text NOT NULL,
    privacy_version text NOT NULL,
    data_confirmed_at timestamp with time zone DEFAULT now() NOT NULL,
    terms_accepted_at timestamp with time zone DEFAULT now() NOT NULL,
    privacy_accepted_at timestamp with time zone DEFAULT now() NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    requested_visibility text DEFAULT 'gratuito'::text NOT NULL,
    requested_announcement_id uuid,
    stripe_checkout_session_id text,
    stripe_payment_intent_id text,
    stripe_price_id text,
    stripe_checkout_status text,
    stripe_payment_status text,
    stripe_checkout_attempt integer DEFAULT 0 NOT NULL,
    paid_at timestamp with time zone,
    refund_required_at timestamp with time zone,
    stripe_refund_id text,
    stripe_refund_status text,
    refunded_at timestamp with time zone,
    stripe_amount_subtotal integer,
    stripe_amount_total integer,
    newsletter_subscribed boolean,
    newsletter_choice_at timestamp with time zone,
    CONSTRAINT announcement_submission_checkout_attempt_check CHECK (((stripe_checkout_attempt >= 0) AND (stripe_checkout_attempt <= 1000))),
    CONSTRAINT announcement_submission_normalized_email_check CHECK (((normalized_email = lower(btrim(normalized_email))) AND ((char_length(normalized_email) >= 3) AND (char_length(normalized_email) <= 254)))),
    CONSTRAINT announcement_submission_paid_checkout_check CHECK (((paid_at IS NULL) OR ((requested_visibility = 'prioritario'::text) AND (stripe_checkout_session_id IS NOT NULL) AND (stripe_payment_status = 'paid'::text)))),
    CONSTRAINT announcement_submission_privacy_version_check CHECK (((char_length(btrim(privacy_version)) >= 1) AND (char_length(btrim(privacy_version)) <= 100))),
    CONSTRAINT announcement_submission_stripe_amounts_check CHECK ((((stripe_amount_subtotal IS NULL) AND (stripe_amount_total IS NULL)) OR ((stripe_amount_subtotal >= 0) AND ((stripe_amount_total >= 0) AND (stripe_amount_total <= stripe_amount_subtotal))))),
    CONSTRAINT announcement_submission_terms_version_check CHECK (((char_length(btrim(terms_version)) >= 1) AND (char_length(btrim(terms_version)) <= 100))),
    CONSTRAINT announcement_submission_visibility_check CHECK ((requested_visibility = ANY (ARRAY['gratuito'::text, 'prioritario'::text])))
);

ALTER TABLE ONLY private.announcement_submission FORCE ROW LEVEL SECURITY;


ALTER TABLE private.announcement_submission OWNER TO postgres;

-- COMMENT: private.COLUMN announcement_submission.refund_required_at
COMMENT ON COLUMN private.announcement_submission.refund_required_at IS 'Segnala un pagamento da rimborsare manualmente perché l’annuncio è stato rifiutato o eliminato prima dell’attivazione.';

-- COMMENT: private.COLUMN announcement_submission.stripe_amount_subtotal
COMMENT ON COLUMN private.announcement_submission.stripe_amount_subtotal IS 'Importo Stripe prima di sconti e tasse, espresso nell''unità minima della valuta.';

-- COMMENT: private.COLUMN announcement_submission.stripe_amount_total
COMMENT ON COLUMN private.announcement_submission.stripe_amount_total IS 'Importo Stripe effettivamente addebitato dopo sconti e tasse, espresso nell''unità minima della valuta.';

-- TABLE: private.announcement_whatsapp_v1
CREATE TABLE private.announcement_whatsapp_v1 (
    announcement_id uuid NOT NULL,
    known_website boolean DEFAULT false NOT NULL,
    message_text text DEFAULT ''::text NOT NULL,
    message_url text,
    template_version text DEFAULT ''::text NOT NULL,
    content_fingerprint text,
    version bigint DEFAULT 0 NOT NULL,
    updated_by uuid,
    updated_at timestamp with time zone,
    CONSTRAINT announcement_whatsapp_v1_message_text_check CHECK ((length(message_text) <= 50000)),
    CONSTRAINT announcement_whatsapp_v1_message_url_check CHECK ((length(message_url) <= 2048)),
    CONSTRAINT announcement_whatsapp_v1_template_version_check CHECK ((length(template_version) <= 120)),
    CONSTRAINT announcement_whatsapp_v1_version_check CHECK (((version >= 0) AND (version <= '9007199254740991'::bigint)))
);


ALTER TABLE private.announcement_whatsapp_v1 OWNER TO postgres;

-- TABLE: private.annunci_notificati
CREATE TABLE private.annunci_notificati (
    annuncio uuid NOT NULL
);

ALTER TABLE ONLY private.annunci_notificati FORCE ROW LEVEL SECURITY;


ALTER TABLE private.annunci_notificati OWNER TO postgres;

-- TABLE: private.distribution_channel_v1
CREATE TABLE private.distribution_channel_v1 (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    channel_key text NOT NULL,
    url text NOT NULL,
    region text,
    active boolean DEFAULT true NOT NULL,
    version integer DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT distribution_channel_v1_channel_key_check CHECK ((channel_key ~ '^[A-Za-z0-9_-]{5,200}$'::text)),
    CONSTRAINT distribution_channel_v1_name_check CHECK (((length(btrim(name)) >= 1) AND (length(btrim(name)) <= 120)))
);


ALTER TABLE private.distribution_channel_v1 OWNER TO postgres;

-- TABLE: private.distribution_receipt_v1
CREATE TABLE private.distribution_receipt_v1 (
    request_id uuid NOT NULL,
    actor_id uuid NOT NULL,
    input_hash text NOT NULL,
    result jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE private.distribution_receipt_v1 OWNER TO postgres;

-- TABLE: private.distribution_record_v1
CREATE TABLE private.distribution_record_v1 (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    publication_key text NOT NULL,
    announcement_id uuid,
    channel_id uuid,
    legacy_id uuid,
    title text DEFAULT ''::text NOT NULL,
    message_text text DEFAULT ''::text NOT NULL,
    message_url text,
    template_version text DEFAULT ''::text NOT NULL,
    source_hash text,
    confirmed boolean DEFAULT false NOT NULL,
    manual boolean DEFAULT false NOT NULL,
    superseded boolean DEFAULT false NOT NULL,
    version integer DEFAULT 0 NOT NULL,
    posted_at timestamp with time zone,
    updated_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    origin_import boolean DEFAULT false NOT NULL,
    CONSTRAINT distribution_record_v1_check CHECK (((NOT manual) OR (confirmed AND (message_url IS NULL)))),
    CONSTRAINT distribution_record_v1_check1 CHECK ((confirmed = (manual OR (message_url IS NOT NULL)))),
    CONSTRAINT distribution_record_v1_check2 CHECK (((channel_id IS NOT NULL) OR (legacy_id IS NOT NULL))),
    CONSTRAINT distribution_record_v1_message_text_check CHECK ((length(message_text) <= 50000))
);


ALTER TABLE private.distribution_record_v1 OWNER TO postgres;

-- TABLE: private.distribution_revision_v1
CREATE TABLE private.distribution_revision_v1 (
    record_id uuid NOT NULL,
    version integer NOT NULL,
    snapshot jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


ALTER TABLE private.distribution_revision_v1 OWNER TO postgres;

-- TABLE: private.follow_daily_usage
CREATE TABLE private.follow_daily_usage (
    sender uuid NOT NULL,
    day date NOT NULL,
    used smallint NOT NULL,
    CONSTRAINT follow_daily_usage_used_check CHECK (((used >= 1) AND (used <= 30)))
);

ALTER TABLE ONLY private.follow_daily_usage FORCE ROW LEVEL SECURITY;


ALTER TABLE private.follow_daily_usage OWNER TO postgres;

-- TABLE: private.follow_legacy_archive
CREATE TABLE private.follow_legacy_archive (
    uuid_profilo_follower uuid NOT NULL,
    uuid_profilo_seguito uuid NOT NULL,
    creato_il timestamp with time zone NOT NULL
);

ALTER TABLE ONLY private.follow_legacy_archive FORCE ROW LEVEL SECURITY;


ALTER TABLE private.follow_legacy_archive OWNER TO postgres;

-- TABLE: private.manifestazioni_interesse
CREATE TABLE private.manifestazioni_interesse (
    id bigint NOT NULL,
    uuid_utente_mittente uuid NOT NULL,
    uuid_profilo_mittente uuid NOT NULL,
    sottoprofilo_mittente text NOT NULL,
    id_sottoprofilo_mittente bigint NOT NULL,
    uuid_utente_destinatario uuid NOT NULL,
    uuid_annuncio uuid,
    uuid_profilo_destinatario uuid,
    sottoprofilo_destinatario text,
    email text,
    telefono text,
    conferma_titolarita boolean NOT NULL,
    consenso_condivisione boolean NOT NULL,
    versione_consensi text NOT NULL,
    creato_il timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT interessi_contatto_check CHECK ((num_nonnulls(email, telefono) >= 1)),
    CONSTRAINT interessi_destinatario_check CHECK (((num_nonnulls(uuid_annuncio, uuid_profilo_destinatario) = 1) AND (((uuid_profilo_destinatario IS NOT NULL) AND (sottoprofilo_destinatario IS NOT NULL)) OR ((uuid_annuncio IS NOT NULL) AND (sottoprofilo_destinatario IS NULL))))),
    CONSTRAINT interessi_destinatario_type_check CHECK (((sottoprofilo_destinatario IS NULL) OR (sottoprofilo_destinatario = ANY (ARRAY['giocatore'::text, 'squadra'::text, 'staff-sportivo'::text, 'arbitro'::text, 'torneo-evento'::text, 'campi-impianti-sportivi'::text, 'servizi-consulenze'::text, 'creators'::text])))),
    CONSTRAINT interessi_email_check CHECK (((email IS NULL) OR ((email = lower(btrim(email))) AND ((char_length(email) >= 3) AND (char_length(email) <= 254)) AND (email ~ '^[^\s@]+@[^\s@]+\.[^\s@]+$'::text)))),
    CONSTRAINT interessi_mittente_type_check CHECK ((sottoprofilo_mittente = ANY (ARRAY['giocatore'::text, 'squadra'::text, 'staff-sportivo'::text, 'arbitro'::text, 'torneo-evento'::text, 'campi-impianti-sportivi'::text, 'servizi-consulenze'::text, 'creators'::text]))),
    CONSTRAINT interessi_no_self_check CHECK ((uuid_utente_mittente <> uuid_utente_destinatario)),
    CONSTRAINT interessi_telefono_check CHECK (((telefono IS NULL) OR ((telefono = btrim(telefono)) AND ((char_length(telefono) >= 6) AND (char_length(telefono) <= 40)) AND (telefono ~ '^[+\d().\s-]+$'::text) AND ((char_length(regexp_replace(telefono, '\D'::text, ''::text, 'g'::text)) >= 6) AND (char_length(regexp_replace(telefono, '\D'::text, ''::text, 'g'::text)) <= 20))))),
    CONSTRAINT manifestazioni_interesse_conferma_titolarita_check CHECK ((conferma_titolarita IS TRUE)),
    CONSTRAINT manifestazioni_interesse_consenso_condivisione_check CHECK ((consenso_condivisione IS TRUE)),
    CONSTRAINT manifestazioni_interesse_versione_consensi_check CHECK ((versione_consensi = '2026-10-05-v1'::text))
);

ALTER TABLE ONLY private.manifestazioni_interesse FORCE ROW LEVEL SECURITY;


ALTER TABLE private.manifestazioni_interesse OWNER TO postgres;

-- COMMENT: private.TABLE manifestazioni_interesse
COMMENT ON TABLE private.manifestazioni_interesse IS 'Interessi con recapiti condivisi e conferme esplicite, destinati al futuro Centro notifiche.';

-- COMMENT: private.COLUMN manifestazioni_interesse.versione_consensi
COMMENT ON COLUMN private.manifestazioni_interesse.versione_consensi IS '2026-10-05-v1: conferma titolarità/autorizzazione e consenso condivisione; testi in interest-model.ts.';

-- SEQUENCE: private.manifestazioni_interesse_id_seq
ALTER TABLE private.manifestazioni_interesse ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME private.manifestazioni_interesse_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- TABLE: private.notifiche
CREATE TABLE private.notifiche (
    id bigint NOT NULL,
    destinatario uuid NOT NULL,
    tipo text NOT NULL,
    evento text NOT NULL,
    dati jsonb DEFAULT '{}'::jsonb NOT NULL,
    interesse_id bigint,
    creato_il timestamp with time zone DEFAULT clock_timestamp() NOT NULL,
    letto_il timestamp with time zone,
    CONSTRAINT notifiche_tipo_check CHECK ((tipo = ANY (ARRAY['interesse'::text, 'follower'::text, 'annuncio_seguito'::text, 'stato_annuncio'::text, 'segnalazione'::text, 'profilo_speciale'::text, 'novita'::text])))
);

ALTER TABLE ONLY private.notifiche FORCE ROW LEVEL SECURITY;


ALTER TABLE private.notifiche OWNER TO postgres;

-- SEQUENCE: private.notifiche_id_seq
ALTER TABLE private.notifiche ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME private.notifiche_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- TABLE: private.profile_activity
CREATE TABLE private.profile_activity (
    profile_id uuid NOT NULL,
    profile_type text NOT NULL,
    content_hash text NOT NULL,
    last_activity timestamp with time zone NOT NULL
);

ALTER TABLE ONLY private.profile_activity FORCE ROW LEVEL SECURITY;


ALTER TABLE private.profile_activity OWNER TO postgres;

-- TABLE: private.publish_email_otp_request
CREATE TABLE private.publish_email_otp_request (
    email_hash text NOT NULL,
    requested_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT publish_email_otp_request_email_hash_check CHECK ((email_hash ~ '^[0-9a-f]{64}$'::text))
);

ALTER TABLE ONLY private.publish_email_otp_request FORCE ROW LEVEL SECURITY;


ALTER TABLE private.publish_email_otp_request OWNER TO postgres;

-- TABLE: private.regional_publication
CREATE TABLE private.regional_publication (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    submission_id uuid,
    owner_id uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    followers_notified boolean DEFAULT false NOT NULL
);


ALTER TABLE private.regional_publication OWNER TO postgres;

-- TABLE: private.regional_publication_backup
CREATE TABLE private.regional_publication_backup (
    announcement_id uuid NOT NULL,
    captured_at timestamp with time zone DEFAULT now() NOT NULL,
    reason text NOT NULL,
    snapshot jsonb NOT NULL
);


ALTER TABLE private.regional_publication_backup OWNER TO postgres;

-- TABLE: private.regional_publication_context
CREATE TABLE private.regional_publication_context (
    transaction_id bigint NOT NULL,
    mode text NOT NULL,
    CONSTRAINT regional_publication_context_mode_check CHECK ((mode = ANY (ARRAY['publish'::text, 'backfill'::text, 'admin_create'::text])))
);


ALTER TABLE private.regional_publication_context OWNER TO postgres;

-- TABLE: private.regional_publication_item
CREATE TABLE private.regional_publication_item (
    publication_id uuid NOT NULL,
    announcement_id uuid NOT NULL,
    region text
);


ALTER TABLE private.regional_publication_item OWNER TO postgres;

-- TABLE: private.regional_publication_release
CREATE TABLE private.regional_publication_release (
    singleton boolean DEFAULT true NOT NULL,
    enabled boolean DEFAULT false NOT NULL,
    CONSTRAINT regional_publication_release_singleton_check CHECK (singleton)
);


ALTER TABLE private.regional_publication_release OWNER TO postgres;

-- TABLE: private.registration_intent
CREATE TABLE private.registration_intent (
    token uuid DEFAULT gen_random_uuid() NOT NULL,
    normalized_email text NOT NULL,
    payload jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    expires_at timestamp with time zone DEFAULT (now() + '00:15:00'::interval) NOT NULL,
    CONSTRAINT registration_intent_normalized_email_check CHECK (((normalized_email = lower(btrim(normalized_email))) AND ((char_length(normalized_email) >= 3) AND (char_length(normalized_email) <= 254)))),
    CONSTRAINT registration_intent_payload_check CHECK ((jsonb_typeof(payload) = 'object'::text)),
    CONSTRAINT registration_intent_valid_lifetime CHECK ((expires_at > created_at))
);


ALTER TABLE private.registration_intent OWNER TO postgres;

-- TABLE: private.segnalazioni
CREATE TABLE private.segnalazioni (
    id bigint NOT NULL,
    uuid_annuncio uuid,
    uuid_profilo uuid,
    uuid_utente_segnalatore uuid,
    chiave_anonima_hash text,
    motivazione text,
    creato_il timestamp with time zone DEFAULT now() NOT NULL,
    admin_uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    stato text DEFAULT 'open'::text NOT NULL,
    nota_interna text DEFAULT ''::text NOT NULL,
    versione integer DEFAULT 0 NOT NULL,
    aggiornata_il timestamp with time zone,
    aggiornata_da uuid,
    CONSTRAINT segnalazioni_chiave_anonima_hash_check CHECK (((chiave_anonima_hash IS NULL) OR (chiave_anonima_hash ~ '^[0-9a-f]{64}$'::text))),
    CONSTRAINT segnalazioni_identity_check CHECK ((num_nonnulls(uuid_utente_segnalatore, chiave_anonima_hash) <= 1)),
    CONSTRAINT segnalazioni_motivazione_check CHECK (((motivazione IS NULL) OR ((motivazione = btrim(motivazione)) AND ((char_length(motivazione) >= 1) AND (char_length(motivazione) <= 300))))),
    CONSTRAINT segnalazioni_nota_interna_check CHECK ((char_length(nota_interna) <= 1000)),
    CONSTRAINT segnalazioni_stato_check CHECK ((stato = ANY (ARRAY['open'::text, 'working'::text, 'resolved'::text, 'archived'::text]))),
    CONSTRAINT segnalazioni_target_check CHECK ((num_nonnulls(uuid_annuncio, uuid_profilo) = 1)),
    CONSTRAINT segnalazioni_versione_check CHECK ((versione >= 0))
);

ALTER TABLE ONLY private.segnalazioni FORCE ROW LEVEL SECURITY;


ALTER TABLE private.segnalazioni OWNER TO postgres;

-- COMMENT: private.TABLE segnalazioni
COMMENT ON TABLE private.segnalazioni IS 'Segnalazioni inviate sui singoli annunci e profili pubblici.';

-- COMMENT: private.COLUMN segnalazioni.uuid_utente_segnalatore
COMMENT ON COLUMN private.segnalazioni.uuid_utente_segnalatore IS 'UUID interno dell utente autenticato; NULL per le segnalazioni anonime o se l utente viene eliminato.';

-- COMMENT: private.COLUMN segnalazioni.chiave_anonima_hash
COMMENT ON COLUMN private.segnalazioni.chiave_anonima_hash IS 'Digest SHA-256 dello pseudonimo anonimo conservato nel cookie HttpOnly.';

-- SEQUENCE: private.segnalazioni_id_seq
ALTER TABLE private.segnalazioni ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME private.segnalazioni_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- TABLE: public.annuncio
CREATE TABLE public.annuncio (
    uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    tipologia_annuncio text NOT NULL,
    autore_annuncio uuid,
    stato_annuncio text,
    info_stato_annuncio text,
    livello_annuncio text,
    privato boolean DEFAULT false,
    creato_il timestamp with time zone DEFAULT (now() AT TIME ZONE 'utc'::text),
    creato_da uuid,
    ultima_modifica_il timestamp with time zone DEFAULT (now() AT TIME ZONE 'utc'::text),
    ultima_modifica_da uuid,
    nascosto boolean DEFAULT false,
    priorita_attiva boolean DEFAULT false NOT NULL,
    priorita_inizio_il timestamp with time zone,
    priorita_fine_il timestamp with time zone,
    titolo_annuncio text,
    oscurato_da_admin boolean DEFAULT false NOT NULL,
    eliminato_il timestamp with time zone,
    eliminato_da uuid,
    gruppo_pubblicazione uuid,
    regione_pubblicazione text,
    profile_admin_hidden boolean DEFAULT false NOT NULL,
    CONSTRAINT annuncio_priorita_attiva_check CHECK (((NOT priorita_attiva) OR ((livello_annuncio = 'prioritario'::text) AND (priorita_inizio_il IS NOT NULL) AND (priorita_fine_il IS NOT NULL) AND (stato_annuncio = 'pubblicato'::text)))),
    CONSTRAINT annuncio_priorita_periodo_check CHECK (((priorita_fine_il IS NULL) OR ((priorita_inizio_il IS NOT NULL) AND (priorita_fine_il > priorita_inizio_il)))),
    CONSTRAINT annuncio_publication_region_valid CHECK (((regione_pubblicazione IS NULL) OR (regione_pubblicazione = ANY (ARRAY['Abruzzo'::text, 'Basilicata'::text, 'Calabria'::text, 'Campania'::text, 'Emilia-Romagna'::text, 'Friuli-Venezia Giulia'::text, 'Lazio'::text, 'Liguria'::text, 'Lombardia'::text, 'Marche'::text, 'Molise'::text, 'Piemonte'::text, 'Puglia'::text, 'Sardegna'::text, 'Sicilia'::text, 'Toscana'::text, 'Trentino-Alto Adige'::text, 'Umbria'::text, 'Valle d''Aosta'::text, 'Veneto'::text])))),
    CONSTRAINT annuncio_titolo_annuncio_max_length CHECK (((titolo_annuncio IS NULL) OR (char_length(btrim(titolo_annuncio)) <= 50))),
    CONSTRAINT annuncio_trash_metadata_v1 CHECK ((((eliminato_il IS NULL) = (eliminato_da IS NULL)) AND ((eliminato_il IS NULL) OR (isfinite(eliminato_il) AND (nascosto IS TRUE) AND oscurato_da_admin))))
);


ALTER TABLE public.annuncio OWNER TO postgres;

-- COMMENT: public.TABLE annuncio
COMMENT ON TABLE public.annuncio IS 'Annuncio pubblicato da un profilo';

-- COMMENT: public.COLUMN annuncio.uuid
COMMENT ON COLUMN public.annuncio.uuid IS 'UUID univoco per ciascuna entry';

-- COMMENT: public.COLUMN annuncio.tipologia_annuncio
COMMENT ON COLUMN public.annuncio.tipologia_annuncio IS 'Definisce a quale tabella specializzata si riferisce questo annuncio. Esempio: "_squadra_cerca_giocatore"';

-- COMMENT: public.COLUMN annuncio.autore_annuncio
COMMENT ON COLUMN public.annuncio.autore_annuncio IS 'UUID del profilo utente, autore dell''annuncio';

-- COMMENT: public.COLUMN annuncio.stato_annuncio
COMMENT ON COLUMN public.annuncio.stato_annuncio IS 'Definisce lo stato dell''annuncio. Esempio: "In attesa di conferma"';

-- COMMENT: public.COLUMN annuncio.info_stato_annuncio
COMMENT ON COLUMN public.annuncio.info_stato_annuncio IS 'Eventuali informazioni aggiuntive che comunicano all''autore dell''annuncio la motivazione dello stato. Esempio: "Rifiutato a causa di descrizione mancante"';

-- COMMENT: public.COLUMN annuncio.livello_annuncio
COMMENT ON COLUMN public.annuncio.livello_annuncio IS 'Eventuale grado aggiuntivo assegnato in base alla visiblità acquistata o a una tipologia di annuncio speciale';

-- COMMENT: public.COLUMN annuncio.privato
COMMENT ON COLUMN public.annuncio.privato IS 'Nasconde l''annuncio dagli utenti pubblici, eccetto dall''autore e gli utenti con privilegi elevati.';

-- COMMENT: public.COLUMN annuncio.priorita_inizio_il
COMMENT ON COLUMN public.annuncio.priorita_inizio_il IS 'Inizio dei 7 giorni prioritari, impostato quando un annuncio pagato viene approvato.';

-- COMMENT: public.COLUMN annuncio.oscurato_da_admin
COMMENT ON COLUMN public.annuncio.oscurato_da_admin IS 'Administrative hold. Owners cannot clear this flag or make the row visible while held.';

-- COMMENT: public.COLUMN annuncio.profile_admin_hidden
COMMENT ON COLUMN public.annuncio.profile_admin_hidden IS 'Derived hold from author/type. Independent from privacy, review and individual Admin moderation.';

-- TABLE: public.annuncio_arbitro
CREATE TABLE public.annuncio_arbitro (
    uuid_annuncio uuid NOT NULL,
    tipologie_sport text[],
    categorie_ricercate text[],
    disponibilita_occupazione text,
    disponibilita_spostamento text,
    lista_esperienze jsonb,
    automunito text,
    descrizione_aggiuntiva text,
    info_mostrate jsonb,
    qualifiche_licenze jsonb DEFAULT '[]'::jsonb NOT NULL
);


ALTER TABLE public.annuncio_arbitro OWNER TO postgres;

-- COMMENT: public.TABLE annuncio_arbitro
COMMENT ON TABLE public.annuncio_arbitro IS 'Annuncio specifico di un arbitro';

-- TABLE: public.annuncio_campo_impianto
CREATE TABLE public.annuncio_campo_impianto (
    uuid_annuncio uuid NOT NULL,
    tipologie_sport text[],
    orari jsonb,
    costo_partenza integer,
    servizi_inclusi text,
    descrizione_aggiuntiva text,
    info_mostrate jsonb,
    indirizzo text
);


ALTER TABLE public.annuncio_campo_impianto OWNER TO postgres;

-- COMMENT: public.TABLE annuncio_campo_impianto
COMMENT ON TABLE public.annuncio_campo_impianto IS 'Annuncio specifico di un campo o impianto sportivo';

-- COMMENT: public.COLUMN annuncio_campo_impianto.indirizzo
COMMENT ON COLUMN public.annuncio_campo_impianto.indirizzo IS 'Required structured address for facility announcements. Legacy announcements may remain null.';

-- TABLE: public.annuncio_creator
CREATE TABLE public.annuncio_creator (
    uuid_annuncio uuid NOT NULL,
    titolo_post text,
    descrizione_post text,
    contenuto_post text,
    descrizione_aggiuntiva text,
    info_mostrate jsonb
);


ALTER TABLE public.annuncio_creator OWNER TO postgres;

-- COMMENT: public.TABLE annuncio_creator
COMMENT ON TABLE public.annuncio_creator IS 'Annuncio specifico di un content creator';

-- TABLE: public.annuncio_generico
CREATE TABLE public.annuncio_generico (
    titolo text NOT NULL,
    contenuto text,
    uuid_annuncio uuid NOT NULL
);


ALTER TABLE public.annuncio_generico OWNER TO postgres;

-- COMMENT: public.TABLE annuncio_generico
COMMENT ON TABLE public.annuncio_generico IS 'Annuncio generico minimale composto da titolo e contenuto';

-- TABLE: public.annuncio_giocatore
CREATE TABLE public.annuncio_giocatore (
    uuid_annuncio uuid NOT NULL,
    tipologie_sport text[],
    ruoli_principali text[],
    ruoli_secondari text[],
    descrizione_aggiuntiva text,
    info_mostrate jsonb,
    categorie_ricercate text[]
);


ALTER TABLE public.annuncio_giocatore OWNER TO postgres;

-- COMMENT: public.TABLE annuncio_giocatore
COMMENT ON TABLE public.annuncio_giocatore IS 'Annuncio specifico di un giocatore';

-- TABLE: public.annuncio_salvato
CREATE TABLE public.annuncio_salvato (
    uuid_utente uuid NOT NULL,
    uuid_annuncio uuid NOT NULL,
    salvato_il timestamp with time zone DEFAULT now() NOT NULL
);

ALTER TABLE ONLY public.annuncio_salvato FORCE ROW LEVEL SECURITY;


ALTER TABLE public.annuncio_salvato OWNER TO postgres;

-- COMMENT: public.TABLE annuncio_salvato
COMMENT ON TABLE public.annuncio_salvato IS 'Private bookmarks. Hidden announcements retain their original saved timestamp.';

-- TABLE: public.annuncio_servizi_consulenze
CREATE TABLE public.annuncio_servizi_consulenze (
    uuid_annuncio uuid NOT NULL,
    tipologie_sport jsonb,
    figura_professionale text[],
    specializzazione text,
    presentazione_servizi text,
    lista_esperienze jsonb,
    automunito text,
    descrizione_aggiuntiva text,
    info_mostrate jsonb,
    qualifiche_licenze jsonb DEFAULT '[]'::jsonb NOT NULL
);


ALTER TABLE public.annuncio_servizi_consulenze OWNER TO postgres;

-- TABLE: public.annuncio_squadra_cerca_giocatore
CREATE TABLE public.annuncio_squadra_cerca_giocatore (
    uuid_annuncio uuid NOT NULL,
    tipologie_sport text[],
    ruoli_principali text[],
    ruoli_secondari text[],
    annate_ricercate text[],
    stagione text,
    descrizione_aggiuntiva text,
    info_mostrate jsonb,
    annata_da smallint,
    annata_a smallint,
    gruppo_squadra text,
    CONSTRAINT annuncio_squadra_cerca_giocatore_annate_intervallo_check CHECK ((((annata_da IS NULL) AND (annata_a IS NULL)) OR ((annata_da IS NOT NULL) AND (annata_a IS NOT NULL) AND ((annata_da >= 1900) AND (annata_da <= 9999)) AND ((annata_a >= annata_da) AND (annata_a <= 9999))))),
    CONSTRAINT annuncio_squadra_cerca_giocatore_gruppo_squadra_check CHECK ((char_length(gruppo_squadra) <= 160))
);


ALTER TABLE public.annuncio_squadra_cerca_giocatore OWNER TO postgres;

-- COMMENT: public.TABLE annuncio_squadra_cerca_giocatore
COMMENT ON TABLE public.annuncio_squadra_cerca_giocatore IS 'Annuncio specifico di una squadra, cercante un giocatore';

-- TABLE: public.annuncio_squadra_cerca_partita
CREATE TABLE public.annuncio_squadra_cerca_partita (
    uuid_annuncio uuid NOT NULL,
    categorie_avversario text[],
    disponibilita_trasferta text,
    periodo_dal date,
    periodo_al date,
    orario_dalle time without time zone,
    orario_alle time without time zone,
    descrizione_aggiuntiva text,
    info_mostrate jsonb,
    gruppo_squadra text,
    CONSTRAINT annuncio_squadra_cerca_partita_gruppo_squadra_check CHECK ((char_length(gruppo_squadra) <= 160))
);


ALTER TABLE public.annuncio_squadra_cerca_partita OWNER TO postgres;

-- COMMENT: public.TABLE annuncio_squadra_cerca_partita
COMMENT ON TABLE public.annuncio_squadra_cerca_partita IS 'Annuncio specifico di una squadra, cercante una partita';

-- TABLE: public.annuncio_squadra_cerca_sponsor
CREATE TABLE public.annuncio_squadra_cerca_sponsor (
    uuid_annuncio uuid NOT NULL,
    categoria_settore text,
    supporto_cercato text,
    offerta_fornita text,
    descrizione_aggiuntiva text,
    info_mostrate jsonb
);


ALTER TABLE public.annuncio_squadra_cerca_sponsor OWNER TO postgres;

-- COMMENT: public.TABLE annuncio_squadra_cerca_sponsor
COMMENT ON TABLE public.annuncio_squadra_cerca_sponsor IS 'Annuncio specifico di una squadra, cercante uno sponsor';

-- TABLE: public.annuncio_squadra_cerca_staff
CREATE TABLE public.annuncio_squadra_cerca_staff (
    uuid_annuncio uuid NOT NULL,
    figura_ricercata text,
    settore text,
    compenso_mensile bigint,
    requisiti text,
    periodo_dal date,
    periodo_al date,
    descrizione_aggiuntiva text,
    info_mostrate jsonb,
    figure_ricercate text[],
    stagione text,
    CONSTRAINT annuncio_squadra_cerca_staff_stagione_length_check CHECK (((stagione IS NULL) OR (char_length(stagione) <= 80)))
);


ALTER TABLE public.annuncio_squadra_cerca_staff OWNER TO postgres;

-- COMMENT: public.TABLE annuncio_squadra_cerca_staff
COMMENT ON TABLE public.annuncio_squadra_cerca_staff IS 'Annuncio specifico di una squadra, cercante uno staff sportivo';

-- TABLE: public.annuncio_staff_sportivo
CREATE TABLE public.annuncio_staff_sportivo (
    uuid_annuncio uuid NOT NULL,
    figure_professionali text[],
    tipologie_sport text[],
    categorie_ricercate text[],
    disponibilita_occupazione text,
    disponibilita_spostamento text,
    lista_esperienze jsonb,
    descrizione_aggiuntiva text,
    info_mostrate jsonb,
    disponibile_remoto boolean DEFAULT false NOT NULL,
    qualifiche_licenze jsonb DEFAULT '[]'::jsonb NOT NULL
);


ALTER TABLE public.annuncio_staff_sportivo OWNER TO postgres;

-- COMMENT: public.TABLE annuncio_staff_sportivo
COMMENT ON TABLE public.annuncio_staff_sportivo IS 'Annuncio specifico di uno staff sportivo';

-- TABLE: public.annuncio_torneo_evento
CREATE TABLE public.annuncio_torneo_evento (
    uuid_annuncio uuid NOT NULL,
    nome_evento text,
    modalita_iscrizione text,
    annate_ammesse_da text,
    annate_ammesse_a text,
    numero_squadre integer,
    costo_partecipazione integer,
    tipo_partecipazione text,
    lista_premi_trofei jsonb,
    descrizione_aggiuntiva text,
    info_mostrate jsonb,
    tipologie_sport text[]
);


ALTER TABLE public.annuncio_torneo_evento OWNER TO postgres;

-- COMMENT: public.TABLE annuncio_torneo_evento
COMMENT ON TABLE public.annuncio_torneo_evento IS 'Annuncio specifico di un torneo o evento sportivo';

-- TABLE: public.contatto_annuncio
CREATE TABLE public.contatto_annuncio (
    id bigint NOT NULL,
    uuid_annuncio uuid NOT NULL,
    tipo text NOT NULL,
    valore text NOT NULL,
    referente text,
    CONSTRAINT contatto_annuncio_tipo_check CHECK ((tipo = ANY (ARRAY['email'::text, 'telefono'::text]))),
    CONSTRAINT contatto_annuncio_valore_check CHECK (((char_length(btrim(valore)) >= 1) AND (char_length(btrim(valore)) <= 254)))
);

ALTER TABLE ONLY public.contatto_annuncio FORCE ROW LEVEL SECURITY;


ALTER TABLE public.contatto_annuncio OWNER TO postgres;

-- SEQUENCE: public.contatto_annuncio_id_seq
ALTER TABLE public.contatto_annuncio ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.contatto_annuncio_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- TABLE: public.invito
CREATE TABLE public.invito (
    invito_uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    uuid_invitante uuid NOT NULL,
    uuid_invitato uuid NOT NULL,
    codice_invito text NOT NULL,
    registrato_il timestamp with time zone NOT NULL,
    confermato_il timestamp with time zone,
    considerato boolean DEFAULT false NOT NULL,
    CONSTRAINT invito_codice_formato_check CHECK ((codice_invito ~ '^[0-9A-F]{16}$'::text)),
    CONSTRAINT invito_considerato_confermato_check CHECK (((NOT considerato) OR (confermato_il IS NOT NULL))),
    CONSTRAINT invito_utenti_distinti_check CHECK ((uuid_invitante <> uuid_invitato))
);


ALTER TABLE public.invito OWNER TO postgres;

-- TABLE: public.link_social_annuncio
CREATE TABLE public.link_social_annuncio (
    id bigint NOT NULL,
    uuid_annuncio uuid NOT NULL,
    piattaforma text,
    sublink text NOT NULL
);


ALTER TABLE public.link_social_annuncio OWNER TO postgres;

-- COMMENT: public.TABLE link_social_annuncio
COMMENT ON TABLE public.link_social_annuncio IS 'Tabella relazione per collegare link social a annunci/sottoannunci della piattaforma';

-- SEQUENCE: public.link_social_annuncio_id_seq
ALTER TABLE public.link_social_annuncio ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.link_social_annuncio_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- TABLE: public.link_social_profilo
CREATE TABLE public.link_social_profilo (
    id bigint NOT NULL,
    uuid_profilo uuid NOT NULL,
    sottoprofilo text,
    id_sottoprofilo bigint,
    piattaforma text,
    sublink text NOT NULL
);


ALTER TABLE public.link_social_profilo OWNER TO postgres;

-- COMMENT: public.TABLE link_social_profilo
COMMENT ON TABLE public.link_social_profilo IS 'Tabella relazione per collegare link social a profili/sottoprofili della piattaforma';

-- SEQUENCE: public.link_social_id_seq
ALTER TABLE public.link_social_profilo ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.link_social_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- TABLE: public.localita_annuncio
CREATE TABLE public.localita_annuncio (
    id bigint NOT NULL,
    uuid_annuncio uuid NOT NULL,
    regione text NOT NULL,
    citta text
);


ALTER TABLE public.localita_annuncio OWNER TO postgres;

-- COMMENT: public.TABLE localita_annuncio
COMMENT ON TABLE public.localita_annuncio IS 'Tabella relazione per collegare localita a annunci/sottoannunci della piattaforma';

-- SEQUENCE: public.localita_annuncio_id_seq
ALTER TABLE public.localita_annuncio ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.localita_annuncio_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- TABLE: public.localita_profilo
CREATE TABLE public.localita_profilo (
    id bigint NOT NULL,
    uuid_profilo uuid NOT NULL,
    sottoprofilo text,
    id_sottoprofilo bigint,
    regione text NOT NULL,
    citta text,
    CONSTRAINT localita_profilo_sottoprofilo_check CHECK ((((sottoprofilo IS NULL) AND (id_sottoprofilo IS NULL)) OR ((sottoprofilo = ANY (ARRAY['giocatore'::text, 'squadra'::text, 'staff-sportivo'::text, 'servizi-consulenze'::text, 'arbitro'::text, 'creators'::text, 'torneo-evento'::text, 'campi-impianti-sportivi'::text])) AND (id_sottoprofilo IS NOT NULL))))
);


ALTER TABLE public.localita_profilo OWNER TO postgres;

-- COMMENT: public.TABLE localita_profilo
COMMENT ON TABLE public.localita_profilo IS 'Tabella relazione per collegare localita a profili/sottoprofili della piattaforma';

-- SEQUENCE: public.localita_profilo_id_seq
ALTER TABLE public.localita_profilo ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.localita_profilo_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- TABLE: public.media_annuncio
CREATE TABLE public.media_annuncio (
    id bigint NOT NULL,
    uuid_annuncio uuid NOT NULL,
    formato_media text,
    link_media text NOT NULL
);


ALTER TABLE public.media_annuncio OWNER TO postgres;

-- COMMENT: public.TABLE media_annuncio
COMMENT ON TABLE public.media_annuncio IS 'Tabella relazione per collegare file e link multimediali a un annuncio';

-- SEQUENCE: public.media_annuncio_id_seq
ALTER TABLE public.media_annuncio ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.media_annuncio_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- TABLE: public.media_profilo
CREATE TABLE public.media_profilo (
    id bigint NOT NULL,
    uuid_profilo uuid NOT NULL,
    formato_media text,
    link_media text NOT NULL,
    sottoprofilo text,
    storage_path text,
    CONSTRAINT media_profilo_sottoprofilo_check CHECK (((sottoprofilo IS NULL) OR (sottoprofilo = ANY (ARRAY['giocatore'::text, 'squadra'::text, 'staff-sportivo'::text, 'servizi-consulenze'::text, 'arbitro'::text, 'creators'::text, 'torneo-evento'::text, 'campi-impianti-sportivi'::text]))))
);


ALTER TABLE public.media_profilo OWNER TO postgres;

-- COMMENT: public.TABLE media_profilo
COMMENT ON TABLE public.media_profilo IS 'Tabella relazione per collegare file e link multimediali a un profilo';

-- COMMENT: public.COLUMN media_profilo.sottoprofilo
COMMENT ON COLUMN public.media_profilo.sottoprofilo IS 'Tipologia del sottoprofilo; NULL identifica la foto principale dell account';

-- COMMENT: public.COLUMN media_profilo.storage_path
COMMENT ON COLUMN public.media_profilo.storage_path IS 'Percorso dell oggetto gestito in Supabase Storage, quando applicabile';

-- SEQUENCE: public.media_profilo_id_seq
ALTER TABLE public.media_profilo ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.media_profilo_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- TABLE: public.profile_type_state
CREATE TABLE public.profile_type_state (
    profile_id uuid NOT NULL,
    profile_type text NOT NULL,
    verified_at timestamp with time zone,
    verification_revoked boolean DEFAULT false NOT NULL,
    admin_hidden boolean DEFAULT false NOT NULL,
    version integer DEFAULT 0 NOT NULL,
    updated_at timestamp with time zone DEFAULT statement_timestamp() NOT NULL,
    CONSTRAINT profile_type_state_profile_type_check CHECK ((profile_type = ANY (ARRAY['giocatore'::text, 'squadra'::text, 'staff-sportivo'::text, 'arbitro'::text, 'torneo-evento'::text, 'campi-impianti-sportivi'::text, 'servizi-consulenze'::text, 'creators'::text]))),
    CONSTRAINT profile_type_state_verified_at_check CHECK (((verified_at IS NULL) OR isfinite(verified_at))),
    CONSTRAINT profile_type_state_version_check CHECK ((version >= 0))
);


ALTER TABLE public.profile_type_state OWNER TO postgres;

-- TABLE: public.profilo
CREATE TABLE public.profilo (
    uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    uuid_utente uuid,
    confermato_il timestamp with time zone,
    link_foto_profilo text,
    note_aggiuntive text,
    creato_il timestamp with time zone DEFAULT now() NOT NULL,
    creato_da uuid,
    ultima_modifica_il timestamp with time zone DEFAULT now() NOT NULL,
    ultima_modifica_da uuid,
    nascosto boolean DEFAULT false NOT NULL,
    tipologia_principale text,
    verificato_il timestamp with time zone,
    CONSTRAINT profile_legacy_verification_unused CHECK ((verificato_il IS NULL)),
    CONSTRAINT profilo_tipologia_principale_check CHECK (((tipologia_principale IS NULL) OR (tipologia_principale = ANY (ARRAY['giocatore'::text, 'squadra'::text, 'staff-sportivo'::text, 'servizi-consulenze'::text, 'arbitro'::text, 'creators'::text, 'torneo-evento'::text, 'campi-impianti-sportivi'::text]))))
);


ALTER TABLE public.profilo OWNER TO postgres;

-- COMMENT: public.TABLE profilo
COMMENT ON TABLE public.profilo IS 'Dati generici di un profilo di un utente';

-- COMMENT: public.COLUMN profilo.uuid
COMMENT ON COLUMN public.profilo.uuid IS 'UUID univoco per ciascuna entry';

-- COMMENT: public.COLUMN profilo.uuid_utente
COMMENT ON COLUMN public.profilo.uuid_utente IS 'UUID della chiave primaria associata nella tabella ''utente''';

-- COMMENT: public.COLUMN profilo.confermato_il
COMMENT ON COLUMN public.profilo.confermato_il IS 'Data in cui il profilo è stato confermato via email, di default NULL';

-- COMMENT: public.COLUMN profilo.tipologia_principale
COMMENT ON COLUMN public.profilo.tipologia_principale IS 'Definisce quale sottotipologia di profilo è la principale dell''utente';

-- COMMENT: public.COLUMN profilo.verificato_il
COMMENT ON COLUMN public.profilo.verificato_il IS 'Deprecated; official verification belongs to profile_type_state.verified_at. Never use for badges.';

-- TABLE: public.profilo_arbitro
CREATE TABLE public.profilo_arbitro (
    id bigint NOT NULL,
    uuid_profilo uuid NOT NULL,
    sport_principale text,
    nome text,
    cognome text,
    anno_nascita text,
    mese_nascita text,
    giorno_nascita text,
    disponibilita text,
    presentazione text,
    storico_esperienze jsonb,
    nascosto boolean DEFAULT false NOT NULL,
    lista_esperienze jsonb DEFAULT '[]'::jsonb NOT NULL,
    qualifiche_licenze jsonb DEFAULT '[]'::jsonb NOT NULL,
    tipologie_sport text[] DEFAULT '{}'::text[] NOT NULL,
    nominativo_anonimo boolean DEFAULT false NOT NULL
);


ALTER TABLE public.profilo_arbitro OWNER TO postgres;

-- COMMENT: public.TABLE profilo_arbitro
COMMENT ON TABLE public.profilo_arbitro IS 'Profilo di un arbitro in cerca di partite o eventi da dirigere o gestire';

-- SEQUENCE: public.profilo_arbitro_id_seq
ALTER TABLE public.profilo_arbitro ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.profilo_arbitro_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- TABLE: public.profilo_campi_impianti
CREATE TABLE public.profilo_campi_impianti (
    id bigint NOT NULL,
    uuid_profilo uuid NOT NULL,
    sport_principale text,
    nome_organizzazione text,
    tipologie_sport text[],
    sede_principale text,
    presentazione text,
    orari jsonb,
    costo_partenza numeric(10,2),
    servizi_inclusi text,
    info_aggiuntive text,
    nascosto boolean DEFAULT false NOT NULL,
    indirizzo text,
    CONSTRAINT profilo_campi_impianti_costo_partenza_check CHECK (((costo_partenza IS NULL) OR (costo_partenza >= (0)::numeric)))
);


ALTER TABLE public.profilo_campi_impianti OWNER TO postgres;

-- COMMENT: public.TABLE profilo_campi_impianti
COMMENT ON TABLE public.profilo_campi_impianti IS 'Profilo di una società o organizzazione possedente campi, impianti o strutture sportive';

-- COMMENT: public.COLUMN profilo_campi_impianti.indirizzo
COMMENT ON COLUMN public.profilo_campi_impianti.indirizzo IS 'Optional structured facility address. Legacy sede_principale remains historical free text.';

-- SEQUENCE: public.profilo_campi_impianti_id_seq
ALTER TABLE public.profilo_campi_impianti ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.profilo_campi_impianti_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- TABLE: public.profilo_creator
CREATE TABLE public.profilo_creator (
    id bigint NOT NULL,
    uuid_profilo uuid NOT NULL,
    sport_principale text,
    nome_creator text,
    tipologia_contenuti text,
    presentazione text,
    nascosto boolean DEFAULT false NOT NULL,
    contatto_email text
);


ALTER TABLE public.profilo_creator OWNER TO postgres;

-- COMMENT: public.TABLE profilo_creator
COMMENT ON TABLE public.profilo_creator IS 'Profilo di un creator o figura pubblica che pubblicizza contenuti in collaborazione';

-- SEQUENCE: public.profilo_creators_id_seq
ALTER TABLE public.profilo_creator ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.profilo_creators_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- TABLE: public.profilo_follow
CREATE TABLE public.profilo_follow (
    uuid_profilo_follower uuid NOT NULL,
    uuid_profilo_seguito uuid NOT NULL,
    creato_il timestamp with time zone DEFAULT now() NOT NULL,
    sottoprofilo_follower text NOT NULL,
    sottoprofilo_seguito text NOT NULL,
    CONSTRAINT follow_source_type CHECK ((sottoprofilo_follower = ANY (ARRAY['giocatore'::text, 'squadra'::text, 'staff-sportivo'::text, 'arbitro'::text, 'torneo-evento'::text, 'campi-impianti-sportivi'::text, 'servizi-consulenze'::text, 'creators'::text]))),
    CONSTRAINT follow_target_type CHECK ((sottoprofilo_seguito = ANY (ARRAY['giocatore'::text, 'squadra'::text, 'staff-sportivo'::text, 'arbitro'::text, 'torneo-evento'::text, 'campi-impianti-sportivi'::text, 'servizi-consulenze'::text, 'creators'::text]))),
    CONSTRAINT profilo_follow_no_self CHECK ((uuid_profilo_follower <> uuid_profilo_seguito))
);

ALTER TABLE ONLY public.profilo_follow FORCE ROW LEVEL SECURITY;


ALTER TABLE public.profilo_follow OWNER TO postgres;

-- COMMENT: public.TABLE profilo_follow
COMMENT ON TABLE public.profilo_follow IS 'Exact subprofile follows; one sender account per target subprofile. Server RPC authorizes writes.';

-- TABLE: public.profilo_giocatore
CREATE TABLE public.profilo_giocatore (
    id bigint NOT NULL,
    uuid_profilo uuid NOT NULL,
    sport_principale text,
    nome text,
    cognome text,
    anno_nascita text,
    mese_nascita text,
    giorno_nascita text,
    disponibilita text,
    presentazione text,
    tipologie_sport text[],
    ruoli_sport jsonb,
    piede_principale text,
    altezza text,
    peso text,
    storico_carriera jsonb,
    nascosto boolean DEFAULT false NOT NULL,
    categorie_ricercate text[],
    richiede_caricamento_highlights boolean DEFAULT false NOT NULL,
    categoria_attuale text,
    genere text,
    nazionalita text,
    nominativo_anonimo boolean DEFAULT false NOT NULL,
    highlights_privati boolean DEFAULT false NOT NULL,
    squadra_attuale_id bigint,
    squadra_attuale_profilo_id uuid,
    squadra_attuale_nome text,
    squadra_attuale_categoria text,
    squadra_attuale_torneo text,
    squadra_attuale_dal text,
    CONSTRAINT player_highlights_assistance_suspended CHECK ((NOT richiede_caricamento_highlights)),
    CONSTRAINT profilo_giocatore_highlights_options_exclusive CHECK ((NOT (highlights_privati AND richiede_caricamento_highlights))),
    CONSTRAINT profilo_giocatore_squadra_attuale_dal_check CHECK (((squadra_attuale_dal IS NULL) OR (squadra_attuale_dal ~ '^(19|20)[0-9]{2}$'::text)))
);


ALTER TABLE public.profilo_giocatore OWNER TO postgres;

-- COMMENT: public.TABLE profilo_giocatore
COMMENT ON TABLE public.profilo_giocatore IS 'Profilo di un giocatore o atleta sportivo';

-- COMMENT: public.COLUMN profilo_giocatore.richiede_caricamento_highlights
COMMENT ON COLUMN public.profilo_giocatore.richiede_caricamento_highlights IS 'Private support request: the player owns highlight videos but cannot publish them online.';

-- COMMENT: public.COLUMN profilo_giocatore.categoria_attuale
COMMENT ON COLUMN public.profilo_giocatore.categoria_attuale IS 'One current category, independent of historical categorie_ricercate.';

-- COMMENT: public.COLUMN profilo_giocatore.nazionalita
COMMENT ON COLUMN public.profilo_giocatore.nazionalita IS 'ISO 3166-1 alpha-2 country code.';

-- COMMENT: public.COLUMN profilo_giocatore.highlights_privati
COMMENT ON COLUMN public.profilo_giocatore.highlights_privati IS 'Il giocatore rende disponibili i video highlights solamente tramite contatto privato.';

-- SEQUENCE: public.profilo_giocatore_id_seq
ALTER TABLE public.profilo_giocatore ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.profilo_giocatore_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- TABLE: public.profilo_servizi_consulenze
CREATE TABLE public.profilo_servizi_consulenze (
    id bigint NOT NULL,
    uuid_profilo uuid NOT NULL,
    sport_principale text,
    nome text,
    cognome text,
    anno_nascita text,
    mese_nascita text,
    giorno_nascita text,
    disponibilita text,
    presentazione text,
    figure_professionali text[],
    specializzazioni text,
    presentazione_servizi text,
    storico_esperienze jsonb,
    tipologie_sport text[],
    automunito text,
    nascosto boolean DEFAULT false NOT NULL,
    lista_esperienze jsonb DEFAULT '[]'::jsonb NOT NULL,
    qualifiche_licenze jsonb DEFAULT '[]'::jsonb NOT NULL,
    sede_professionista text,
    contatto_email text,
    contatto_telefono text
);


ALTER TABLE public.profilo_servizi_consulenze OWNER TO postgres;

-- COMMENT: public.TABLE profilo_servizi_consulenze
COMMENT ON TABLE public.profilo_servizi_consulenze IS 'Profilo di un professionista o studente offerente un servizio occasionale';

-- SEQUENCE: public.profilo_servizi_consulenze_id_seq
ALTER TABLE public.profilo_servizi_consulenze ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.profilo_servizi_consulenze_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- TABLE: public.profilo_squadra
CREATE TABLE public.profilo_squadra (
    id bigint NOT NULL,
    uuid_profilo uuid NOT NULL,
    sport_principale text,
    nome_societa text,
    tipologie_sport text[],
    sede_principale text,
    presentazione text,
    nascosto boolean DEFAULT false NOT NULL,
    categoria_attuale text,
    nominativo_anonimo boolean DEFAULT false NOT NULL,
    torneo_attuale_id bigint,
    torneo_attuale_nome text
);


ALTER TABLE public.profilo_squadra OWNER TO postgres;

-- COMMENT: public.TABLE profilo_squadra
COMMENT ON TABLE public.profilo_squadra IS 'Profilo di una squadra o società sportiva';

-- COMMENT: public.COLUMN profilo_squadra.categoria_attuale
COMMENT ON COLUMN public.profilo_squadra.categoria_attuale IS 'One current category for the team; historical categories are not inferred.';

-- SEQUENCE: public.profilo_squadra_id_seq
ALTER TABLE public.profilo_squadra ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.profilo_squadra_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- TABLE: public.profilo_staff_sportivo
CREATE TABLE public.profilo_staff_sportivo (
    id bigint NOT NULL,
    uuid_profilo uuid NOT NULL,
    sport_principale text,
    nome text,
    cognome text,
    anno_nascita text,
    mese_nascita text,
    giorno_nascita text,
    disponibilita text,
    presentazione text,
    figure_professionali text[],
    storico_esperienze jsonb,
    nascosto boolean DEFAULT false NOT NULL,
    disponibile_remoto boolean DEFAULT false NOT NULL,
    lista_esperienze jsonb DEFAULT '[]'::jsonb NOT NULL,
    qualifiche_licenze jsonb DEFAULT '[]'::jsonb NOT NULL,
    tipologie_sport text[] DEFAULT '{}'::text[] NOT NULL,
    nominativo_anonimo boolean DEFAULT false NOT NULL
);


ALTER TABLE public.profilo_staff_sportivo OWNER TO postgres;

-- COMMENT: public.TABLE profilo_staff_sportivo
COMMENT ON TABLE public.profilo_staff_sportivo IS 'Profilo di un lavoratore in cerca di occupazione nel settore sportivo';

-- COMMENT: public.COLUMN profilo_staff_sportivo.storico_esperienze
COMMENT ON COLUMN public.profilo_staff_sportivo.storico_esperienze IS 'Voci storiche precedenti allo Step 10: restano leggibili tra le qualifiche senza attribuzione automatica di uno stato.';

-- SEQUENCE: public.profilo_staff_sportivo_id_seq
ALTER TABLE public.profilo_staff_sportivo ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.profilo_staff_sportivo_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- TABLE: public.profilo_torneo_evento
CREATE TABLE public.profilo_torneo_evento (
    id bigint NOT NULL,
    uuid_profilo uuid NOT NULL,
    sport_principale text,
    nome_organizzazione text,
    tipologie_sport text[],
    sede_principale text,
    presentazione text,
    nascosto boolean DEFAULT false NOT NULL
);


ALTER TABLE public.profilo_torneo_evento OWNER TO postgres;

-- COMMENT: public.TABLE profilo_torneo_evento
COMMENT ON TABLE public.profilo_torneo_evento IS 'Profilo di un''organizzazione di tornei o eventi sportivi';

-- SEQUENCE: public.profilo_torneo_evento_id_seq
ALTER TABLE public.profilo_torneo_evento ALTER COLUMN id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME public.profilo_torneo_evento_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);

-- TABLE: public.restricted_profile_access
CREATE TABLE public.restricted_profile_access (
    profile_id uuid NOT NULL,
    profile_type text NOT NULL,
    enabled_at timestamp with time zone DEFAULT now() NOT NULL,
    allowed_regions text[] DEFAULT '{}'::text[] NOT NULL,
    CONSTRAINT restricted_profile_access_profile_type_check CHECK ((profile_type = ANY (ARRAY['servizi-consulenze'::text, 'creators'::text]))),
    CONSTRAINT restricted_profile_allowed_regions_valid CHECK (private.professional_regions_are_valid_v1(allowed_regions)),
    CONSTRAINT restricted_profile_regions_scope CHECK (((profile_type = 'servizi-consulenze'::text) OR (cardinality(allowed_regions) = 0)))
);


ALTER TABLE public.restricted_profile_access OWNER TO postgres;

-- TABLE: public.sport
CREATE TABLE public.sport (
    nome text NOT NULL,
    descrizione text,
    creato_il timestamp with time zone DEFAULT (now() AT TIME ZONE 'utc'::text),
    creato_da uuid,
    ultima_modifica_il timestamp with time zone DEFAULT (now() AT TIME ZONE 'utc'::text),
    ultima_modifica_da uuid,
    nascosto boolean DEFAULT false
);


ALTER TABLE public.sport OWNER TO postgres;

-- COMMENT: public.TABLE sport
COMMENT ON TABLE public.sport IS 'Lista degli sport di principale interesse per gli utenti del sito web';

-- TABLE: public.utente
CREATE TABLE public.utente (
    auth_user_uuid uuid NOT NULL,
    indirizzo_email text,
    tipologia_utente text DEFAULT 'Utente'::text NOT NULL,
    creato_il timestamp with time zone DEFAULT now() NOT NULL,
    ultima_modifica_il timestamp with time zone DEFAULT now() NOT NULL,
    utente_uuid uuid DEFAULT gen_random_uuid() NOT NULL,
    num_telefono text,
    registrato_il timestamp with time zone,
    consenso_newsletter boolean DEFAULT false NOT NULL,
    consenso_newsletter_aggiornato_il timestamp with time zone,
    informative_accettate_il timestamp with time zone,
    versione_termini text,
    versione_privacy text,
    versione_cookie_policy text,
    codice_invito text,
    CONSTRAINT admin_account_not_registered_v1 CHECK ((((tipologia_utente COLLATE "C") IS DISTINCT FROM 'Admin'::text) OR (registrato_il IS NULL) OR ((NOT (auth_user_uuid IS DISTINCT FROM '00000000-0000-4000-8000-000000000001'::uuid)) AND (NOT (utente_uuid IS DISTINCT FROM '00000000-0000-4000-8000-000000000002'::uuid))))),
    CONSTRAINT utente_codice_invito_formato_check CHECK (((codice_invito IS NULL) OR (codice_invito ~ '^[0-9A-F]{16}$'::text))),
    CONSTRAINT utente_indirizzo_email_normalized_check CHECK (((indirizzo_email IS NULL) OR (indirizzo_email = lower(btrim(indirizzo_email))))),
    CONSTRAINT utente_informative_accettate_complete_check CHECK ((((informative_accettate_il IS NULL) AND (versione_termini IS NULL) AND (versione_privacy IS NULL) AND (versione_cookie_policy IS NULL)) OR ((informative_accettate_il IS NOT NULL) AND (versione_termini IS NOT NULL) AND (versione_privacy IS NOT NULL) AND (versione_cookie_policy IS NOT NULL) AND ((char_length(btrim(versione_termini)) >= 1) AND (char_length(btrim(versione_termini)) <= 100)) AND ((char_length(btrim(versione_privacy)) >= 1) AND (char_length(btrim(versione_privacy)) <= 100)) AND ((char_length(btrim(versione_cookie_policy)) >= 1) AND (char_length(btrim(versione_cookie_policy)) <= 100)))))
);


ALTER TABLE public.utente OWNER TO postgres;

-- COMMENT: public.TABLE utente
COMMENT ON TABLE public.utente IS 'Dati aggiuntivi per funzioni varie, collegate a un singolo utente Supabase specifico tramite uuid';

-- COMMENT: public.COLUMN utente.auth_user_uuid
COMMENT ON COLUMN public.utente.auth_user_uuid IS 'Required link to auth.users.id. Application foreign keys and audit columns use utente_uuid instead.';

-- COMMENT: public.COLUMN utente.indirizzo_email
COMMENT ON COLUMN public.utente.indirizzo_email IS 'Indirizzo email dell''utente, obbligatorio se num_telefono è NULL';

-- COMMENT: public.COLUMN utente.tipologia_utente
COMMENT ON COLUMN public.utente.tipologia_utente IS 'Definisce il tipo di utente, al momento "Utente" di default oppure "Admin" per utenti con privilegi elevati';

-- COMMENT: public.COLUMN utente.utente_uuid
COMMENT ON COLUMN public.utente.utente_uuid IS 'UUID univoco per ciascuna entry';

-- COMMENT: public.COLUMN utente.num_telefono
COMMENT ON COLUMN public.utente.num_telefono IS 'Numero di telefono dell''utente, obbligatorio se indirizzo_email è NULL';

-- COMMENT: public.COLUMN utente.registrato_il
COMMENT ON COLUMN public.utente.registrato_il IS 'Official registration completion time; NULL identifies an email-verified publishing-only account without an official profile.';

-- COMMENT: public.COLUMN utente.consenso_newsletter
COMMENT ON COLUMN public.utente.consenso_newsletter IS 'Optional consent to receive platform news and newsletters.';

-- COMMENT: public.COLUMN utente.consenso_newsletter_aggiornato_il
COMMENT ON COLUMN public.utente.consenso_newsletter_aggiornato_il IS 'Time of the latest newsletter consent choice.';

-- COMMENT: public.COLUMN utente.informative_accettate_il
COMMENT ON COLUMN public.utente.informative_accettate_il IS 'Time when the mandatory legal documents were accepted during registration.';

-- COMMENT: public.COLUMN utente.versione_termini
COMMENT ON COLUMN public.utente.versione_termini IS 'Accepted Terms of Service version.';

-- COMMENT: public.COLUMN utente.versione_privacy
COMMENT ON COLUMN public.utente.versione_privacy IS 'Accepted Privacy Policy version.';

-- COMMENT: public.COLUMN utente.versione_cookie_policy
COMMENT ON COLUMN public.utente.versione_cookie_policy IS 'Accepted Cookie Policy version.';

-- COMMENT: public.CONSTRAINT admin_account_not_registered_v1 ON utente
COMMENT ON CONSTRAINT admin_account_not_registered_v1 ON public.utente IS 'Dedicated Admin by default. One operator-authorized existing identity pair grandfathered on 2026-10-27; original ownership/role triggers remain enforced.';

-- CONSTRAINT: private.admin_audit_event_v1 admin_audit_event_v1_pkey
ALTER TABLE ONLY private.admin_audit_event_v1
    ADD CONSTRAINT admin_audit_event_v1_pkey PRIMARY KEY (event_uuid);

-- CONSTRAINT: private.admin_creation_submission_v1 admin_creation_submission_v1_pkey
ALTER TABLE ONLY private.admin_creation_submission_v1
    ADD CONSTRAINT admin_creation_submission_v1_pkey PRIMARY KEY (actor_auth_uuid, submission_uuid);

-- CONSTRAINT: private.admin_creation_submission_v1 admin_creation_submission_v1_publication_uuid_key
ALTER TABLE ONLY private.admin_creation_submission_v1
    ADD CONSTRAINT admin_creation_submission_v1_publication_uuid_key UNIQUE (publication_uuid);

-- CONSTRAINT: private.admin_session_policy_v1 admin_session_policy_v1_pkey
ALTER TABLE ONLY private.admin_session_policy_v1
    ADD CONSTRAINT admin_session_policy_v1_pkey PRIMARY KEY (singleton);

-- CONSTRAINT: private.admin_trash_release_v1 admin_trash_release_v1_pkey
ALTER TABLE ONLY private.admin_trash_release_v1
    ADD CONSTRAINT admin_trash_release_v1_pkey PRIMARY KEY (singleton);

-- CONSTRAINT: private.announcement_activity announcement_activity_pkey
ALTER TABLE ONLY private.announcement_activity
    ADD CONSTRAINT announcement_activity_pkey PRIMARY KEY (announcement_id);

-- CONSTRAINT: private.announcement_submission announcement_submission_announcement_id_key
ALTER TABLE ONLY private.announcement_submission
    ADD CONSTRAINT announcement_submission_announcement_id_key UNIQUE (announcement_id);

-- CONSTRAINT: private.announcement_submission announcement_submission_pkey
ALTER TABLE ONLY private.announcement_submission
    ADD CONSTRAINT announcement_submission_pkey PRIMARY KEY (submission_id);

-- CONSTRAINT: private.announcement_whatsapp_v1 announcement_whatsapp_v1_pkey
ALTER TABLE ONLY private.announcement_whatsapp_v1
    ADD CONSTRAINT announcement_whatsapp_v1_pkey PRIMARY KEY (announcement_id);

-- CONSTRAINT: private.annunci_notificati annunci_notificati_pkey
ALTER TABLE ONLY private.annunci_notificati
    ADD CONSTRAINT annunci_notificati_pkey PRIMARY KEY (annuncio);

-- CONSTRAINT: private.distribution_channel_v1 distribution_channel_v1_channel_key_key
ALTER TABLE ONLY private.distribution_channel_v1
    ADD CONSTRAINT distribution_channel_v1_channel_key_key UNIQUE (channel_key);

-- CONSTRAINT: private.distribution_channel_v1 distribution_channel_v1_pkey
ALTER TABLE ONLY private.distribution_channel_v1
    ADD CONSTRAINT distribution_channel_v1_pkey PRIMARY KEY (id);

-- CONSTRAINT: private.distribution_receipt_v1 distribution_receipt_v1_pkey
ALTER TABLE ONLY private.distribution_receipt_v1
    ADD CONSTRAINT distribution_receipt_v1_pkey PRIMARY KEY (request_id);

-- CONSTRAINT: private.distribution_record_v1 distribution_record_v1_legacy_id_key
ALTER TABLE ONLY private.distribution_record_v1
    ADD CONSTRAINT distribution_record_v1_legacy_id_key UNIQUE (legacy_id);

-- CONSTRAINT: private.distribution_record_v1 distribution_record_v1_pkey
ALTER TABLE ONLY private.distribution_record_v1
    ADD CONSTRAINT distribution_record_v1_pkey PRIMARY KEY (id);

-- CONSTRAINT: private.distribution_revision_v1 distribution_revision_v1_pkey
ALTER TABLE ONLY private.distribution_revision_v1
    ADD CONSTRAINT distribution_revision_v1_pkey PRIMARY KEY (record_id, version);

-- CONSTRAINT: private.follow_daily_usage follow_daily_usage_pkey
ALTER TABLE ONLY private.follow_daily_usage
    ADD CONSTRAINT follow_daily_usage_pkey PRIMARY KEY (sender, day);

-- CONSTRAINT: private.follow_legacy_archive follow_legacy_archive_pkey
ALTER TABLE ONLY private.follow_legacy_archive
    ADD CONSTRAINT follow_legacy_archive_pkey PRIMARY KEY (uuid_profilo_follower, uuid_profilo_seguito);

-- CONSTRAINT: private.manifestazioni_interesse manifestazioni_interesse_pkey
ALTER TABLE ONLY private.manifestazioni_interesse
    ADD CONSTRAINT manifestazioni_interesse_pkey PRIMARY KEY (id);

-- CONSTRAINT: private.notifiche notifiche_destinatario_evento_key
ALTER TABLE ONLY private.notifiche
    ADD CONSTRAINT notifiche_destinatario_evento_key UNIQUE (destinatario, evento);

-- CONSTRAINT: private.notifiche notifiche_pkey
ALTER TABLE ONLY private.notifiche
    ADD CONSTRAINT notifiche_pkey PRIMARY KEY (id);

-- CONSTRAINT: private.profile_activity profile_activity_pkey
ALTER TABLE ONLY private.profile_activity
    ADD CONSTRAINT profile_activity_pkey PRIMARY KEY (profile_id, profile_type);

-- CONSTRAINT: private.publish_email_otp_request publish_email_otp_request_pkey
ALTER TABLE ONLY private.publish_email_otp_request
    ADD CONSTRAINT publish_email_otp_request_pkey PRIMARY KEY (email_hash, requested_at);

-- CONSTRAINT: private.regional_publication_backup regional_publication_backup_pkey
ALTER TABLE ONLY private.regional_publication_backup
    ADD CONSTRAINT regional_publication_backup_pkey PRIMARY KEY (announcement_id);

-- CONSTRAINT: private.regional_publication_context regional_publication_context_pkey
ALTER TABLE ONLY private.regional_publication_context
    ADD CONSTRAINT regional_publication_context_pkey PRIMARY KEY (transaction_id);

-- CONSTRAINT: private.regional_publication_item regional_publication_item_announcement_id_key
ALTER TABLE ONLY private.regional_publication_item
    ADD CONSTRAINT regional_publication_item_announcement_id_key UNIQUE (announcement_id);

-- CONSTRAINT: private.regional_publication_item regional_publication_item_pkey
ALTER TABLE ONLY private.regional_publication_item
    ADD CONSTRAINT regional_publication_item_pkey PRIMARY KEY (publication_id, announcement_id);

-- CONSTRAINT: private.regional_publication_item regional_publication_item_publication_id_region_key
ALTER TABLE ONLY private.regional_publication_item
    ADD CONSTRAINT regional_publication_item_publication_id_region_key UNIQUE NULLS NOT DISTINCT (publication_id, region);

-- CONSTRAINT: private.regional_publication regional_publication_pkey
ALTER TABLE ONLY private.regional_publication
    ADD CONSTRAINT regional_publication_pkey PRIMARY KEY (id);

-- CONSTRAINT: private.regional_publication_release regional_publication_release_pkey
ALTER TABLE ONLY private.regional_publication_release
    ADD CONSTRAINT regional_publication_release_pkey PRIMARY KEY (singleton);

-- CONSTRAINT: private.regional_publication regional_publication_submission_id_key
ALTER TABLE ONLY private.regional_publication
    ADD CONSTRAINT regional_publication_submission_id_key UNIQUE (submission_id);

-- CONSTRAINT: private.registration_intent registration_intent_pkey
ALTER TABLE ONLY private.registration_intent
    ADD CONSTRAINT registration_intent_pkey PRIMARY KEY (token);

-- CONSTRAINT: private.segnalazioni segnalazioni_admin_uuid_key
ALTER TABLE ONLY private.segnalazioni
    ADD CONSTRAINT segnalazioni_admin_uuid_key UNIQUE (admin_uuid);

-- CONSTRAINT: private.segnalazioni segnalazioni_pkey
ALTER TABLE ONLY private.segnalazioni
    ADD CONSTRAINT segnalazioni_pkey PRIMARY KEY (id);

-- CONSTRAINT: public.sport Sport_pkey
ALTER TABLE ONLY public.sport
    ADD CONSTRAINT "Sport_pkey" PRIMARY KEY (nome);

-- CONSTRAINT: public.annuncio_arbitro annuncio_arbitro_pkey
ALTER TABLE ONLY public.annuncio_arbitro
    ADD CONSTRAINT annuncio_arbitro_pkey PRIMARY KEY (uuid_annuncio);

-- CONSTRAINT: public.annuncio_campo_impianto annuncio_campo_impianto_pkey
ALTER TABLE ONLY public.annuncio_campo_impianto
    ADD CONSTRAINT annuncio_campo_impianto_pkey PRIMARY KEY (uuid_annuncio);

-- CONSTRAINT: public.annuncio_creator annuncio_creator_pkey
ALTER TABLE ONLY public.annuncio_creator
    ADD CONSTRAINT annuncio_creator_pkey PRIMARY KEY (uuid_annuncio);

-- CONSTRAINT: public.annuncio_generico annuncio_generico_pkey
ALTER TABLE ONLY public.annuncio_generico
    ADD CONSTRAINT annuncio_generico_pkey PRIMARY KEY (uuid_annuncio);

-- CONSTRAINT: public.annuncio_giocatore annuncio_giocatore_pkey
ALTER TABLE ONLY public.annuncio_giocatore
    ADD CONSTRAINT annuncio_giocatore_pkey PRIMARY KEY (uuid_annuncio);

-- CONSTRAINT: public.annuncio annuncio_pkey
ALTER TABLE ONLY public.annuncio
    ADD CONSTRAINT annuncio_pkey PRIMARY KEY (uuid);

-- CONSTRAINT: public.annuncio_salvato annuncio_salvato_pkey
ALTER TABLE ONLY public.annuncio_salvato
    ADD CONSTRAINT annuncio_salvato_pkey PRIMARY KEY (uuid_utente, uuid_annuncio);

-- CONSTRAINT: public.annuncio_servizi_consulenze annuncio_servizi_consulenze_pkey
ALTER TABLE ONLY public.annuncio_servizi_consulenze
    ADD CONSTRAINT annuncio_servizi_consulenze_pkey PRIMARY KEY (uuid_annuncio);

-- CONSTRAINT: public.annuncio_squadra_cerca_giocatore annuncio_squadra_cerca_giocatore_pkey
ALTER TABLE ONLY public.annuncio_squadra_cerca_giocatore
    ADD CONSTRAINT annuncio_squadra_cerca_giocatore_pkey PRIMARY KEY (uuid_annuncio);

-- CONSTRAINT: public.annuncio_squadra_cerca_partita annuncio_squadra_cerca_partita_pkey
ALTER TABLE ONLY public.annuncio_squadra_cerca_partita
    ADD CONSTRAINT annuncio_squadra_cerca_partita_pkey PRIMARY KEY (uuid_annuncio);

-- CONSTRAINT: public.annuncio_squadra_cerca_sponsor annuncio_squadra_cerca_sponsor_pkey
ALTER TABLE ONLY public.annuncio_squadra_cerca_sponsor
    ADD CONSTRAINT annuncio_squadra_cerca_sponsor_pkey PRIMARY KEY (uuid_annuncio);

-- CONSTRAINT: public.annuncio_squadra_cerca_staff annuncio_squadra_cerca_staff_pkey
ALTER TABLE ONLY public.annuncio_squadra_cerca_staff
    ADD CONSTRAINT annuncio_squadra_cerca_staff_pkey PRIMARY KEY (uuid_annuncio);

-- CONSTRAINT: public.annuncio_staff_sportivo annuncio_staff_sportivo_pkey
ALTER TABLE ONLY public.annuncio_staff_sportivo
    ADD CONSTRAINT annuncio_staff_sportivo_pkey PRIMARY KEY (uuid_annuncio);

-- CONSTRAINT: public.annuncio_torneo_evento annuncio_torneo_evento_pkey
ALTER TABLE ONLY public.annuncio_torneo_evento
    ADD CONSTRAINT annuncio_torneo_evento_pkey PRIMARY KEY (uuid_annuncio);

-- CONSTRAINT: public.contatto_annuncio contatto_annuncio_annuncio_tipo_key
ALTER TABLE ONLY public.contatto_annuncio
    ADD CONSTRAINT contatto_annuncio_annuncio_tipo_key UNIQUE (uuid_annuncio, tipo);

-- CONSTRAINT: public.contatto_annuncio contatto_annuncio_pkey
ALTER TABLE ONLY public.contatto_annuncio
    ADD CONSTRAINT contatto_annuncio_pkey PRIMARY KEY (id);

-- CONSTRAINT: public.invito invito_pkey
ALTER TABLE ONLY public.invito
    ADD CONSTRAINT invito_pkey PRIMARY KEY (invito_uuid);

-- CONSTRAINT: public.invito invito_uuid_invitato_key
ALTER TABLE ONLY public.invito
    ADD CONSTRAINT invito_uuid_invitato_key UNIQUE (uuid_invitato);

-- CONSTRAINT: public.link_social_annuncio link_social_annuncio_pkey
ALTER TABLE ONLY public.link_social_annuncio
    ADD CONSTRAINT link_social_annuncio_pkey PRIMARY KEY (id);

-- CONSTRAINT: public.link_social_profilo link_social_pkey
ALTER TABLE ONLY public.link_social_profilo
    ADD CONSTRAINT link_social_pkey PRIMARY KEY (id);

-- CONSTRAINT: public.localita_annuncio localita_annuncio_pkey
ALTER TABLE ONLY public.localita_annuncio
    ADD CONSTRAINT localita_annuncio_pkey PRIMARY KEY (id);

-- CONSTRAINT: public.localita_profilo localita_profilo_pkey
ALTER TABLE ONLY public.localita_profilo
    ADD CONSTRAINT localita_profilo_pkey PRIMARY KEY (id);

-- CONSTRAINT: public.media_annuncio media_annuncio_pkey
ALTER TABLE ONLY public.media_annuncio
    ADD CONSTRAINT media_annuncio_pkey PRIMARY KEY (id);

-- CONSTRAINT: public.media_profilo media_profilo_pkey
ALTER TABLE ONLY public.media_profilo
    ADD CONSTRAINT media_profilo_pkey PRIMARY KEY (id);

-- CONSTRAINT: public.profile_type_state profile_type_state_pkey
ALTER TABLE ONLY public.profile_type_state
    ADD CONSTRAINT profile_type_state_pkey PRIMARY KEY (profile_id, profile_type);

-- CONSTRAINT: public.profilo_arbitro profilo_arbitro_pkey
ALTER TABLE ONLY public.profilo_arbitro
    ADD CONSTRAINT profilo_arbitro_pkey PRIMARY KEY (id);

-- CONSTRAINT: public.profilo_campi_impianti profilo_campi_impianti_pkey
ALTER TABLE ONLY public.profilo_campi_impianti
    ADD CONSTRAINT profilo_campi_impianti_pkey PRIMARY KEY (id);

-- CONSTRAINT: public.profilo_creator profilo_creators_pkey
ALTER TABLE ONLY public.profilo_creator
    ADD CONSTRAINT profilo_creators_pkey PRIMARY KEY (id);

-- CONSTRAINT: public.profilo_follow profilo_follow_pkey
ALTER TABLE ONLY public.profilo_follow
    ADD CONSTRAINT profilo_follow_pkey PRIMARY KEY (uuid_profilo_follower, uuid_profilo_seguito, sottoprofilo_seguito);

-- CONSTRAINT: public.profilo_giocatore profilo_giocatore_pkey
ALTER TABLE ONLY public.profilo_giocatore
    ADD CONSTRAINT profilo_giocatore_pkey PRIMARY KEY (id);

-- CONSTRAINT: public.profilo profilo_pkey
ALTER TABLE ONLY public.profilo
    ADD CONSTRAINT profilo_pkey PRIMARY KEY (uuid);

-- CONSTRAINT: public.profilo_servizi_consulenze profilo_servizi_consulenze_pkey
ALTER TABLE ONLY public.profilo_servizi_consulenze
    ADD CONSTRAINT profilo_servizi_consulenze_pkey PRIMARY KEY (id);

-- CONSTRAINT: public.profilo_squadra profilo_squadra_pkey
ALTER TABLE ONLY public.profilo_squadra
    ADD CONSTRAINT profilo_squadra_pkey PRIMARY KEY (id);

-- CONSTRAINT: public.profilo_staff_sportivo profilo_staff_sportivo_pkey
ALTER TABLE ONLY public.profilo_staff_sportivo
    ADD CONSTRAINT profilo_staff_sportivo_pkey PRIMARY KEY (id);

-- CONSTRAINT: public.profilo_torneo_evento profilo_torneo_evento_pkey
ALTER TABLE ONLY public.profilo_torneo_evento
    ADD CONSTRAINT profilo_torneo_evento_pkey PRIMARY KEY (id);

-- CONSTRAINT: public.restricted_profile_access restricted_profile_access_pkey
ALTER TABLE ONLY public.restricted_profile_access
    ADD CONSTRAINT restricted_profile_access_pkey PRIMARY KEY (profile_id, profile_type);

-- CONSTRAINT: public.utente utente_auth_user_uuid_key
ALTER TABLE ONLY public.utente
    ADD CONSTRAINT utente_auth_user_uuid_key UNIQUE (auth_user_uuid);

-- CONSTRAINT: public.utente utente_pkey
ALTER TABLE ONLY public.utente
    ADD CONSTRAINT utente_pkey PRIMARY KEY (utente_uuid);

-- INDEX: private.admin_audit_event_actor_time_v1
CREATE INDEX admin_audit_event_actor_time_v1 ON private.admin_audit_event_v1 USING btree (actor_utente_uuid, occurred_at DESC, event_uuid DESC) WHERE (actor_utente_uuid IS NOT NULL);

-- INDEX: private.admin_audit_event_auth_time_v1
CREATE INDEX admin_audit_event_auth_time_v1 ON private.admin_audit_event_v1 USING btree (actor_auth_user_uuid, occurred_at DESC, event_uuid DESC) WHERE (actor_auth_user_uuid IS NOT NULL);

-- INDEX: private.admin_audit_event_correlation_v1
CREATE INDEX admin_audit_event_correlation_v1 ON private.admin_audit_event_v1 USING btree (correlation_uuid);

-- INDEX: private.admin_audit_event_time_v1
CREATE INDEX admin_audit_event_time_v1 ON private.admin_audit_event_v1 USING btree (occurred_at DESC, event_uuid DESC);

-- INDEX: private.announcement_submission_anonymous_email_created_idx
CREATE INDEX announcement_submission_anonymous_email_created_idx ON private.announcement_submission USING btree (normalized_email, created_at DESC) WHERE anonymous_at_publish;

-- INDEX: private.announcement_submission_payment_intent_uidx
CREATE UNIQUE INDEX announcement_submission_payment_intent_uidx ON private.announcement_submission USING btree (stripe_payment_intent_id) WHERE (stripe_payment_intent_id IS NOT NULL);

-- INDEX: private.announcement_submission_refund_required_idx
CREATE INDEX announcement_submission_refund_required_idx ON private.announcement_submission USING btree (refund_required_at) WHERE ((refund_required_at IS NOT NULL) AND (refunded_at IS NULL));

-- INDEX: private.announcement_submission_stripe_session_uidx
CREATE UNIQUE INDEX announcement_submission_stripe_session_uidx ON private.announcement_submission USING btree (stripe_checkout_session_id) WHERE (stripe_checkout_session_id IS NOT NULL);

-- INDEX: private.announcement_submission_utente_created_idx
CREATE INDEX announcement_submission_utente_created_idx ON private.announcement_submission USING btree (utente_id, created_at DESC);

-- INDEX: private.distribution_current_channel_idx
CREATE UNIQUE INDEX distribution_current_channel_idx ON private.distribution_record_v1 USING btree (publication_key, channel_id) WHERE ((NOT superseded) AND (channel_id IS NOT NULL));

-- INDEX: private.distribution_record_announcement_idx
CREATE INDEX distribution_record_announcement_idx ON private.distribution_record_v1 USING btree (announcement_id);

-- INDEX: private.distribution_record_channel_idx
CREATE INDEX distribution_record_channel_idx ON private.distribution_record_v1 USING btree (channel_id, updated_at DESC);

-- INDEX: private.distribution_record_history_idx
CREATE INDEX distribution_record_history_idx ON private.distribution_record_v1 USING btree (updated_at DESC, id DESC);

-- INDEX: private.distribution_record_publication_idx
CREATE INDEX distribution_record_publication_idx ON private.distribution_record_v1 USING btree (publication_key);

-- INDEX: private.interessi_annuncio_idx
CREATE INDEX interessi_annuncio_idx ON private.manifestazioni_interesse USING btree (uuid_annuncio) WHERE (uuid_annuncio IS NOT NULL);

-- INDEX: private.interessi_destinatario_idx
CREATE INDEX interessi_destinatario_idx ON private.manifestazioni_interesse USING btree (uuid_utente_destinatario, creato_il DESC);

-- INDEX: private.interessi_mittente_annuncio_idx
CREATE INDEX interessi_mittente_annuncio_idx ON private.manifestazioni_interesse USING btree (uuid_utente_mittente, uuid_annuncio, creato_il DESC) WHERE (uuid_annuncio IS NOT NULL);

-- INDEX: private.interessi_mittente_giorno_idx
CREATE INDEX interessi_mittente_giorno_idx ON private.manifestazioni_interesse USING btree (uuid_utente_mittente, creato_il DESC);

-- INDEX: private.interessi_mittente_sottoprofilo_idx
CREATE INDEX interessi_mittente_sottoprofilo_idx ON private.manifestazioni_interesse USING btree (uuid_utente_mittente, uuid_profilo_destinatario, sottoprofilo_destinatario, creato_il DESC) WHERE (uuid_profilo_destinatario IS NOT NULL);

-- INDEX: private.interessi_profilo_destinatario_idx
CREATE INDEX interessi_profilo_destinatario_idx ON private.manifestazioni_interesse USING btree (uuid_profilo_destinatario) WHERE (uuid_profilo_destinatario IS NOT NULL);

-- INDEX: private.interessi_profilo_mittente_idx
CREATE INDEX interessi_profilo_mittente_idx ON private.manifestazioni_interesse USING btree (uuid_profilo_mittente);

-- INDEX: private.notifiche_destinatario_data_idx
CREATE INDEX notifiche_destinatario_data_idx ON private.notifiche USING btree (destinatario, creato_il DESC, id DESC);

-- INDEX: private.notifiche_interesse_idx
CREATE INDEX notifiche_interesse_idx ON private.notifiche USING btree (interesse_id) WHERE (interesse_id IS NOT NULL);

-- INDEX: private.notifiche_non_lette_idx
CREATE INDEX notifiche_non_lette_idx ON private.notifiche USING btree (destinatario) WHERE (letto_il IS NULL);

-- INDEX: private.publish_email_otp_request_requested_at_idx
CREATE INDEX publish_email_otp_request_requested_at_idx ON private.publish_email_otp_request USING btree (requested_at);

-- INDEX: private.regional_publication_owner_idx
CREATE INDEX regional_publication_owner_idx ON private.regional_publication USING btree (owner_id);

-- INDEX: private.registration_intent_expires_at_idx
CREATE INDEX registration_intent_expires_at_idx ON private.registration_intent USING btree (expires_at);

-- INDEX: private.segnalazioni_admin_order_idx
CREATE INDEX segnalazioni_admin_order_idx ON private.segnalazioni USING btree (creato_il DESC, admin_uuid DESC);

-- INDEX: private.segnalazioni_admin_status_idx
CREATE INDEX segnalazioni_admin_status_idx ON private.segnalazioni USING btree (stato, creato_il DESC, admin_uuid DESC);

-- INDEX: private.segnalazioni_anonimo_annuncio_quota_idx
CREATE INDEX segnalazioni_anonimo_annuncio_quota_idx ON private.segnalazioni USING btree (chiave_anonima_hash, uuid_annuncio, creato_il DESC) WHERE ((chiave_anonima_hash IS NOT NULL) AND (uuid_annuncio IS NOT NULL));

-- INDEX: private.segnalazioni_anonimo_profilo_quota_idx
CREATE INDEX segnalazioni_anonimo_profilo_quota_idx ON private.segnalazioni USING btree (chiave_anonima_hash, uuid_profilo, creato_il DESC) WHERE ((chiave_anonima_hash IS NOT NULL) AND (uuid_profilo IS NOT NULL));

-- INDEX: private.segnalazioni_utente_annuncio_quota_idx
CREATE INDEX segnalazioni_utente_annuncio_quota_idx ON private.segnalazioni USING btree (uuid_utente_segnalatore, uuid_annuncio, creato_il DESC) WHERE ((uuid_utente_segnalatore IS NOT NULL) AND (uuid_annuncio IS NOT NULL));

-- INDEX: private.segnalazioni_utente_profilo_quota_idx
CREATE INDEX segnalazioni_utente_profilo_quota_idx ON private.segnalazioni USING btree (uuid_utente_segnalatore, uuid_profilo, creato_il DESC) WHERE ((uuid_utente_segnalatore IS NOT NULL) AND (uuid_profilo IS NOT NULL));

-- INDEX: private.segnalazioni_uuid_annuncio_idx
CREATE INDEX segnalazioni_uuid_annuncio_idx ON private.segnalazioni USING btree (uuid_annuncio);

-- INDEX: private.segnalazioni_uuid_profilo_idx
CREATE INDEX segnalazioni_uuid_profilo_idx ON private.segnalazioni USING btree (uuid_profilo);

-- INDEX: private.segnalazioni_uuid_utente_segnalatore_idx
CREATE INDEX segnalazioni_uuid_utente_segnalatore_idx ON private.segnalazioni USING btree (uuid_utente_segnalatore);

-- INDEX: public.annuncio_admin_order_v1_idx
CREATE INDEX annuncio_admin_order_v1_idx ON public.annuncio USING btree (creato_il DESC NULLS LAST, uuid DESC);

-- INDEX: public.annuncio_admin_trash_order_v1_idx
CREATE INDEX annuncio_admin_trash_order_v1_idx ON public.annuncio USING btree (((eliminato_il IS NOT NULL)), creato_il DESC NULLS LAST, uuid DESC);

-- INDEX: public.annuncio_autore_annuncio_creato_il_idx
CREATE INDEX annuncio_autore_annuncio_creato_il_idx ON public.annuncio USING btree (autore_annuncio, creato_il DESC);

-- INDEX: public.annuncio_creato_da_creato_il_idx
CREATE INDEX annuncio_creato_da_creato_il_idx ON public.annuncio USING btree (creato_da, creato_il DESC);

-- INDEX: public.annuncio_profile_moderation_idx
CREATE INDEX annuncio_profile_moderation_idx ON public.annuncio USING btree (autore_annuncio, tipologia_annuncio);

-- INDEX: public.annuncio_public_priority_order_idx
CREATE INDEX annuncio_public_priority_order_idx ON public.annuncio USING btree (priorita_attiva DESC, creato_il DESC, uuid DESC) WHERE ((stato_annuncio = 'pubblicato'::text) AND (nascosto = false) AND (privato = false));

-- INDEX: public.annuncio_publication_idx
CREATE INDEX annuncio_publication_idx ON public.annuncio USING btree (gruppo_pubblicazione);

-- INDEX: public.annuncio_publication_region_idx
CREATE UNIQUE INDEX annuncio_publication_region_idx ON public.annuncio USING btree (gruppo_pubblicazione, regione_pubblicazione) NULLS NOT DISTINCT WHERE (gruppo_pubblicazione IS NOT NULL);

-- INDEX: public.annuncio_salvato_announcement_idx
CREATE INDEX annuncio_salvato_announcement_idx ON public.annuncio_salvato USING btree (uuid_annuncio);

-- INDEX: public.annuncio_salvato_user_date_idx
CREATE INDEX annuncio_salvato_user_date_idx ON public.annuncio_salvato USING btree (uuid_utente, salvato_il DESC, uuid_annuncio DESC);

-- INDEX: public.annuncio_ultima_modifica_da_idx
CREATE INDEX annuncio_ultima_modifica_da_idx ON public.annuncio USING btree (ultima_modifica_da);

-- INDEX: public.follow_source_subprofile_idx
CREATE INDEX follow_source_subprofile_idx ON public.profilo_follow USING btree (uuid_profilo_follower, sottoprofilo_follower);

-- INDEX: public.follow_target_subprofile_idx
CREATE INDEX follow_target_subprofile_idx ON public.profilo_follow USING btree (uuid_profilo_seguito, sottoprofilo_seguito, creato_il DESC);

-- INDEX: public.invito_admin_pending_idx
CREATE INDEX invito_admin_pending_idx ON public.invito USING btree (uuid_invitante, confermato_il DESC, invito_uuid DESC) WHERE ((confermato_il IS NOT NULL) AND (considerato = false));

-- INDEX: public.invito_invitante_confermato_idx
CREATE INDEX invito_invitante_confermato_idx ON public.invito USING btree (uuid_invitante, confermato_il) WHERE (confermato_il IS NOT NULL);

-- INDEX: public.link_social_annuncio_uuid_annuncio_idx
CREATE INDEX link_social_annuncio_uuid_annuncio_idx ON public.link_social_annuncio USING btree (uuid_annuncio);

-- INDEX: public.link_social_profilo_managed_platform_uidx
CREATE UNIQUE INDEX link_social_profilo_managed_platform_uidx ON public.link_social_profilo USING btree (uuid_profilo, sottoprofilo, piattaforma) WHERE ((sottoprofilo IS NOT NULL) AND (piattaforma = ANY (ARRAY['website'::text, 'instagram'::text, 'facebook'::text, 'youtube'::text, 'linkedin'::text])));

-- INDEX: public.link_social_profilo_uuid_profilo_idx
CREATE INDEX link_social_profilo_uuid_profilo_idx ON public.link_social_profilo USING btree (uuid_profilo);

-- INDEX: public.localita_annuncio_uuid_annuncio_idx
CREATE INDEX localita_annuncio_uuid_annuncio_idx ON public.localita_annuncio USING btree (uuid_annuncio);

-- INDEX: public.localita_profilo_unique_location_idx
CREATE UNIQUE INDEX localita_profilo_unique_location_idx ON public.localita_profilo USING btree (uuid_profilo, COALESCE(sottoprofilo, ''::text), COALESCE(id_sottoprofilo, (0)::bigint), regione, COALESCE(citta, ''::text));

-- INDEX: public.media_annuncio_path_idx
CREATE INDEX media_annuncio_path_idx ON public.media_annuncio USING btree (link_media);

-- INDEX: public.media_annuncio_uuid_annuncio_idx
CREATE INDEX media_annuncio_uuid_annuncio_idx ON public.media_annuncio USING btree (uuid_annuncio);

-- INDEX: public.media_profilo_foto_lookup_idx
CREATE INDEX media_profilo_foto_lookup_idx ON public.media_profilo USING btree (uuid_profilo, sottoprofilo) WHERE (formato_media = 'foto_profilo'::text);

-- INDEX: public.media_profilo_foto_principale_uidx
CREATE UNIQUE INDEX media_profilo_foto_principale_uidx ON public.media_profilo USING btree (uuid_profilo) WHERE ((formato_media = 'foto_profilo'::text) AND (sottoprofilo IS NULL));

-- INDEX: public.media_profilo_foto_sottoprofilo_uidx
CREATE UNIQUE INDEX media_profilo_foto_sottoprofilo_uidx ON public.media_profilo USING btree (uuid_profilo, sottoprofilo) WHERE ((formato_media = 'foto_profilo'::text) AND (sottoprofilo IS NOT NULL));

-- INDEX: public.media_profilo_uuid_annuncio_idx
CREATE INDEX media_profilo_uuid_annuncio_idx ON public.media_profilo USING btree (uuid_profilo);

-- INDEX: public.media_profilo_uuid_profilo_idx
CREATE INDEX media_profilo_uuid_profilo_idx ON public.media_profilo USING btree (uuid_profilo);

-- INDEX: public.media_profilo_video_highlights_uidx
CREATE UNIQUE INDEX media_profilo_video_highlights_uidx ON public.media_profilo USING btree (uuid_profilo) WHERE (formato_media = 'video_highlights'::text);

-- INDEX: public.profile_type_state_moderated_idx
CREATE INDEX profile_type_state_moderated_idx ON public.profile_type_state USING btree (profile_type, profile_id) WHERE admin_hidden;

-- INDEX: public.profilo_arbitro_sport_principale_idx
CREATE INDEX profilo_arbitro_sport_principale_idx ON public.profilo_arbitro USING btree (sport_principale);

-- INDEX: public.profilo_arbitro_uuid_profilo_key
CREATE UNIQUE INDEX profilo_arbitro_uuid_profilo_key ON public.profilo_arbitro USING btree (uuid_profilo);

-- INDEX: public.profilo_campi_impianti_sport_principale_idx
CREATE INDEX profilo_campi_impianti_sport_principale_idx ON public.profilo_campi_impianti USING btree (sport_principale);

-- INDEX: public.profilo_campi_impianti_uuid_profilo_key
CREATE UNIQUE INDEX profilo_campi_impianti_uuid_profilo_key ON public.profilo_campi_impianti USING btree (uuid_profilo);

-- INDEX: public.profilo_creato_da_idx
CREATE INDEX profilo_creato_da_idx ON public.profilo USING btree (creato_da);

-- INDEX: public.profilo_creator_sport_principale_idx
CREATE INDEX profilo_creator_sport_principale_idx ON public.profilo_creator USING btree (sport_principale);

-- INDEX: public.profilo_creator_uuid_profilo_key
CREATE UNIQUE INDEX profilo_creator_uuid_profilo_key ON public.profilo_creator USING btree (uuid_profilo);

-- INDEX: public.profilo_follow_followers_date_idx
CREATE INDEX profilo_follow_followers_date_idx ON public.profilo_follow USING btree (uuid_profilo_seguito, creato_il DESC, uuid_profilo_follower DESC);

-- INDEX: public.profilo_follow_following_date_idx
CREATE INDEX profilo_follow_following_date_idx ON public.profilo_follow USING btree (uuid_profilo_follower, creato_il DESC, uuid_profilo_seguito DESC);

-- INDEX: public.profilo_giocatore_sport_principale_idx
CREATE INDEX profilo_giocatore_sport_principale_idx ON public.profilo_giocatore USING btree (sport_principale);

-- INDEX: public.profilo_giocatore_squadra_attuale_idx
CREATE INDEX profilo_giocatore_squadra_attuale_idx ON public.profilo_giocatore USING btree (squadra_attuale_id) WHERE (squadra_attuale_id IS NOT NULL);

-- INDEX: public.profilo_giocatore_uuid_profilo_key
CREATE UNIQUE INDEX profilo_giocatore_uuid_profilo_key ON public.profilo_giocatore USING btree (uuid_profilo);

-- INDEX: public.profilo_servizi_consulenze_sport_principale_idx
CREATE INDEX profilo_servizi_consulenze_sport_principale_idx ON public.profilo_servizi_consulenze USING btree (sport_principale);

-- INDEX: public.profilo_servizi_consulenze_uuid_profilo_key
CREATE UNIQUE INDEX profilo_servizi_consulenze_uuid_profilo_key ON public.profilo_servizi_consulenze USING btree (uuid_profilo);

-- INDEX: public.profilo_squadra_sport_principale_idx
CREATE INDEX profilo_squadra_sport_principale_idx ON public.profilo_squadra USING btree (sport_principale);

-- INDEX: public.profilo_squadra_torneo_attuale_idx
CREATE INDEX profilo_squadra_torneo_attuale_idx ON public.profilo_squadra USING btree (torneo_attuale_id) WHERE (torneo_attuale_id IS NOT NULL);

-- INDEX: public.profilo_squadra_uuid_profilo_key
CREATE UNIQUE INDEX profilo_squadra_uuid_profilo_key ON public.profilo_squadra USING btree (uuid_profilo);

-- INDEX: public.profilo_staff_sportivo_sport_principale_idx
CREATE INDEX profilo_staff_sportivo_sport_principale_idx ON public.profilo_staff_sportivo USING btree (sport_principale);

-- INDEX: public.profilo_staff_sportivo_uuid_profilo_key
CREATE UNIQUE INDEX profilo_staff_sportivo_uuid_profilo_key ON public.profilo_staff_sportivo USING btree (uuid_profilo);

-- INDEX: public.profilo_torneo_evento_sport_principale_idx
CREATE INDEX profilo_torneo_evento_sport_principale_idx ON public.profilo_torneo_evento USING btree (sport_principale);

-- INDEX: public.profilo_torneo_evento_uuid_profilo_key
CREATE UNIQUE INDEX profilo_torneo_evento_uuid_profilo_key ON public.profilo_torneo_evento USING btree (uuid_profilo);

-- INDEX: public.profilo_ultima_modifica_da_idx
CREATE INDEX profilo_ultima_modifica_da_idx ON public.profilo USING btree (ultima_modifica_da);

-- INDEX: public.profilo_uuid_utente_key
CREATE UNIQUE INDEX profilo_uuid_utente_key ON public.profilo USING btree (uuid_utente);

-- INDEX: public.utente_admin_directory_idx
CREATE INDEX utente_admin_directory_idx ON public.utente USING btree (creato_il DESC, utente_uuid DESC) WHERE (tipologia_utente = 'Utente'::text);

-- INDEX: public.utente_codice_invito_key
CREATE UNIQUE INDEX utente_codice_invito_key ON public.utente USING btree (codice_invito) WHERE (codice_invito IS NOT NULL);

-- INDEX: public.utente_indirizzo_email_normalized_key
CREATE UNIQUE INDEX utente_indirizzo_email_normalized_key ON public.utente USING btree (lower(btrim(indirizzo_email))) WHERE (indirizzo_email IS NOT NULL);

-- TRIGGER: auth.users on_auth_user_created
CREATE TRIGGER on_auth_user_created AFTER INSERT ON auth.users FOR EACH ROW EXECUTE FUNCTION private.handle_auth_user_created();

-- TRIGGER: auth.users on_auth_user_email_updated
CREATE TRIGGER on_auth_user_email_updated AFTER UPDATE OF email ON auth.users FOR EACH ROW EXECUTE FUNCTION private.handle_auth_user_email_updated();

-- TRIGGER: auth.users on_auth_user_invitation_confirmed
CREATE TRIGGER on_auth_user_invitation_confirmed AFTER UPDATE OF email_confirmed_at ON auth.users FOR EACH ROW EXECUTE FUNCTION private.confirm_registration_invitation();

-- TRIGGER: private.manifestazioni_interesse notification_interest
CREATE TRIGGER notification_interest AFTER INSERT ON private.manifestazioni_interesse FOR EACH ROW EXECUTE FUNCTION private.notify_interest_v1();

-- TRIGGER: private.segnalazioni notification_report
CREATE TRIGGER notification_report AFTER INSERT ON private.segnalazioni FOR EACH ROW EXECUTE FUNCTION private.notify_report_v1();

-- TRIGGER: private.registration_intent reject_restricted_registration
CREATE TRIGGER reject_restricted_registration BEFORE INSERT OR UPDATE ON private.registration_intent FOR EACH ROW EXECUTE FUNCTION private.reject_restricted_registration_v1();

-- TRIGGER: private.announcement_whatsapp_v1 sync_legacy_distribution
CREATE TRIGGER sync_legacy_distribution AFTER INSERT OR UPDATE ON private.announcement_whatsapp_v1 FOR EACH ROW EXECUTE FUNCTION private.sync_legacy_distribution_v1();

-- TRIGGER: public.annuncio_arbitro admin_lock_parent_v1
CREATE TRIGGER admin_lock_parent_v1 BEFORE INSERT OR DELETE OR UPDATE ON public.annuncio_arbitro FOR EACH ROW EXECUTE FUNCTION private.lock_announcement_child_parent_v1();

-- TRIGGER: public.annuncio_campo_impianto admin_lock_parent_v1
CREATE TRIGGER admin_lock_parent_v1 BEFORE INSERT OR DELETE OR UPDATE ON public.annuncio_campo_impianto FOR EACH ROW EXECUTE FUNCTION private.lock_announcement_child_parent_v1();

-- TRIGGER: public.annuncio_creator admin_lock_parent_v1
CREATE TRIGGER admin_lock_parent_v1 BEFORE INSERT OR DELETE OR UPDATE ON public.annuncio_creator FOR EACH ROW EXECUTE FUNCTION private.lock_announcement_child_parent_v1();

-- TRIGGER: public.annuncio_generico admin_lock_parent_v1
CREATE TRIGGER admin_lock_parent_v1 BEFORE INSERT OR DELETE OR UPDATE ON public.annuncio_generico FOR EACH ROW EXECUTE FUNCTION private.lock_announcement_child_parent_v1();

-- TRIGGER: public.annuncio_giocatore admin_lock_parent_v1
CREATE TRIGGER admin_lock_parent_v1 BEFORE INSERT OR DELETE OR UPDATE ON public.annuncio_giocatore FOR EACH ROW EXECUTE FUNCTION private.lock_announcement_child_parent_v1();

-- TRIGGER: public.annuncio_servizi_consulenze admin_lock_parent_v1
CREATE TRIGGER admin_lock_parent_v1 BEFORE INSERT OR DELETE OR UPDATE ON public.annuncio_servizi_consulenze FOR EACH ROW EXECUTE FUNCTION private.lock_announcement_child_parent_v1();

-- TRIGGER: public.annuncio_squadra_cerca_giocatore admin_lock_parent_v1
CREATE TRIGGER admin_lock_parent_v1 BEFORE INSERT OR DELETE OR UPDATE ON public.annuncio_squadra_cerca_giocatore FOR EACH ROW EXECUTE FUNCTION private.lock_announcement_child_parent_v1();

-- TRIGGER: public.annuncio_squadra_cerca_partita admin_lock_parent_v1
CREATE TRIGGER admin_lock_parent_v1 BEFORE INSERT OR DELETE OR UPDATE ON public.annuncio_squadra_cerca_partita FOR EACH ROW EXECUTE FUNCTION private.lock_announcement_child_parent_v1();

-- TRIGGER: public.annuncio_squadra_cerca_sponsor admin_lock_parent_v1
CREATE TRIGGER admin_lock_parent_v1 BEFORE INSERT OR DELETE OR UPDATE ON public.annuncio_squadra_cerca_sponsor FOR EACH ROW EXECUTE FUNCTION private.lock_announcement_child_parent_v1();

-- TRIGGER: public.annuncio_squadra_cerca_staff admin_lock_parent_v1
CREATE TRIGGER admin_lock_parent_v1 BEFORE INSERT OR DELETE OR UPDATE ON public.annuncio_squadra_cerca_staff FOR EACH ROW EXECUTE FUNCTION private.lock_announcement_child_parent_v1();

-- TRIGGER: public.annuncio_staff_sportivo admin_lock_parent_v1
CREATE TRIGGER admin_lock_parent_v1 BEFORE INSERT OR DELETE OR UPDATE ON public.annuncio_staff_sportivo FOR EACH ROW EXECUTE FUNCTION private.lock_announcement_child_parent_v1();

-- TRIGGER: public.annuncio_torneo_evento admin_lock_parent_v1
CREATE TRIGGER admin_lock_parent_v1 BEFORE INSERT OR DELETE OR UPDATE ON public.annuncio_torneo_evento FOR EACH ROW EXECUTE FUNCTION private.lock_announcement_child_parent_v1();

-- TRIGGER: public.contatto_annuncio admin_lock_parent_v1
CREATE TRIGGER admin_lock_parent_v1 BEFORE INSERT OR DELETE OR UPDATE ON public.contatto_annuncio FOR EACH ROW EXECUTE FUNCTION private.lock_announcement_child_parent_v1();

-- TRIGGER: public.link_social_annuncio admin_lock_parent_v1
CREATE TRIGGER admin_lock_parent_v1 BEFORE INSERT OR DELETE OR UPDATE ON public.link_social_annuncio FOR EACH ROW EXECUTE FUNCTION private.lock_announcement_child_parent_v1();

-- TRIGGER: public.localita_annuncio admin_lock_parent_v1
CREATE TRIGGER admin_lock_parent_v1 BEFORE INSERT OR DELETE OR UPDATE ON public.localita_annuncio FOR EACH ROW EXECUTE FUNCTION private.lock_announcement_child_parent_v1();

-- TRIGGER: public.media_annuncio admin_lock_parent_v1
CREATE TRIGGER admin_lock_parent_v1 BEFORE INSERT OR DELETE OR UPDATE ON public.media_annuncio FOR EACH ROW EXECUTE FUNCTION private.lock_announcement_child_parent_v1();

-- TRIGGER: public.annuncio announcement_activity_change
CREATE CONSTRAINT TRIGGER announcement_activity_change AFTER INSERT OR DELETE OR UPDATE ON public.annuncio DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.track_announcement_activity();

-- TRIGGER: public.annuncio_arbitro announcement_activity_change
CREATE CONSTRAINT TRIGGER announcement_activity_change AFTER INSERT OR DELETE OR UPDATE ON public.annuncio_arbitro DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.track_announcement_activity();

-- TRIGGER: public.annuncio_campo_impianto announcement_activity_change
CREATE CONSTRAINT TRIGGER announcement_activity_change AFTER INSERT OR DELETE OR UPDATE ON public.annuncio_campo_impianto DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.track_announcement_activity();

-- TRIGGER: public.annuncio_creator announcement_activity_change
CREATE CONSTRAINT TRIGGER announcement_activity_change AFTER INSERT OR DELETE OR UPDATE ON public.annuncio_creator DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.track_announcement_activity();

-- TRIGGER: public.annuncio_giocatore announcement_activity_change
CREATE CONSTRAINT TRIGGER announcement_activity_change AFTER INSERT OR DELETE OR UPDATE ON public.annuncio_giocatore DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.track_announcement_activity();

-- TRIGGER: public.annuncio_servizi_consulenze announcement_activity_change
CREATE CONSTRAINT TRIGGER announcement_activity_change AFTER INSERT OR DELETE OR UPDATE ON public.annuncio_servizi_consulenze DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.track_announcement_activity();

-- TRIGGER: public.annuncio_squadra_cerca_giocatore announcement_activity_change
CREATE CONSTRAINT TRIGGER announcement_activity_change AFTER INSERT OR DELETE OR UPDATE ON public.annuncio_squadra_cerca_giocatore DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.track_announcement_activity();

-- TRIGGER: public.annuncio_squadra_cerca_partita announcement_activity_change
CREATE CONSTRAINT TRIGGER announcement_activity_change AFTER INSERT OR DELETE OR UPDATE ON public.annuncio_squadra_cerca_partita DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.track_announcement_activity();

-- TRIGGER: public.annuncio_squadra_cerca_sponsor announcement_activity_change
CREATE CONSTRAINT TRIGGER announcement_activity_change AFTER INSERT OR DELETE OR UPDATE ON public.annuncio_squadra_cerca_sponsor DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.track_announcement_activity();

-- TRIGGER: public.annuncio_squadra_cerca_staff announcement_activity_change
CREATE CONSTRAINT TRIGGER announcement_activity_change AFTER INSERT OR DELETE OR UPDATE ON public.annuncio_squadra_cerca_staff DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.track_announcement_activity();

-- TRIGGER: public.annuncio_staff_sportivo announcement_activity_change
CREATE CONSTRAINT TRIGGER announcement_activity_change AFTER INSERT OR DELETE OR UPDATE ON public.annuncio_staff_sportivo DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.track_announcement_activity();

-- TRIGGER: public.annuncio_torneo_evento announcement_activity_change
CREATE CONSTRAINT TRIGGER announcement_activity_change AFTER INSERT OR DELETE OR UPDATE ON public.annuncio_torneo_evento DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.track_announcement_activity();

-- TRIGGER: public.link_social_annuncio announcement_activity_change
CREATE CONSTRAINT TRIGGER announcement_activity_change AFTER INSERT OR DELETE OR UPDATE ON public.link_social_annuncio DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.track_announcement_activity();

-- TRIGGER: public.localita_annuncio announcement_activity_change
CREATE CONSTRAINT TRIGGER announcement_activity_change AFTER INSERT OR DELETE OR UPDATE ON public.localita_annuncio DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.track_announcement_activity();

-- TRIGGER: public.media_annuncio announcement_activity_change
CREATE CONSTRAINT TRIGGER announcement_activity_change AFTER INSERT OR DELETE OR UPDATE ON public.media_annuncio DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.track_announcement_activity();

-- TRIGGER: public.annuncio assert_regional_announcement
CREATE CONSTRAINT TRIGGER assert_regional_announcement AFTER INSERT OR UPDATE ON public.annuncio DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.assert_regional_announcement();

-- TRIGGER: public.localita_annuncio assert_regional_locations
CREATE CONSTRAINT TRIGGER assert_regional_locations AFTER INSERT OR DELETE OR UPDATE ON public.localita_annuncio DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.assert_regional_announcement();

-- TRIGGER: public.annuncio auto_approve_new_announcement_until_v1
CREATE CONSTRAINT TRIGGER auto_approve_new_announcement_until_v1 AFTER INSERT ON public.annuncio DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.auto_approve_new_announcement_until_v1();

-- TRIGGER: public.annuncio before_annuncio_visibility_update
CREATE TRIGGER before_annuncio_visibility_update BEFORE UPDATE OF nascosto ON public.annuncio FOR EACH ROW EXECUTE FUNCTION private.stamp_annuncio_visibility_update();

-- TRIGGER: public.utente before_invitation_code_changed
CREATE TRIGGER before_invitation_code_changed BEFORE UPDATE OF codice_invito ON public.utente FOR EACH ROW EXECUTE FUNCTION private.keep_invitation_code_stable();

-- TRIGGER: public.profilo_arbitro clean_subprofile_instance
CREATE TRIGGER clean_subprofile_instance BEFORE DELETE ON public.profilo_arbitro FOR EACH ROW EXECUTE FUNCTION private.clean_subprofile_instance_v1('arbitro');

-- TRIGGER: public.profilo_campi_impianti clean_subprofile_instance
CREATE TRIGGER clean_subprofile_instance BEFORE DELETE ON public.profilo_campi_impianti FOR EACH ROW EXECUTE FUNCTION private.clean_subprofile_instance_v1('campi-impianti-sportivi');

-- TRIGGER: public.profilo_creator clean_subprofile_instance
CREATE TRIGGER clean_subprofile_instance BEFORE DELETE ON public.profilo_creator FOR EACH ROW EXECUTE FUNCTION private.clean_subprofile_instance_v1('creators');

-- TRIGGER: public.profilo_giocatore clean_subprofile_instance
CREATE TRIGGER clean_subprofile_instance BEFORE DELETE ON public.profilo_giocatore FOR EACH ROW EXECUTE FUNCTION private.clean_subprofile_instance_v1('giocatore');

-- TRIGGER: public.profilo_servizi_consulenze clean_subprofile_instance
CREATE TRIGGER clean_subprofile_instance BEFORE DELETE ON public.profilo_servizi_consulenze FOR EACH ROW EXECUTE FUNCTION private.clean_subprofile_instance_v1('servizi-consulenze');

-- TRIGGER: public.profilo_squadra clean_subprofile_instance
CREATE TRIGGER clean_subprofile_instance BEFORE DELETE ON public.profilo_squadra FOR EACH ROW EXECUTE FUNCTION private.clean_subprofile_instance_v1('squadra');

-- TRIGGER: public.profilo_staff_sportivo clean_subprofile_instance
CREATE TRIGGER clean_subprofile_instance BEFORE DELETE ON public.profilo_staff_sportivo FOR EACH ROW EXECUTE FUNCTION private.clean_subprofile_instance_v1('staff-sportivo');

-- TRIGGER: public.profilo_torneo_evento clean_subprofile_instance
CREATE TRIGGER clean_subprofile_instance BEFORE DELETE ON public.profilo_torneo_evento FOR EACH ROW EXECUTE FUNCTION private.clean_subprofile_instance_v1('torneo-evento');

-- TRIGGER: public.profilo detach_hidden_base_current_teams
CREATE TRIGGER detach_hidden_base_current_teams BEFORE UPDATE OF nascosto ON public.profilo FOR EACH ROW EXECUTE FUNCTION private.detach_hidden_base_current_teams_v1();

-- TRIGGER: public.localita_annuncio guard_professional_announcement_location
CREATE TRIGGER guard_professional_announcement_location BEFORE INSERT OR UPDATE ON public.localita_annuncio FOR EACH ROW EXECUTE FUNCTION private.guard_professional_location_v1();

-- TRIGGER: public.localita_profilo guard_professional_profile_location
CREATE TRIGGER guard_professional_profile_location BEFORE INSERT OR UPDATE ON public.localita_profilo FOR EACH ROW EXECUTE FUNCTION private.guard_professional_location_v1();

-- TRIGGER: public.annuncio guard_regional_identity
CREATE TRIGGER guard_regional_identity BEFORE UPDATE ON public.annuncio FOR EACH ROW EXECUTE FUNCTION private.guard_regional_announcement_identity();

-- TRIGGER: public.profilo_arbitro initialize_subprofile_avatar
CREATE TRIGGER initialize_subprofile_avatar AFTER INSERT ON public.profilo_arbitro FOR EACH ROW EXECUTE FUNCTION private.clean_subprofile_instance_v1('arbitro');

-- TRIGGER: public.profilo_campi_impianti initialize_subprofile_avatar
CREATE TRIGGER initialize_subprofile_avatar AFTER INSERT ON public.profilo_campi_impianti FOR EACH ROW EXECUTE FUNCTION private.clean_subprofile_instance_v1('campi-impianti-sportivi');

-- TRIGGER: public.profilo_creator initialize_subprofile_avatar
CREATE TRIGGER initialize_subprofile_avatar AFTER INSERT ON public.profilo_creator FOR EACH ROW EXECUTE FUNCTION private.clean_subprofile_instance_v1('creators');

-- TRIGGER: public.profilo_giocatore initialize_subprofile_avatar
CREATE TRIGGER initialize_subprofile_avatar AFTER INSERT ON public.profilo_giocatore FOR EACH ROW EXECUTE FUNCTION private.clean_subprofile_instance_v1('giocatore');

-- TRIGGER: public.profilo_servizi_consulenze initialize_subprofile_avatar
CREATE TRIGGER initialize_subprofile_avatar AFTER INSERT ON public.profilo_servizi_consulenze FOR EACH ROW EXECUTE FUNCTION private.clean_subprofile_instance_v1('servizi-consulenze');

-- TRIGGER: public.profilo_squadra initialize_subprofile_avatar
CREATE TRIGGER initialize_subprofile_avatar AFTER INSERT ON public.profilo_squadra FOR EACH ROW EXECUTE FUNCTION private.clean_subprofile_instance_v1('squadra');

-- TRIGGER: public.profilo_staff_sportivo initialize_subprofile_avatar
CREATE TRIGGER initialize_subprofile_avatar AFTER INSERT ON public.profilo_staff_sportivo FOR EACH ROW EXECUTE FUNCTION private.clean_subprofile_instance_v1('staff-sportivo');

-- TRIGGER: public.profilo_torneo_evento initialize_subprofile_avatar
CREATE TRIGGER initialize_subprofile_avatar AFTER INSERT ON public.profilo_torneo_evento FOR EACH ROW EXECUTE FUNCTION private.clean_subprofile_instance_v1('torneo-evento');

-- TRIGGER: public.annuncio manage_priority_announcement_lifecycle_v1
CREATE TRIGGER manage_priority_announcement_lifecycle_v1 BEFORE DELETE OR UPDATE ON public.annuncio FOR EACH ROW EXECUTE FUNCTION private.manage_priority_announcement_lifecycle_v1();

-- TRIGGER: public.annuncio notification_announcement
CREATE TRIGGER notification_announcement AFTER INSERT OR UPDATE OF stato_annuncio, nascosto, privato ON public.annuncio FOR EACH ROW EXECUTE FUNCTION private.notify_announcement_v1();

-- TRIGGER: public.profilo_follow notification_follow
CREATE TRIGGER notification_follow AFTER INSERT ON public.profilo_follow FOR EACH ROW EXECUTE FUNCTION private.notify_follow_v1();

-- TRIGGER: public.restricted_profile_access notification_special_profile
CREATE TRIGGER notification_special_profile AFTER INSERT ON public.restricted_profile_access FOR EACH ROW EXECUTE FUNCTION private.notify_special_profile_v1();

-- TRIGGER: public.link_social_profilo profile_activity_change
CREATE CONSTRAINT TRIGGER profile_activity_change AFTER INSERT OR DELETE OR UPDATE ON public.link_social_profilo DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.track_profile_activity();

-- TRIGGER: public.localita_profilo profile_activity_change
CREATE CONSTRAINT TRIGGER profile_activity_change AFTER INSERT OR DELETE OR UPDATE ON public.localita_profilo DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.track_profile_activity();

-- TRIGGER: public.media_profilo profile_activity_change
CREATE CONSTRAINT TRIGGER profile_activity_change AFTER INSERT OR DELETE OR UPDATE ON public.media_profilo DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.track_profile_activity();

-- TRIGGER: public.profilo profile_activity_change
CREATE CONSTRAINT TRIGGER profile_activity_change AFTER INSERT OR DELETE OR UPDATE ON public.profilo DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.track_profile_activity();

-- TRIGGER: public.profilo_arbitro profile_activity_change
CREATE CONSTRAINT TRIGGER profile_activity_change AFTER INSERT OR DELETE OR UPDATE ON public.profilo_arbitro DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.track_profile_activity('arbitro');

-- TRIGGER: public.profilo_campi_impianti profile_activity_change
CREATE CONSTRAINT TRIGGER profile_activity_change AFTER INSERT OR DELETE OR UPDATE ON public.profilo_campi_impianti DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.track_profile_activity('campi-impianti-sportivi');

-- TRIGGER: public.profilo_creator profile_activity_change
CREATE CONSTRAINT TRIGGER profile_activity_change AFTER INSERT OR DELETE OR UPDATE ON public.profilo_creator DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.track_profile_activity('creators');

-- TRIGGER: public.profilo_giocatore profile_activity_change
CREATE CONSTRAINT TRIGGER profile_activity_change AFTER INSERT OR DELETE OR UPDATE ON public.profilo_giocatore DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.track_profile_activity('giocatore');

-- TRIGGER: public.profilo_servizi_consulenze profile_activity_change
CREATE CONSTRAINT TRIGGER profile_activity_change AFTER INSERT OR DELETE OR UPDATE ON public.profilo_servizi_consulenze DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.track_profile_activity('servizi-consulenze');

-- TRIGGER: public.profilo_squadra profile_activity_change
CREATE CONSTRAINT TRIGGER profile_activity_change AFTER INSERT OR DELETE OR UPDATE ON public.profilo_squadra DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.track_profile_activity('squadra');

-- TRIGGER: public.profilo_staff_sportivo profile_activity_change
CREATE CONSTRAINT TRIGGER profile_activity_change AFTER INSERT OR DELETE OR UPDATE ON public.profilo_staff_sportivo DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.track_profile_activity('staff-sportivo');

-- TRIGGER: public.profilo_torneo_evento profile_activity_change
CREATE CONSTRAINT TRIGGER profile_activity_change AFTER INSERT OR DELETE OR UPDATE ON public.profilo_torneo_evento DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION private.track_profile_activity('torneo-evento');

-- TRIGGER: public.profile_type_state propagate_profile_hold
CREATE TRIGGER propagate_profile_hold AFTER UPDATE OF admin_hidden ON public.profile_type_state FOR EACH ROW EXECUTE FUNCTION private.propagate_profile_hold_v1();

-- TRIGGER: public.utente protect_admin_account_v1
CREATE TRIGGER protect_admin_account_v1 BEFORE INSERT OR UPDATE OF tipologia_utente, auth_user_uuid, utente_uuid, registrato_il ON public.utente FOR EACH ROW EXECUTE FUNCTION private.protect_admin_account_v1();

-- TRIGGER: public.restricted_profile_access prune_revoked_professional_regions
CREATE TRIGGER prune_revoked_professional_regions AFTER INSERT OR UPDATE OF allowed_regions ON public.restricted_profile_access FOR EACH ROW EXECUTE FUNCTION private.prune_revoked_professional_regions_v1();

-- TRIGGER: public.annuncio reject_admin_announcement_owner_v1
CREATE TRIGGER reject_admin_announcement_owner_v1 BEFORE INSERT OR UPDATE OF creato_da ON public.annuncio FOR EACH ROW EXECUTE FUNCTION private.reject_admin_personal_owner_v1();

-- TRIGGER: public.profilo reject_admin_profile_owner_v1
CREATE TRIGGER reject_admin_profile_owner_v1 BEFORE INSERT OR UPDATE OF uuid_utente ON public.profilo FOR EACH ROW EXECUTE FUNCTION private.reject_admin_personal_owner_v1();

-- TRIGGER: public.restricted_profile_access restricted_access_grant_guard
CREATE TRIGGER restricted_access_grant_guard BEFORE INSERT OR UPDATE ON public.restricted_profile_access FOR EACH ROW EXECUTE FUNCTION private.assert_restricted_profile_access_v1();

-- TRIGGER: public.annuncio_creator restricted_creator_announcement_guard
CREATE TRIGGER restricted_creator_announcement_guard BEFORE INSERT ON public.annuncio_creator FOR EACH ROW EXECUTE FUNCTION private.assert_restricted_profile_access_v1();

-- TRIGGER: public.profilo_creator restricted_creator_profile_guard
CREATE TRIGGER restricted_creator_profile_guard BEFORE INSERT ON public.profilo_creator FOR EACH ROW EXECUTE FUNCTION private.assert_restricted_profile_access_v1();

-- TRIGGER: public.annuncio_servizi_consulenze restricted_service_announcement_guard
CREATE TRIGGER restricted_service_announcement_guard BEFORE INSERT ON public.annuncio_servizi_consulenze FOR EACH ROW EXECUTE FUNCTION private.assert_restricted_profile_access_v1();

-- TRIGGER: public.profilo_servizi_consulenze restricted_service_profile_guard
CREATE TRIGGER restricted_service_profile_guard BEFORE INSERT ON public.profilo_servizi_consulenze FOR EACH ROW EXECUTE FUNCTION private.assert_restricted_profile_access_v1();

-- TRIGGER: public.profilo_arbitro subprofile_follow_cleanup
CREATE TRIGGER subprofile_follow_cleanup BEFORE DELETE ON public.profilo_arbitro FOR EACH ROW EXECUTE FUNCTION private.cleanup_subprofile_follow('arbitro');

-- TRIGGER: public.profilo_campi_impianti subprofile_follow_cleanup
CREATE TRIGGER subprofile_follow_cleanup BEFORE DELETE ON public.profilo_campi_impianti FOR EACH ROW EXECUTE FUNCTION private.cleanup_subprofile_follow('campi-impianti-sportivi');

-- TRIGGER: public.profilo_creator subprofile_follow_cleanup
CREATE TRIGGER subprofile_follow_cleanup BEFORE DELETE ON public.profilo_creator FOR EACH ROW EXECUTE FUNCTION private.cleanup_subprofile_follow('creators');

-- TRIGGER: public.profilo_giocatore subprofile_follow_cleanup
CREATE TRIGGER subprofile_follow_cleanup BEFORE DELETE ON public.profilo_giocatore FOR EACH ROW EXECUTE FUNCTION private.cleanup_subprofile_follow('giocatore');

-- TRIGGER: public.profilo_servizi_consulenze subprofile_follow_cleanup
CREATE TRIGGER subprofile_follow_cleanup BEFORE DELETE ON public.profilo_servizi_consulenze FOR EACH ROW EXECUTE FUNCTION private.cleanup_subprofile_follow('servizi-consulenze');

-- TRIGGER: public.profilo_squadra subprofile_follow_cleanup
CREATE TRIGGER subprofile_follow_cleanup BEFORE DELETE ON public.profilo_squadra FOR EACH ROW EXECUTE FUNCTION private.cleanup_subprofile_follow('squadra');

-- TRIGGER: public.profilo_staff_sportivo subprofile_follow_cleanup
CREATE TRIGGER subprofile_follow_cleanup BEFORE DELETE ON public.profilo_staff_sportivo FOR EACH ROW EXECUTE FUNCTION private.cleanup_subprofile_follow('staff-sportivo');

-- TRIGGER: public.profilo_torneo_evento subprofile_follow_cleanup
CREATE TRIGGER subprofile_follow_cleanup BEFORE DELETE ON public.profilo_torneo_evento FOR EACH ROW EXECUTE FUNCTION private.cleanup_subprofile_follow('torneo-evento');

-- TRIGGER: public.profilo_squadra sync_current_team_dependents
CREATE TRIGGER sync_current_team_dependents BEFORE DELETE OR UPDATE OF nome_societa, nominativo_anonimo, categoria_attuale, torneo_attuale_nome, nascosto ON public.profilo_squadra FOR EACH ROW EXECUTE FUNCTION private.sync_current_team_dependents_v1();

-- TRIGGER: public.profilo_torneo_evento sync_current_tournament_dependents
CREATE TRIGGER sync_current_tournament_dependents BEFORE DELETE OR UPDATE OF nome_organizzazione, nascosto ON public.profilo_torneo_evento FOR EACH ROW EXECUTE FUNCTION private.sync_current_team_dependents_v1();

-- TRIGGER: public.profilo_arbitro sync_type_moderation
CREATE TRIGGER sync_type_moderation AFTER INSERT OR DELETE OR UPDATE ON public.profilo_arbitro FOR EACH ROW EXECUTE FUNCTION private.sync_profile_type_state_v1('arbitro');

-- TRIGGER: public.profilo_campi_impianti sync_type_moderation
CREATE TRIGGER sync_type_moderation AFTER INSERT OR DELETE OR UPDATE ON public.profilo_campi_impianti FOR EACH ROW EXECUTE FUNCTION private.sync_profile_type_state_v1('campi-impianti-sportivi');

-- TRIGGER: public.profilo_creator sync_type_moderation
CREATE TRIGGER sync_type_moderation AFTER INSERT OR DELETE OR UPDATE ON public.profilo_creator FOR EACH ROW EXECUTE FUNCTION private.sync_profile_type_state_v1('creators');

-- TRIGGER: public.profilo_giocatore sync_type_moderation
CREATE TRIGGER sync_type_moderation AFTER INSERT OR DELETE OR UPDATE ON public.profilo_giocatore FOR EACH ROW EXECUTE FUNCTION private.sync_profile_type_state_v1('giocatore');

-- TRIGGER: public.profilo_servizi_consulenze sync_type_moderation
CREATE TRIGGER sync_type_moderation AFTER INSERT OR DELETE OR UPDATE ON public.profilo_servizi_consulenze FOR EACH ROW EXECUTE FUNCTION private.sync_profile_type_state_v1('servizi-consulenze');

-- TRIGGER: public.profilo_squadra sync_type_moderation
CREATE TRIGGER sync_type_moderation AFTER INSERT OR DELETE OR UPDATE ON public.profilo_squadra FOR EACH ROW EXECUTE FUNCTION private.sync_profile_type_state_v1('squadra');

-- TRIGGER: public.profilo_staff_sportivo sync_type_moderation
CREATE TRIGGER sync_type_moderation AFTER INSERT OR DELETE OR UPDATE ON public.profilo_staff_sportivo FOR EACH ROW EXECUTE FUNCTION private.sync_profile_type_state_v1('staff-sportivo');

-- TRIGGER: public.profilo_torneo_evento sync_type_moderation
CREATE TRIGGER sync_type_moderation AFTER INSERT OR DELETE OR UPDATE ON public.profilo_torneo_evento FOR EACH ROW EXECUTE FUNCTION private.sync_profile_type_state_v1('torneo-evento');

-- TRIGGER: public.annuncio track_announcement_whatsapp_origin_v1
CREATE TRIGGER track_announcement_whatsapp_origin_v1 AFTER INSERT ON public.annuncio FOR EACH ROW EXECUTE FUNCTION private.track_announcement_whatsapp_origin_v1();

-- TRIGGER: public.annuncio zz_guard_admin_announcement_visibility_v1
CREATE TRIGGER zz_guard_admin_announcement_visibility_v1 BEFORE INSERT OR UPDATE ON public.annuncio FOR EACH ROW EXECUTE FUNCTION private.guard_admin_announcement_visibility_v1();

-- TRIGGER: public.annuncio zz_guard_announcement_trash_v1
CREATE TRIGGER zz_guard_announcement_trash_v1 BEFORE INSERT OR DELETE OR UPDATE ON public.annuncio FOR EACH ROW EXECUTE FUNCTION private.guard_announcement_trash_v1();

-- TRIGGER: public.annuncio zzz_stamp_profile_hold
CREATE TRIGGER zzz_stamp_profile_hold BEFORE INSERT OR UPDATE ON public.annuncio FOR EACH ROW EXECUTE FUNCTION private.stamp_announcement_profile_hold_v1();

-- FK CONSTRAINT: private.admin_creation_submission_v1 admin_creation_submission_v1_publication_uuid_fkey
ALTER TABLE ONLY private.admin_creation_submission_v1
    ADD CONSTRAINT admin_creation_submission_v1_publication_uuid_fkey FOREIGN KEY (publication_uuid) REFERENCES private.regional_publication(id);

-- FK CONSTRAINT: private.admin_creation_submission_v1 admin_creation_submission_v1_source_channel_id_fkey
ALTER TABLE ONLY private.admin_creation_submission_v1
    ADD CONSTRAINT admin_creation_submission_v1_source_channel_id_fkey FOREIGN KEY (source_channel_id) REFERENCES private.distribution_channel_v1(id);

-- FK CONSTRAINT: private.announcement_activity announcement_activity_announcement_id_fkey
ALTER TABLE ONLY private.announcement_activity
    ADD CONSTRAINT announcement_activity_announcement_id_fkey FOREIGN KEY (announcement_id) REFERENCES public.annuncio(uuid) ON DELETE CASCADE;

-- FK CONSTRAINT: private.announcement_submission announcement_submission_announcement_id_fkey
ALTER TABLE ONLY private.announcement_submission
    ADD CONSTRAINT announcement_submission_announcement_id_fkey FOREIGN KEY (announcement_id) REFERENCES public.annuncio(uuid) ON DELETE SET NULL;

-- FK CONSTRAINT: private.announcement_submission announcement_submission_utente_id_fkey
ALTER TABLE ONLY private.announcement_submission
    ADD CONSTRAINT announcement_submission_utente_id_fkey FOREIGN KEY (utente_id) REFERENCES public.utente(utente_uuid) ON DELETE CASCADE;

-- FK CONSTRAINT: private.announcement_whatsapp_v1 announcement_whatsapp_v1_announcement_id_fkey
ALTER TABLE ONLY private.announcement_whatsapp_v1
    ADD CONSTRAINT announcement_whatsapp_v1_announcement_id_fkey FOREIGN KEY (announcement_id) REFERENCES public.annuncio(uuid) ON DELETE CASCADE;

-- FK CONSTRAINT: private.annunci_notificati annunci_notificati_annuncio_fkey
ALTER TABLE ONLY private.annunci_notificati
    ADD CONSTRAINT annunci_notificati_annuncio_fkey FOREIGN KEY (annuncio) REFERENCES public.annuncio(uuid) ON DELETE CASCADE;

-- FK CONSTRAINT: private.distribution_record_v1 distribution_record_v1_announcement_id_fkey
ALTER TABLE ONLY private.distribution_record_v1
    ADD CONSTRAINT distribution_record_v1_announcement_id_fkey FOREIGN KEY (announcement_id) REFERENCES public.annuncio(uuid) ON DELETE SET NULL;

-- FK CONSTRAINT: private.distribution_record_v1 distribution_record_v1_channel_id_fkey
ALTER TABLE ONLY private.distribution_record_v1
    ADD CONSTRAINT distribution_record_v1_channel_id_fkey FOREIGN KEY (channel_id) REFERENCES private.distribution_channel_v1(id);

-- FK CONSTRAINT: private.distribution_revision_v1 distribution_revision_v1_record_id_fkey
ALTER TABLE ONLY private.distribution_revision_v1
    ADD CONSTRAINT distribution_revision_v1_record_id_fkey FOREIGN KEY (record_id) REFERENCES private.distribution_record_v1(id);

-- FK CONSTRAINT: private.follow_daily_usage follow_daily_usage_sender_fkey
ALTER TABLE ONLY private.follow_daily_usage
    ADD CONSTRAINT follow_daily_usage_sender_fkey FOREIGN KEY (sender) REFERENCES public.utente(utente_uuid) ON DELETE CASCADE;

-- FK CONSTRAINT: private.manifestazioni_interesse manifestazioni_interesse_uuid_annuncio_fkey
ALTER TABLE ONLY private.manifestazioni_interesse
    ADD CONSTRAINT manifestazioni_interesse_uuid_annuncio_fkey FOREIGN KEY (uuid_annuncio) REFERENCES public.annuncio(uuid) ON DELETE CASCADE;

-- FK CONSTRAINT: private.manifestazioni_interesse manifestazioni_interesse_uuid_profilo_destinatario_fkey
ALTER TABLE ONLY private.manifestazioni_interesse
    ADD CONSTRAINT manifestazioni_interesse_uuid_profilo_destinatario_fkey FOREIGN KEY (uuid_profilo_destinatario) REFERENCES public.profilo(uuid) ON DELETE CASCADE;

-- FK CONSTRAINT: private.manifestazioni_interesse manifestazioni_interesse_uuid_profilo_mittente_fkey
ALTER TABLE ONLY private.manifestazioni_interesse
    ADD CONSTRAINT manifestazioni_interesse_uuid_profilo_mittente_fkey FOREIGN KEY (uuid_profilo_mittente) REFERENCES public.profilo(uuid) ON DELETE CASCADE;

-- FK CONSTRAINT: private.manifestazioni_interesse manifestazioni_interesse_uuid_utente_destinatario_fkey
ALTER TABLE ONLY private.manifestazioni_interesse
    ADD CONSTRAINT manifestazioni_interesse_uuid_utente_destinatario_fkey FOREIGN KEY (uuid_utente_destinatario) REFERENCES public.utente(utente_uuid) ON DELETE CASCADE;

-- FK CONSTRAINT: private.manifestazioni_interesse manifestazioni_interesse_uuid_utente_mittente_fkey
ALTER TABLE ONLY private.manifestazioni_interesse
    ADD CONSTRAINT manifestazioni_interesse_uuid_utente_mittente_fkey FOREIGN KEY (uuid_utente_mittente) REFERENCES public.utente(utente_uuid) ON DELETE CASCADE;

-- FK CONSTRAINT: private.notifiche notifiche_destinatario_fkey
ALTER TABLE ONLY private.notifiche
    ADD CONSTRAINT notifiche_destinatario_fkey FOREIGN KEY (destinatario) REFERENCES public.utente(utente_uuid) ON DELETE CASCADE;

-- FK CONSTRAINT: private.notifiche notifiche_interesse_id_fkey
ALTER TABLE ONLY private.notifiche
    ADD CONSTRAINT notifiche_interesse_id_fkey FOREIGN KEY (interesse_id) REFERENCES private.manifestazioni_interesse(id) ON DELETE SET NULL;

-- FK CONSTRAINT: private.profile_activity profile_activity_profile_id_fkey
ALTER TABLE ONLY private.profile_activity
    ADD CONSTRAINT profile_activity_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profilo(uuid) ON DELETE CASCADE;

-- FK CONSTRAINT: private.regional_publication_item regional_publication_item_publication_id_fkey
ALTER TABLE ONLY private.regional_publication_item
    ADD CONSTRAINT regional_publication_item_publication_id_fkey FOREIGN KEY (publication_id) REFERENCES private.regional_publication(id) ON DELETE CASCADE;

-- FK CONSTRAINT: private.regional_publication regional_publication_owner_id_fkey
ALTER TABLE ONLY private.regional_publication
    ADD CONSTRAINT regional_publication_owner_id_fkey FOREIGN KEY (owner_id) REFERENCES public.utente(utente_uuid) ON DELETE SET NULL;

-- FK CONSTRAINT: private.segnalazioni segnalazioni_uuid_annuncio_fkey
ALTER TABLE ONLY private.segnalazioni
    ADD CONSTRAINT segnalazioni_uuid_annuncio_fkey FOREIGN KEY (uuid_annuncio) REFERENCES public.annuncio(uuid) ON DELETE CASCADE;

-- FK CONSTRAINT: private.segnalazioni segnalazioni_uuid_profilo_fkey
ALTER TABLE ONLY private.segnalazioni
    ADD CONSTRAINT segnalazioni_uuid_profilo_fkey FOREIGN KEY (uuid_profilo) REFERENCES public.profilo(uuid) ON DELETE CASCADE;

-- FK CONSTRAINT: private.segnalazioni segnalazioni_uuid_utente_segnalatore_fkey
ALTER TABLE ONLY private.segnalazioni
    ADD CONSTRAINT segnalazioni_uuid_utente_segnalatore_fkey FOREIGN KEY (uuid_utente_segnalatore) REFERENCES public.utente(utente_uuid) ON DELETE SET NULL;

-- FK CONSTRAINT: public.annuncio_arbitro annuncio_arbitro_uuid_annuncio_fkey
ALTER TABLE ONLY public.annuncio_arbitro
    ADD CONSTRAINT annuncio_arbitro_uuid_annuncio_fkey FOREIGN KEY (uuid_annuncio) REFERENCES public.annuncio(uuid) ON UPDATE CASCADE ON DELETE CASCADE;

-- FK CONSTRAINT: public.annuncio annuncio_autore_annuncio_fkey
ALTER TABLE ONLY public.annuncio
    ADD CONSTRAINT annuncio_autore_annuncio_fkey FOREIGN KEY (autore_annuncio) REFERENCES public.profilo(uuid) ON UPDATE CASCADE ON DELETE CASCADE;

-- FK CONSTRAINT: public.annuncio_campo_impianto annuncio_campo_impianto_uuid_annuncio_fkey
ALTER TABLE ONLY public.annuncio_campo_impianto
    ADD CONSTRAINT annuncio_campo_impianto_uuid_annuncio_fkey FOREIGN KEY (uuid_annuncio) REFERENCES public.annuncio(uuid) ON UPDATE CASCADE ON DELETE CASCADE;

-- FK CONSTRAINT: public.annuncio annuncio_creato_da_fkey
ALTER TABLE ONLY public.annuncio
    ADD CONSTRAINT annuncio_creato_da_fkey FOREIGN KEY (creato_da) REFERENCES public.utente(utente_uuid) ON UPDATE CASCADE ON DELETE SET NULL;

-- FK CONSTRAINT: public.annuncio_creator annuncio_creator_uuid_annuncio_fkey
ALTER TABLE ONLY public.annuncio_creator
    ADD CONSTRAINT annuncio_creator_uuid_annuncio_fkey FOREIGN KEY (uuid_annuncio) REFERENCES public.annuncio(uuid) ON UPDATE CASCADE ON DELETE CASCADE;

-- FK CONSTRAINT: public.annuncio_generico annuncio_generico_uuid_annuncio_fkey
ALTER TABLE ONLY public.annuncio_generico
    ADD CONSTRAINT annuncio_generico_uuid_annuncio_fkey FOREIGN KEY (uuid_annuncio) REFERENCES public.annuncio(uuid) ON UPDATE CASCADE ON DELETE CASCADE;

-- FK CONSTRAINT: public.annuncio_giocatore annuncio_giocatore_uuid_annuncio_fkey
ALTER TABLE ONLY public.annuncio_giocatore
    ADD CONSTRAINT annuncio_giocatore_uuid_annuncio_fkey FOREIGN KEY (uuid_annuncio) REFERENCES public.annuncio(uuid) ON UPDATE CASCADE ON DELETE CASCADE;

-- FK CONSTRAINT: public.annuncio annuncio_gruppo_pubblicazione_fkey
ALTER TABLE ONLY public.annuncio
    ADD CONSTRAINT annuncio_gruppo_pubblicazione_fkey FOREIGN KEY (gruppo_pubblicazione) REFERENCES private.regional_publication(id);

-- FK CONSTRAINT: public.annuncio_salvato annuncio_salvato_uuid_annuncio_fkey
ALTER TABLE ONLY public.annuncio_salvato
    ADD CONSTRAINT annuncio_salvato_uuid_annuncio_fkey FOREIGN KEY (uuid_annuncio) REFERENCES public.annuncio(uuid) ON DELETE CASCADE;

-- FK CONSTRAINT: public.annuncio_salvato annuncio_salvato_uuid_utente_fkey
ALTER TABLE ONLY public.annuncio_salvato
    ADD CONSTRAINT annuncio_salvato_uuid_utente_fkey FOREIGN KEY (uuid_utente) REFERENCES public.utente(utente_uuid) ON DELETE CASCADE;

-- FK CONSTRAINT: public.annuncio_servizi_consulenze annuncio_servizi_consulenze_uuid_annuncio_fkey
ALTER TABLE ONLY public.annuncio_servizi_consulenze
    ADD CONSTRAINT annuncio_servizi_consulenze_uuid_annuncio_fkey FOREIGN KEY (uuid_annuncio) REFERENCES public.annuncio(uuid) ON UPDATE CASCADE ON DELETE CASCADE;

-- FK CONSTRAINT: public.annuncio_squadra_cerca_giocatore annuncio_squadra_cerca_giocatore_uuid_annuncio_fkey
ALTER TABLE ONLY public.annuncio_squadra_cerca_giocatore
    ADD CONSTRAINT annuncio_squadra_cerca_giocatore_uuid_annuncio_fkey FOREIGN KEY (uuid_annuncio) REFERENCES public.annuncio(uuid) ON UPDATE CASCADE ON DELETE CASCADE;

-- FK CONSTRAINT: public.annuncio_squadra_cerca_partita annuncio_squadra_cerca_partita_uuid_annuncio_fkey
ALTER TABLE ONLY public.annuncio_squadra_cerca_partita
    ADD CONSTRAINT annuncio_squadra_cerca_partita_uuid_annuncio_fkey FOREIGN KEY (uuid_annuncio) REFERENCES public.annuncio(uuid) ON UPDATE CASCADE ON DELETE CASCADE;

-- FK CONSTRAINT: public.annuncio_squadra_cerca_sponsor annuncio_squadra_cerca_sponsor_uuid_annuncio_fkey
ALTER TABLE ONLY public.annuncio_squadra_cerca_sponsor
    ADD CONSTRAINT annuncio_squadra_cerca_sponsor_uuid_annuncio_fkey FOREIGN KEY (uuid_annuncio) REFERENCES public.annuncio(uuid) ON UPDATE CASCADE ON DELETE CASCADE;

-- FK CONSTRAINT: public.annuncio_squadra_cerca_staff annuncio_squadra_cerca_staff_uuid_annuncio_fkey
ALTER TABLE ONLY public.annuncio_squadra_cerca_staff
    ADD CONSTRAINT annuncio_squadra_cerca_staff_uuid_annuncio_fkey FOREIGN KEY (uuid_annuncio) REFERENCES public.annuncio(uuid) ON UPDATE CASCADE ON DELETE CASCADE;

-- FK CONSTRAINT: public.annuncio_staff_sportivo annuncio_staff_sportivo_uuid_annuncio_fkey
ALTER TABLE ONLY public.annuncio_staff_sportivo
    ADD CONSTRAINT annuncio_staff_sportivo_uuid_annuncio_fkey FOREIGN KEY (uuid_annuncio) REFERENCES public.annuncio(uuid) ON UPDATE CASCADE ON DELETE CASCADE;

-- FK CONSTRAINT: public.annuncio_torneo_evento annuncio_torneo_evento_uuid_annuncio_fkey
ALTER TABLE ONLY public.annuncio_torneo_evento
    ADD CONSTRAINT annuncio_torneo_evento_uuid_annuncio_fkey FOREIGN KEY (uuid_annuncio) REFERENCES public.annuncio(uuid) ON UPDATE CASCADE ON DELETE CASCADE;

-- FK CONSTRAINT: public.annuncio annuncio_ultima_modifica_da_fkey
ALTER TABLE ONLY public.annuncio
    ADD CONSTRAINT annuncio_ultima_modifica_da_fkey FOREIGN KEY (ultima_modifica_da) REFERENCES public.utente(utente_uuid) ON UPDATE CASCADE ON DELETE SET NULL;

-- FK CONSTRAINT: public.contatto_annuncio contatto_annuncio_uuid_annuncio_fkey
ALTER TABLE ONLY public.contatto_annuncio
    ADD CONSTRAINT contatto_annuncio_uuid_annuncio_fkey FOREIGN KEY (uuid_annuncio) REFERENCES public.annuncio(uuid) ON DELETE CASCADE;

-- FK CONSTRAINT: public.invito invito_uuid_invitante_fkey
ALTER TABLE ONLY public.invito
    ADD CONSTRAINT invito_uuid_invitante_fkey FOREIGN KEY (uuid_invitante) REFERENCES public.utente(utente_uuid) ON DELETE CASCADE;

-- FK CONSTRAINT: public.invito invito_uuid_invitato_fkey
ALTER TABLE ONLY public.invito
    ADD CONSTRAINT invito_uuid_invitato_fkey FOREIGN KEY (uuid_invitato) REFERENCES public.utente(utente_uuid) ON DELETE CASCADE;

-- FK CONSTRAINT: public.link_social_annuncio link_social_annuncio_uuid_annuncio_fkey
ALTER TABLE ONLY public.link_social_annuncio
    ADD CONSTRAINT link_social_annuncio_uuid_annuncio_fkey FOREIGN KEY (uuid_annuncio) REFERENCES public.annuncio(uuid) ON UPDATE CASCADE ON DELETE CASCADE;

-- FK CONSTRAINT: public.link_social_profilo link_social_uuid_profilo_fkey
ALTER TABLE ONLY public.link_social_profilo
    ADD CONSTRAINT link_social_uuid_profilo_fkey FOREIGN KEY (uuid_profilo) REFERENCES public.profilo(uuid) ON UPDATE CASCADE ON DELETE CASCADE;

-- FK CONSTRAINT: public.localita_annuncio localita_annuncio_uuid_annuncio_fkey
ALTER TABLE ONLY public.localita_annuncio
    ADD CONSTRAINT localita_annuncio_uuid_annuncio_fkey FOREIGN KEY (uuid_annuncio) REFERENCES public.annuncio(uuid) ON UPDATE CASCADE ON DELETE CASCADE;

-- FK CONSTRAINT: public.localita_profilo localita_profilo_uuid_profilo_fkey
ALTER TABLE ONLY public.localita_profilo
    ADD CONSTRAINT localita_profilo_uuid_profilo_fkey FOREIGN KEY (uuid_profilo) REFERENCES public.profilo(uuid) ON UPDATE CASCADE ON DELETE CASCADE;

-- FK CONSTRAINT: public.media_annuncio media_annuncio_uuid_annuncio_fkey
ALTER TABLE ONLY public.media_annuncio
    ADD CONSTRAINT media_annuncio_uuid_annuncio_fkey FOREIGN KEY (uuid_annuncio) REFERENCES public.annuncio(uuid) ON UPDATE CASCADE ON DELETE CASCADE;

-- FK CONSTRAINT: public.media_profilo media_profilo_uuid_profilo_fkey
ALTER TABLE ONLY public.media_profilo
    ADD CONSTRAINT media_profilo_uuid_profilo_fkey FOREIGN KEY (uuid_profilo) REFERENCES public.profilo(uuid) ON UPDATE CASCADE ON DELETE CASCADE;

-- FK CONSTRAINT: public.profile_type_state profile_type_state_profile_id_fkey
ALTER TABLE ONLY public.profile_type_state
    ADD CONSTRAINT profile_type_state_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profilo(uuid) ON DELETE CASCADE;

-- FK CONSTRAINT: public.profilo_arbitro profilo_arbitro_sport_principale_fkey
ALTER TABLE ONLY public.profilo_arbitro
    ADD CONSTRAINT profilo_arbitro_sport_principale_fkey FOREIGN KEY (sport_principale) REFERENCES public.sport(nome) ON UPDATE CASCADE ON DELETE SET NULL;

-- FK CONSTRAINT: public.profilo_arbitro profilo_arbitro_uuid_profilo_fkey
ALTER TABLE ONLY public.profilo_arbitro
    ADD CONSTRAINT profilo_arbitro_uuid_profilo_fkey FOREIGN KEY (uuid_profilo) REFERENCES public.profilo(uuid) ON UPDATE CASCADE ON DELETE CASCADE;

-- FK CONSTRAINT: public.profilo_campi_impianti profilo_campi_impianti_sport_principale_fkey
ALTER TABLE ONLY public.profilo_campi_impianti
    ADD CONSTRAINT profilo_campi_impianti_sport_principale_fkey FOREIGN KEY (sport_principale) REFERENCES public.sport(nome) ON UPDATE CASCADE ON DELETE SET NULL;

-- FK CONSTRAINT: public.profilo_campi_impianti profilo_campi_impianti_uuid_profilo_fkey
ALTER TABLE ONLY public.profilo_campi_impianti
    ADD CONSTRAINT profilo_campi_impianti_uuid_profilo_fkey FOREIGN KEY (uuid_profilo) REFERENCES public.profilo(uuid) ON UPDATE CASCADE ON DELETE CASCADE;

-- FK CONSTRAINT: public.profilo profilo_creato_da_fkey
ALTER TABLE ONLY public.profilo
    ADD CONSTRAINT profilo_creato_da_fkey FOREIGN KEY (creato_da) REFERENCES public.utente(utente_uuid) ON UPDATE CASCADE ON DELETE SET NULL;

-- FK CONSTRAINT: public.profilo_creator profilo_creators_sport_principale_fkey
ALTER TABLE ONLY public.profilo_creator
    ADD CONSTRAINT profilo_creators_sport_principale_fkey FOREIGN KEY (sport_principale) REFERENCES public.sport(nome) ON UPDATE CASCADE ON DELETE SET NULL;

-- FK CONSTRAINT: public.profilo_creator profilo_creators_uuid_profilo_fkey
ALTER TABLE ONLY public.profilo_creator
    ADD CONSTRAINT profilo_creators_uuid_profilo_fkey FOREIGN KEY (uuid_profilo) REFERENCES public.profilo(uuid) ON UPDATE CASCADE ON DELETE CASCADE;

-- FK CONSTRAINT: public.profilo_follow profilo_follow_uuid_profilo_follower_fkey
ALTER TABLE ONLY public.profilo_follow
    ADD CONSTRAINT profilo_follow_uuid_profilo_follower_fkey FOREIGN KEY (uuid_profilo_follower) REFERENCES public.profilo(uuid) ON DELETE CASCADE;

-- FK CONSTRAINT: public.profilo_follow profilo_follow_uuid_profilo_seguito_fkey
ALTER TABLE ONLY public.profilo_follow
    ADD CONSTRAINT profilo_follow_uuid_profilo_seguito_fkey FOREIGN KEY (uuid_profilo_seguito) REFERENCES public.profilo(uuid) ON DELETE CASCADE;

-- FK CONSTRAINT: public.profilo_giocatore profilo_giocatore_sport_principale_fkey
ALTER TABLE ONLY public.profilo_giocatore
    ADD CONSTRAINT profilo_giocatore_sport_principale_fkey FOREIGN KEY (sport_principale) REFERENCES public.sport(nome) ON UPDATE CASCADE ON DELETE SET NULL;

-- FK CONSTRAINT: public.profilo_giocatore profilo_giocatore_squadra_attuale_id_fkey
ALTER TABLE ONLY public.profilo_giocatore
    ADD CONSTRAINT profilo_giocatore_squadra_attuale_id_fkey FOREIGN KEY (squadra_attuale_id) REFERENCES public.profilo_squadra(id) ON DELETE SET NULL;

-- FK CONSTRAINT: public.profilo_giocatore profilo_giocatore_uuid_profilo_fkey
ALTER TABLE ONLY public.profilo_giocatore
    ADD CONSTRAINT profilo_giocatore_uuid_profilo_fkey FOREIGN KEY (uuid_profilo) REFERENCES public.profilo(uuid) ON UPDATE CASCADE ON DELETE CASCADE;

-- FK CONSTRAINT: public.profilo_servizi_consulenze profilo_servizi_consulenze_sport_principale_fkey
ALTER TABLE ONLY public.profilo_servizi_consulenze
    ADD CONSTRAINT profilo_servizi_consulenze_sport_principale_fkey FOREIGN KEY (sport_principale) REFERENCES public.sport(nome) ON UPDATE CASCADE ON DELETE SET NULL;

-- FK CONSTRAINT: public.profilo_servizi_consulenze profilo_servizi_consulenze_uuid_profilo_fkey
ALTER TABLE ONLY public.profilo_servizi_consulenze
    ADD CONSTRAINT profilo_servizi_consulenze_uuid_profilo_fkey FOREIGN KEY (uuid_profilo) REFERENCES public.profilo(uuid) ON UPDATE CASCADE ON DELETE CASCADE;

-- FK CONSTRAINT: public.profilo_squadra profilo_squadra_sport_principale_fkey
ALTER TABLE ONLY public.profilo_squadra
    ADD CONSTRAINT profilo_squadra_sport_principale_fkey FOREIGN KEY (sport_principale) REFERENCES public.sport(nome) ON UPDATE CASCADE ON DELETE SET NULL;

-- FK CONSTRAINT: public.profilo_squadra profilo_squadra_torneo_attuale_id_fkey
ALTER TABLE ONLY public.profilo_squadra
    ADD CONSTRAINT profilo_squadra_torneo_attuale_id_fkey FOREIGN KEY (torneo_attuale_id) REFERENCES public.profilo_torneo_evento(id) ON DELETE SET NULL;

-- FK CONSTRAINT: public.profilo_squadra profilo_squadra_uuid_profilo_fkey
ALTER TABLE ONLY public.profilo_squadra
    ADD CONSTRAINT profilo_squadra_uuid_profilo_fkey FOREIGN KEY (uuid_profilo) REFERENCES public.profilo(uuid) ON UPDATE CASCADE ON DELETE CASCADE;

-- FK CONSTRAINT: public.profilo_staff_sportivo profilo_staff_sportivo_sport_principale_fkey
ALTER TABLE ONLY public.profilo_staff_sportivo
    ADD CONSTRAINT profilo_staff_sportivo_sport_principale_fkey FOREIGN KEY (sport_principale) REFERENCES public.sport(nome) ON UPDATE CASCADE ON DELETE SET NULL;

-- FK CONSTRAINT: public.profilo_staff_sportivo profilo_staff_sportivo_uuid_profilo_fkey
ALTER TABLE ONLY public.profilo_staff_sportivo
    ADD CONSTRAINT profilo_staff_sportivo_uuid_profilo_fkey FOREIGN KEY (uuid_profilo) REFERENCES public.profilo(uuid) ON UPDATE CASCADE ON DELETE CASCADE;

-- FK CONSTRAINT: public.profilo_torneo_evento profilo_torneo_evento_sport_principale_fkey
ALTER TABLE ONLY public.profilo_torneo_evento
    ADD CONSTRAINT profilo_torneo_evento_sport_principale_fkey FOREIGN KEY (sport_principale) REFERENCES public.sport(nome) ON UPDATE CASCADE ON DELETE SET NULL;

-- FK CONSTRAINT: public.profilo_torneo_evento profilo_torneo_evento_uuid_profilo_fkey
ALTER TABLE ONLY public.profilo_torneo_evento
    ADD CONSTRAINT profilo_torneo_evento_uuid_profilo_fkey FOREIGN KEY (uuid_profilo) REFERENCES public.profilo(uuid) ON UPDATE CASCADE ON DELETE CASCADE;

-- FK CONSTRAINT: public.profilo profilo_ultima_modifica_da_fkey
ALTER TABLE ONLY public.profilo
    ADD CONSTRAINT profilo_ultima_modifica_da_fkey FOREIGN KEY (ultima_modifica_da) REFERENCES public.utente(utente_uuid) ON UPDATE CASCADE ON DELETE SET NULL;

-- FK CONSTRAINT: public.profilo profilo_uuid_utente_fkey
ALTER TABLE ONLY public.profilo
    ADD CONSTRAINT profilo_uuid_utente_fkey FOREIGN KEY (uuid_utente) REFERENCES public.utente(utente_uuid) ON UPDATE CASCADE ON DELETE SET NULL;

-- FK CONSTRAINT: public.restricted_profile_access restricted_profile_access_profile_id_fkey
ALTER TABLE ONLY public.restricted_profile_access
    ADD CONSTRAINT restricted_profile_access_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES public.profilo(uuid) ON DELETE CASCADE;

-- FK CONSTRAINT: public.sport sport_creato_da_fkey
ALTER TABLE ONLY public.sport
    ADD CONSTRAINT sport_creato_da_fkey FOREIGN KEY (creato_da) REFERENCES public.utente(utente_uuid) ON UPDATE CASCADE ON DELETE SET NULL;

-- FK CONSTRAINT: public.sport sport_ultima_modifica_da_fkey
ALTER TABLE ONLY public.sport
    ADD CONSTRAINT sport_ultima_modifica_da_fkey FOREIGN KEY (ultima_modifica_da) REFERENCES public.utente(utente_uuid) ON UPDATE CASCADE ON DELETE SET NULL;

-- FK CONSTRAINT: public.utente utente_auth_user_uuid_fkey
ALTER TABLE ONLY public.utente
    ADD CONSTRAINT utente_auth_user_uuid_fkey FOREIGN KEY (auth_user_uuid) REFERENCES auth.users(id) ON DELETE CASCADE;

-- ROW SECURITY: private.admin_audit_event_v1
ALTER TABLE private.admin_audit_event_v1 ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: private.admin_creation_submission_v1
ALTER TABLE private.admin_creation_submission_v1 ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: private.admin_session_policy_v1
ALTER TABLE private.admin_session_policy_v1 ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: private.admin_trash_release_v1
ALTER TABLE private.admin_trash_release_v1 ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: private.announcement_activity
ALTER TABLE private.announcement_activity ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: private.announcement_submission
ALTER TABLE private.announcement_submission ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: private.announcement_whatsapp_v1
ALTER TABLE private.announcement_whatsapp_v1 ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: private.annunci_notificati
ALTER TABLE private.annunci_notificati ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: private.distribution_channel_v1
ALTER TABLE private.distribution_channel_v1 ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: private.distribution_receipt_v1
ALTER TABLE private.distribution_receipt_v1 ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: private.distribution_record_v1
ALTER TABLE private.distribution_record_v1 ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: private.distribution_revision_v1
ALTER TABLE private.distribution_revision_v1 ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: private.follow_daily_usage
ALTER TABLE private.follow_daily_usage ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: private.follow_legacy_archive
ALTER TABLE private.follow_legacy_archive ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: private.manifestazioni_interesse
ALTER TABLE private.manifestazioni_interesse ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: private.notifiche
ALTER TABLE private.notifiche ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: private.profile_activity
ALTER TABLE private.profile_activity ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: private.publish_email_otp_request
ALTER TABLE private.publish_email_otp_request ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: private.regional_publication
ALTER TABLE private.regional_publication ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: private.regional_publication_backup
ALTER TABLE private.regional_publication_backup ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: private.regional_publication_context
ALTER TABLE private.regional_publication_context ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: private.regional_publication_item
ALTER TABLE private.regional_publication_item ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: private.regional_publication_release
ALTER TABLE private.regional_publication_release ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: private.registration_intent
ALTER TABLE private.registration_intent ENABLE ROW LEVEL SECURITY;

-- POLICY: private.registration_intent registration_intent_deny_client_access
CREATE POLICY registration_intent_deny_client_access ON private.registration_intent AS RESTRICTIVE TO authenticated, anon USING (false) WITH CHECK (false);

-- ROW SECURITY: private.segnalazioni
ALTER TABLE private.segnalazioni ENABLE ROW LEVEL SECURITY;

-- POLICY: public.annuncio announcement_profile_hold_read
CREATE POLICY announcement_profile_hold_read ON public.annuncio AS RESTRICTIVE FOR SELECT TO authenticated, anon USING (((NOT profile_admin_hidden) OR private.profile_owned_by_current_user_v1(autore_annuncio, creato_da)));

-- ROW SECURITY: public.annuncio
ALTER TABLE public.annuncio ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: public.annuncio_arbitro
ALTER TABLE public.annuncio_arbitro ENABLE ROW LEVEL SECURITY;

-- POLICY: public.annuncio_arbitro annuncio_arbitro_select_owned
CREATE POLICY annuncio_arbitro_select_owned ON public.annuncio_arbitro FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.annuncio
  WHERE (annuncio.uuid = annuncio_arbitro.uuid_annuncio))));

-- ROW SECURITY: public.annuncio_campo_impianto
ALTER TABLE public.annuncio_campo_impianto ENABLE ROW LEVEL SECURITY;

-- POLICY: public.annuncio_campo_impianto annuncio_campo_impianto_select_owned
CREATE POLICY annuncio_campo_impianto_select_owned ON public.annuncio_campo_impianto FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.annuncio
  WHERE (annuncio.uuid = annuncio_campo_impianto.uuid_annuncio))));

-- ROW SECURITY: public.annuncio_creator
ALTER TABLE public.annuncio_creator ENABLE ROW LEVEL SECURITY;

-- POLICY: public.annuncio_creator annuncio_creator_select_owned
CREATE POLICY annuncio_creator_select_owned ON public.annuncio_creator FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.annuncio
  WHERE (annuncio.uuid = annuncio_creator.uuid_annuncio))));

-- POLICY: public.annuncio annuncio_delete_owned
CREATE POLICY annuncio_delete_owned ON public.annuncio FOR DELETE TO authenticated USING (((EXISTS ( SELECT 1
   FROM public.utente owned_user
  WHERE ((owned_user.utente_uuid = annuncio.creato_da) AND (owned_user.auth_user_uuid = ( SELECT auth.uid() AS uid))))) OR (EXISTS ( SELECT 1
   FROM (public.profilo owned_profile
     JOIN public.utente owned_user ON ((owned_user.utente_uuid = owned_profile.uuid_utente)))
  WHERE ((owned_profile.uuid = annuncio.autore_annuncio) AND (owned_user.auth_user_uuid = ( SELECT auth.uid() AS uid)))))));

-- ROW SECURITY: public.annuncio_generico
ALTER TABLE public.annuncio_generico ENABLE ROW LEVEL SECURITY;

-- POLICY: public.annuncio_generico annuncio_generico_select_owned
CREATE POLICY annuncio_generico_select_owned ON public.annuncio_generico FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.annuncio
  WHERE (annuncio.uuid = annuncio_generico.uuid_annuncio))));

-- ROW SECURITY: public.annuncio_giocatore
ALTER TABLE public.annuncio_giocatore ENABLE ROW LEVEL SECURITY;

-- POLICY: public.annuncio_giocatore annuncio_giocatore_select_owned
CREATE POLICY annuncio_giocatore_select_owned ON public.annuncio_giocatore FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.annuncio
  WHERE (annuncio.uuid = annuncio_giocatore.uuid_annuncio))));

-- POLICY: public.annuncio annuncio_not_trashed_v1
CREATE POLICY annuncio_not_trashed_v1 ON public.annuncio AS RESTRICTIVE TO authenticated, anon USING ((eliminato_il IS NULL)) WITH CHECK ((eliminato_il IS NULL));

-- ROW SECURITY: public.annuncio_salvato
ALTER TABLE public.annuncio_salvato ENABLE ROW LEVEL SECURITY;

-- POLICY: public.annuncio_salvato annuncio_salvato_select_owned
CREATE POLICY annuncio_salvato_select_owned ON public.annuncio_salvato FOR SELECT TO authenticated USING ((uuid_utente IN ( SELECT u.utente_uuid
   FROM public.utente u
  WHERE ((u.auth_user_uuid = ( SELECT auth.uid() AS uid)) AND (u.registrato_il IS NOT NULL)))));

-- POLICY: public.annuncio annuncio_select_owned
CREATE POLICY annuncio_select_owned ON public.annuncio FOR SELECT TO authenticated USING (((EXISTS ( SELECT 1
   FROM public.utente owned_user
  WHERE ((owned_user.utente_uuid = annuncio.creato_da) AND (owned_user.auth_user_uuid = ( SELECT auth.uid() AS uid))))) OR (EXISTS ( SELECT 1
   FROM (public.profilo owned_profile
     JOIN public.utente owned_user ON ((owned_user.utente_uuid = owned_profile.uuid_utente)))
  WHERE ((owned_profile.uuid = annuncio.autore_annuncio) AND (owned_user.auth_user_uuid = ( SELECT auth.uid() AS uid)))))));

-- ROW SECURITY: public.annuncio_servizi_consulenze
ALTER TABLE public.annuncio_servizi_consulenze ENABLE ROW LEVEL SECURITY;

-- POLICY: public.annuncio_servizi_consulenze annuncio_servizi_consulenze_select_owned
CREATE POLICY annuncio_servizi_consulenze_select_owned ON public.annuncio_servizi_consulenze FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.annuncio
  WHERE (annuncio.uuid = annuncio_servizi_consulenze.uuid_annuncio))));

-- ROW SECURITY: public.annuncio_squadra_cerca_giocatore
ALTER TABLE public.annuncio_squadra_cerca_giocatore ENABLE ROW LEVEL SECURITY;

-- POLICY: public.annuncio_squadra_cerca_giocatore annuncio_squadra_cerca_giocatore_select_owned
CREATE POLICY annuncio_squadra_cerca_giocatore_select_owned ON public.annuncio_squadra_cerca_giocatore FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.annuncio
  WHERE (annuncio.uuid = annuncio_squadra_cerca_giocatore.uuid_annuncio))));

-- ROW SECURITY: public.annuncio_squadra_cerca_partita
ALTER TABLE public.annuncio_squadra_cerca_partita ENABLE ROW LEVEL SECURITY;

-- POLICY: public.annuncio_squadra_cerca_partita annuncio_squadra_cerca_partita_select_owned
CREATE POLICY annuncio_squadra_cerca_partita_select_owned ON public.annuncio_squadra_cerca_partita FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.annuncio
  WHERE (annuncio.uuid = annuncio_squadra_cerca_partita.uuid_annuncio))));

-- ROW SECURITY: public.annuncio_squadra_cerca_sponsor
ALTER TABLE public.annuncio_squadra_cerca_sponsor ENABLE ROW LEVEL SECURITY;

-- POLICY: public.annuncio_squadra_cerca_sponsor annuncio_squadra_cerca_sponsor_select_owned
CREATE POLICY annuncio_squadra_cerca_sponsor_select_owned ON public.annuncio_squadra_cerca_sponsor FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.annuncio
  WHERE (annuncio.uuid = annuncio_squadra_cerca_sponsor.uuid_annuncio))));

-- ROW SECURITY: public.annuncio_squadra_cerca_staff
ALTER TABLE public.annuncio_squadra_cerca_staff ENABLE ROW LEVEL SECURITY;

-- POLICY: public.annuncio_squadra_cerca_staff annuncio_squadra_cerca_staff_select_owned
CREATE POLICY annuncio_squadra_cerca_staff_select_owned ON public.annuncio_squadra_cerca_staff FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.annuncio
  WHERE (annuncio.uuid = annuncio_squadra_cerca_staff.uuid_annuncio))));

-- ROW SECURITY: public.annuncio_staff_sportivo
ALTER TABLE public.annuncio_staff_sportivo ENABLE ROW LEVEL SECURITY;

-- POLICY: public.annuncio_staff_sportivo annuncio_staff_sportivo_select_owned
CREATE POLICY annuncio_staff_sportivo_select_owned ON public.annuncio_staff_sportivo FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.annuncio
  WHERE (annuncio.uuid = annuncio_staff_sportivo.uuid_annuncio))));

-- ROW SECURITY: public.annuncio_torneo_evento
ALTER TABLE public.annuncio_torneo_evento ENABLE ROW LEVEL SECURITY;

-- POLICY: public.annuncio_torneo_evento annuncio_torneo_evento_select_owned
CREATE POLICY annuncio_torneo_evento_select_owned ON public.annuncio_torneo_evento FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.annuncio
  WHERE (annuncio.uuid = annuncio_torneo_evento.uuid_annuncio))));

-- POLICY: public.annuncio annuncio_update_owned
CREATE POLICY annuncio_update_owned ON public.annuncio FOR UPDATE TO authenticated USING (((EXISTS ( SELECT 1
   FROM public.utente owned_user
  WHERE ((owned_user.utente_uuid = annuncio.creato_da) AND (owned_user.auth_user_uuid = ( SELECT auth.uid() AS uid))))) OR (EXISTS ( SELECT 1
   FROM (public.profilo owned_profile
     JOIN public.utente owned_user ON ((owned_user.utente_uuid = owned_profile.uuid_utente)))
  WHERE ((owned_profile.uuid = annuncio.autore_annuncio) AND (owned_user.auth_user_uuid = ( SELECT auth.uid() AS uid))))))) WITH CHECK (((EXISTS ( SELECT 1
   FROM public.utente owned_user
  WHERE ((owned_user.utente_uuid = annuncio.creato_da) AND (owned_user.auth_user_uuid = ( SELECT auth.uid() AS uid))))) OR (EXISTS ( SELECT 1
   FROM (public.profilo owned_profile
     JOIN public.utente owned_user ON ((owned_user.utente_uuid = owned_profile.uuid_utente)))
  WHERE ((owned_profile.uuid = annuncio.autore_annuncio) AND (owned_user.auth_user_uuid = ( SELECT auth.uid() AS uid)))))));

-- ROW SECURITY: public.contatto_annuncio
ALTER TABLE public.contatto_annuncio ENABLE ROW LEVEL SECURITY;

-- POLICY: public.contatto_annuncio contatto_annuncio_select_owned
CREATE POLICY contatto_annuncio_select_owned ON public.contatto_annuncio FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM (public.annuncio owned_announcement
     JOIN public.utente announcement_owner ON ((announcement_owner.utente_uuid = owned_announcement.creato_da)))
  WHERE ((owned_announcement.uuid = contatto_annuncio.uuid_annuncio) AND (announcement_owner.auth_user_uuid = ( SELECT auth.uid() AS uid))))));

-- ROW SECURITY: public.invito
ALTER TABLE public.invito ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: public.link_social_annuncio
ALTER TABLE public.link_social_annuncio ENABLE ROW LEVEL SECURITY;

-- POLICY: public.link_social_annuncio link_social_annuncio_select_owned
CREATE POLICY link_social_annuncio_select_owned ON public.link_social_annuncio FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.annuncio
  WHERE (annuncio.uuid = link_social_annuncio.uuid_annuncio))));

-- ROW SECURITY: public.link_social_profilo
ALTER TABLE public.link_social_profilo ENABLE ROW LEVEL SECURITY;

-- POLICY: public.link_social_profilo link_social_profilo_select_own
CREATE POLICY link_social_profilo_select_own ON public.link_social_profilo FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM (public.profilo owned_profile
     JOIN public.utente owned_user ON ((owned_user.utente_uuid = owned_profile.uuid_utente)))
  WHERE ((owned_profile.uuid = link_social_profilo.uuid_profilo) AND (owned_user.auth_user_uuid = ( SELECT auth.uid() AS uid))))));

-- ROW SECURITY: public.localita_annuncio
ALTER TABLE public.localita_annuncio ENABLE ROW LEVEL SECURITY;

-- POLICY: public.localita_annuncio localita_annuncio_select_owned
CREATE POLICY localita_annuncio_select_owned ON public.localita_annuncio FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.annuncio
  WHERE (annuncio.uuid = localita_annuncio.uuid_annuncio))));

-- ROW SECURITY: public.localita_profilo
ALTER TABLE public.localita_profilo ENABLE ROW LEVEL SECURITY;

-- POLICY: public.localita_profilo localita_profilo_select_own
CREATE POLICY localita_profilo_select_own ON public.localita_profilo FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM (public.profilo owned_profile
     JOIN public.utente owned_user ON ((owned_user.utente_uuid = owned_profile.uuid_utente)))
  WHERE ((owned_profile.uuid = localita_profilo.uuid_profilo) AND (owned_user.auth_user_uuid = ( SELECT auth.uid() AS uid))))));

-- ROW SECURITY: public.media_annuncio
ALTER TABLE public.media_annuncio ENABLE ROW LEVEL SECURITY;

-- POLICY: public.media_annuncio media_annuncio_select_owned
CREATE POLICY media_annuncio_select_owned ON public.media_annuncio FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.annuncio
  WHERE (annuncio.uuid = media_annuncio.uuid_annuncio))));

-- ROW SECURITY: public.media_profilo
ALTER TABLE public.media_profilo ENABLE ROW LEVEL SECURITY;

-- POLICY: public.media_profilo media_profilo_select_own
CREATE POLICY media_profilo_select_own ON public.media_profilo FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM (public.profilo owned_profile
     JOIN public.utente owned_user ON ((owned_user.utente_uuid = owned_profile.uuid_utente)))
  WHERE ((owned_profile.uuid = media_profilo.uuid_profilo) AND (owned_user.auth_user_uuid = ( SELECT auth.uid() AS uid))))));

-- POLICY: public.annuncio_arbitro not_trashed_v1
CREATE POLICY not_trashed_v1 ON public.annuncio_arbitro AS RESTRICTIVE TO authenticated, anon USING ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = annuncio_arbitro.uuid_annuncio) AND (a.eliminato_il IS NULL))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = annuncio_arbitro.uuid_annuncio) AND (a.eliminato_il IS NULL)))));

-- POLICY: public.annuncio_campo_impianto not_trashed_v1
CREATE POLICY not_trashed_v1 ON public.annuncio_campo_impianto AS RESTRICTIVE TO authenticated, anon USING ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = annuncio_campo_impianto.uuid_annuncio) AND (a.eliminato_il IS NULL))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = annuncio_campo_impianto.uuid_annuncio) AND (a.eliminato_il IS NULL)))));

-- POLICY: public.annuncio_creator not_trashed_v1
CREATE POLICY not_trashed_v1 ON public.annuncio_creator AS RESTRICTIVE TO authenticated, anon USING ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = annuncio_creator.uuid_annuncio) AND (a.eliminato_il IS NULL))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = annuncio_creator.uuid_annuncio) AND (a.eliminato_il IS NULL)))));

-- POLICY: public.annuncio_generico not_trashed_v1
CREATE POLICY not_trashed_v1 ON public.annuncio_generico AS RESTRICTIVE TO authenticated, anon USING ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = annuncio_generico.uuid_annuncio) AND (a.eliminato_il IS NULL))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = annuncio_generico.uuid_annuncio) AND (a.eliminato_il IS NULL)))));

-- POLICY: public.annuncio_giocatore not_trashed_v1
CREATE POLICY not_trashed_v1 ON public.annuncio_giocatore AS RESTRICTIVE TO authenticated, anon USING ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = annuncio_giocatore.uuid_annuncio) AND (a.eliminato_il IS NULL))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = annuncio_giocatore.uuid_annuncio) AND (a.eliminato_il IS NULL)))));

-- POLICY: public.annuncio_servizi_consulenze not_trashed_v1
CREATE POLICY not_trashed_v1 ON public.annuncio_servizi_consulenze AS RESTRICTIVE TO authenticated, anon USING ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = annuncio_servizi_consulenze.uuid_annuncio) AND (a.eliminato_il IS NULL))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = annuncio_servizi_consulenze.uuid_annuncio) AND (a.eliminato_il IS NULL)))));

-- POLICY: public.annuncio_squadra_cerca_giocatore not_trashed_v1
CREATE POLICY not_trashed_v1 ON public.annuncio_squadra_cerca_giocatore AS RESTRICTIVE TO authenticated, anon USING ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = annuncio_squadra_cerca_giocatore.uuid_annuncio) AND (a.eliminato_il IS NULL))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = annuncio_squadra_cerca_giocatore.uuid_annuncio) AND (a.eliminato_il IS NULL)))));

-- POLICY: public.annuncio_squadra_cerca_partita not_trashed_v1
CREATE POLICY not_trashed_v1 ON public.annuncio_squadra_cerca_partita AS RESTRICTIVE TO authenticated, anon USING ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = annuncio_squadra_cerca_partita.uuid_annuncio) AND (a.eliminato_il IS NULL))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = annuncio_squadra_cerca_partita.uuid_annuncio) AND (a.eliminato_il IS NULL)))));

-- POLICY: public.annuncio_squadra_cerca_sponsor not_trashed_v1
CREATE POLICY not_trashed_v1 ON public.annuncio_squadra_cerca_sponsor AS RESTRICTIVE TO authenticated, anon USING ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = annuncio_squadra_cerca_sponsor.uuid_annuncio) AND (a.eliminato_il IS NULL))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = annuncio_squadra_cerca_sponsor.uuid_annuncio) AND (a.eliminato_il IS NULL)))));

-- POLICY: public.annuncio_squadra_cerca_staff not_trashed_v1
CREATE POLICY not_trashed_v1 ON public.annuncio_squadra_cerca_staff AS RESTRICTIVE TO authenticated, anon USING ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = annuncio_squadra_cerca_staff.uuid_annuncio) AND (a.eliminato_il IS NULL))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = annuncio_squadra_cerca_staff.uuid_annuncio) AND (a.eliminato_il IS NULL)))));

-- POLICY: public.annuncio_staff_sportivo not_trashed_v1
CREATE POLICY not_trashed_v1 ON public.annuncio_staff_sportivo AS RESTRICTIVE TO authenticated, anon USING ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = annuncio_staff_sportivo.uuid_annuncio) AND (a.eliminato_il IS NULL))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = annuncio_staff_sportivo.uuid_annuncio) AND (a.eliminato_il IS NULL)))));

-- POLICY: public.annuncio_torneo_evento not_trashed_v1
CREATE POLICY not_trashed_v1 ON public.annuncio_torneo_evento AS RESTRICTIVE TO authenticated, anon USING ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = annuncio_torneo_evento.uuid_annuncio) AND (a.eliminato_il IS NULL))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = annuncio_torneo_evento.uuid_annuncio) AND (a.eliminato_il IS NULL)))));

-- POLICY: public.contatto_annuncio not_trashed_v1
CREATE POLICY not_trashed_v1 ON public.contatto_annuncio AS RESTRICTIVE TO authenticated, anon USING ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = contatto_annuncio.uuid_annuncio) AND (a.eliminato_il IS NULL))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = contatto_annuncio.uuid_annuncio) AND (a.eliminato_il IS NULL)))));

-- POLICY: public.link_social_annuncio not_trashed_v1
CREATE POLICY not_trashed_v1 ON public.link_social_annuncio AS RESTRICTIVE TO authenticated, anon USING ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = link_social_annuncio.uuid_annuncio) AND (a.eliminato_il IS NULL))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = link_social_annuncio.uuid_annuncio) AND (a.eliminato_il IS NULL)))));

-- POLICY: public.localita_annuncio not_trashed_v1
CREATE POLICY not_trashed_v1 ON public.localita_annuncio AS RESTRICTIVE TO authenticated, anon USING ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = localita_annuncio.uuid_annuncio) AND (a.eliminato_il IS NULL))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = localita_annuncio.uuid_annuncio) AND (a.eliminato_il IS NULL)))));

-- POLICY: public.media_annuncio not_trashed_v1
CREATE POLICY not_trashed_v1 ON public.media_annuncio AS RESTRICTIVE TO authenticated, anon USING ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = media_annuncio.uuid_annuncio) AND (a.eliminato_il IS NULL))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM public.annuncio a
  WHERE ((a.uuid = media_annuncio.uuid_annuncio) AND (a.eliminato_il IS NULL)))));

-- POLICY: public.profilo_arbitro profile_admin_hold_read
CREATE POLICY profile_admin_hold_read ON public.profilo_arbitro AS RESTRICTIVE FOR SELECT TO authenticated, anon USING (((NOT private.profile_is_admin_hidden_v1(uuid_profilo, 'arbitro'::text)) OR private.profile_owned_by_current_user_v1(uuid_profilo)));

-- POLICY: public.profilo_campi_impianti profile_admin_hold_read
CREATE POLICY profile_admin_hold_read ON public.profilo_campi_impianti AS RESTRICTIVE FOR SELECT TO authenticated, anon USING (((NOT private.profile_is_admin_hidden_v1(uuid_profilo, 'campi-impianti-sportivi'::text)) OR private.profile_owned_by_current_user_v1(uuid_profilo)));

-- POLICY: public.profilo_creator profile_admin_hold_read
CREATE POLICY profile_admin_hold_read ON public.profilo_creator AS RESTRICTIVE FOR SELECT TO authenticated, anon USING (((NOT private.profile_is_admin_hidden_v1(uuid_profilo, 'creators'::text)) OR private.profile_owned_by_current_user_v1(uuid_profilo)));

-- POLICY: public.profilo_giocatore profile_admin_hold_read
CREATE POLICY profile_admin_hold_read ON public.profilo_giocatore AS RESTRICTIVE FOR SELECT TO authenticated, anon USING (((NOT private.profile_is_admin_hidden_v1(uuid_profilo, 'giocatore'::text)) OR private.profile_owned_by_current_user_v1(uuid_profilo)));

-- POLICY: public.profilo_servizi_consulenze profile_admin_hold_read
CREATE POLICY profile_admin_hold_read ON public.profilo_servizi_consulenze AS RESTRICTIVE FOR SELECT TO authenticated, anon USING (((NOT private.profile_is_admin_hidden_v1(uuid_profilo, 'servizi-consulenze'::text)) OR private.profile_owned_by_current_user_v1(uuid_profilo)));

-- POLICY: public.profilo_squadra profile_admin_hold_read
CREATE POLICY profile_admin_hold_read ON public.profilo_squadra AS RESTRICTIVE FOR SELECT TO authenticated, anon USING (((NOT private.profile_is_admin_hidden_v1(uuid_profilo, 'squadra'::text)) OR private.profile_owned_by_current_user_v1(uuid_profilo)));

-- POLICY: public.profilo_staff_sportivo profile_admin_hold_read
CREATE POLICY profile_admin_hold_read ON public.profilo_staff_sportivo AS RESTRICTIVE FOR SELECT TO authenticated, anon USING (((NOT private.profile_is_admin_hidden_v1(uuid_profilo, 'staff-sportivo'::text)) OR private.profile_owned_by_current_user_v1(uuid_profilo)));

-- POLICY: public.profilo_torneo_evento profile_admin_hold_read
CREATE POLICY profile_admin_hold_read ON public.profilo_torneo_evento AS RESTRICTIVE FOR SELECT TO authenticated, anon USING (((NOT private.profile_is_admin_hidden_v1(uuid_profilo, 'torneo-evento'::text)) OR private.profile_owned_by_current_user_v1(uuid_profilo)));

-- ROW SECURITY: public.profile_type_state
ALTER TABLE public.profile_type_state ENABLE ROW LEVEL SECURITY;

-- POLICY: public.profile_type_state profile_type_state_owner_read
CREATE POLICY profile_type_state_owner_read ON public.profile_type_state FOR SELECT TO authenticated USING (private.profile_owned_by_current_user_v1(profile_id));

-- ROW SECURITY: public.profilo
ALTER TABLE public.profilo ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: public.profilo_arbitro
ALTER TABLE public.profilo_arbitro ENABLE ROW LEVEL SECURITY;

-- POLICY: public.profilo_arbitro profilo_arbitro_select_own
CREATE POLICY profilo_arbitro_select_own ON public.profilo_arbitro FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM (public.profilo owned_profile
     JOIN public.utente owned_user ON ((owned_user.utente_uuid = owned_profile.uuid_utente)))
  WHERE ((owned_profile.uuid = profilo_arbitro.uuid_profilo) AND (owned_user.auth_user_uuid = ( SELECT auth.uid() AS uid))))));

-- ROW SECURITY: public.profilo_campi_impianti
ALTER TABLE public.profilo_campi_impianti ENABLE ROW LEVEL SECURITY;

-- POLICY: public.profilo_campi_impianti profilo_campi_impianti_select_own
CREATE POLICY profilo_campi_impianti_select_own ON public.profilo_campi_impianti FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM (public.profilo owned_profile
     JOIN public.utente owned_user ON ((owned_user.utente_uuid = owned_profile.uuid_utente)))
  WHERE ((owned_profile.uuid = profilo_campi_impianti.uuid_profilo) AND (owned_user.auth_user_uuid = ( SELECT auth.uid() AS uid))))));

-- ROW SECURITY: public.profilo_creator
ALTER TABLE public.profilo_creator ENABLE ROW LEVEL SECURITY;

-- POLICY: public.profilo_creator profilo_creator_select_own
CREATE POLICY profilo_creator_select_own ON public.profilo_creator FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM (public.profilo owned_profile
     JOIN public.utente owned_user ON ((owned_user.utente_uuid = owned_profile.uuid_utente)))
  WHERE ((owned_profile.uuid = profilo_creator.uuid_profilo) AND (owned_user.auth_user_uuid = ( SELECT auth.uid() AS uid))))));

-- ROW SECURITY: public.profilo_follow
ALTER TABLE public.profilo_follow ENABLE ROW LEVEL SECURITY;

-- POLICY: public.profilo_follow profilo_follow_select_participant
CREATE POLICY profilo_follow_select_participant ON public.profilo_follow FOR SELECT TO authenticated USING (((uuid_profilo_follower IN ( SELECT p.uuid
   FROM (public.profilo p
     JOIN public.utente u ON ((u.utente_uuid = p.uuid_utente)))
  WHERE ((u.auth_user_uuid = ( SELECT auth.uid() AS uid)) AND (u.registrato_il IS NOT NULL)))) OR (uuid_profilo_seguito IN ( SELECT p.uuid
   FROM (public.profilo p
     JOIN public.utente u ON ((u.utente_uuid = p.uuid_utente)))
  WHERE ((u.auth_user_uuid = ( SELECT auth.uid() AS uid)) AND (u.registrato_il IS NOT NULL))))));

-- ROW SECURITY: public.profilo_giocatore
ALTER TABLE public.profilo_giocatore ENABLE ROW LEVEL SECURITY;

-- POLICY: public.profilo_giocatore profilo_giocatore_select_own
CREATE POLICY profilo_giocatore_select_own ON public.profilo_giocatore FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM (public.profilo owned_profile
     JOIN public.utente owned_user ON ((owned_user.utente_uuid = owned_profile.uuid_utente)))
  WHERE ((owned_profile.uuid = profilo_giocatore.uuid_profilo) AND (owned_user.auth_user_uuid = ( SELECT auth.uid() AS uid))))));

-- POLICY: public.profilo profilo_select_own
CREATE POLICY profilo_select_own ON public.profilo FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM public.utente owned_user
  WHERE ((owned_user.utente_uuid = profilo.uuid_utente) AND (owned_user.auth_user_uuid = ( SELECT auth.uid() AS uid))))));

-- ROW SECURITY: public.profilo_servizi_consulenze
ALTER TABLE public.profilo_servizi_consulenze ENABLE ROW LEVEL SECURITY;

-- POLICY: public.profilo_servizi_consulenze profilo_servizi_consulenze_select_own
CREATE POLICY profilo_servizi_consulenze_select_own ON public.profilo_servizi_consulenze FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM (public.profilo owned_profile
     JOIN public.utente owned_user ON ((owned_user.utente_uuid = owned_profile.uuid_utente)))
  WHERE ((owned_profile.uuid = profilo_servizi_consulenze.uuid_profilo) AND (owned_user.auth_user_uuid = ( SELECT auth.uid() AS uid))))));

-- ROW SECURITY: public.profilo_squadra
ALTER TABLE public.profilo_squadra ENABLE ROW LEVEL SECURITY;

-- POLICY: public.profilo_squadra profilo_squadra_select_own
CREATE POLICY profilo_squadra_select_own ON public.profilo_squadra FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM (public.profilo owned_profile
     JOIN public.utente owned_user ON ((owned_user.utente_uuid = owned_profile.uuid_utente)))
  WHERE ((owned_profile.uuid = profilo_squadra.uuid_profilo) AND (owned_user.auth_user_uuid = ( SELECT auth.uid() AS uid))))));

-- ROW SECURITY: public.profilo_staff_sportivo
ALTER TABLE public.profilo_staff_sportivo ENABLE ROW LEVEL SECURITY;

-- POLICY: public.profilo_staff_sportivo profilo_staff_sportivo_select_own
CREATE POLICY profilo_staff_sportivo_select_own ON public.profilo_staff_sportivo FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM (public.profilo owned_profile
     JOIN public.utente owned_user ON ((owned_user.utente_uuid = owned_profile.uuid_utente)))
  WHERE ((owned_profile.uuid = profilo_staff_sportivo.uuid_profilo) AND (owned_user.auth_user_uuid = ( SELECT auth.uid() AS uid))))));

-- ROW SECURITY: public.profilo_torneo_evento
ALTER TABLE public.profilo_torneo_evento ENABLE ROW LEVEL SECURITY;

-- POLICY: public.profilo_torneo_evento profilo_torneo_evento_select_own
CREATE POLICY profilo_torneo_evento_select_own ON public.profilo_torneo_evento FOR SELECT TO authenticated USING ((EXISTS ( SELECT 1
   FROM (public.profilo owned_profile
     JOIN public.utente owned_user ON ((owned_user.utente_uuid = owned_profile.uuid_utente)))
  WHERE ((owned_profile.uuid = profilo_torneo_evento.uuid_profilo) AND (owned_user.auth_user_uuid = ( SELECT auth.uid() AS uid))))));

-- ROW SECURITY: public.restricted_profile_access
ALTER TABLE public.restricted_profile_access ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: public.sport
ALTER TABLE public.sport ENABLE ROW LEVEL SECURITY;

-- ROW SECURITY: public.utente
ALTER TABLE public.utente ENABLE ROW LEVEL SECURITY;

-- POLICY: public.utente utente_select_own
CREATE POLICY utente_select_own ON public.utente FOR SELECT TO authenticated USING ((auth_user_uuid = ( SELECT auth.uid() AS uid)));

-- ACL: -.SCHEMA private
GRANT USAGE ON SCHEMA private TO service_role;
GRANT USAGE ON SCHEMA private TO authenticated;

-- ACL: -.SCHEMA public
GRANT USAGE ON SCHEMA public TO postgres;
GRANT USAGE ON SCHEMA public TO anon;
GRANT USAGE ON SCHEMA public TO authenticated;
GRANT USAGE ON SCHEMA public TO service_role;

-- ACL: private.FUNCTION active_subprofile_instance_v1(p_profile uuid, p_type text)
REVOKE ALL ON FUNCTION private.active_subprofile_instance_v1(p_profile uuid, p_type text) FROM PUBLIC;
GRANT ALL ON FUNCTION private.active_subprofile_instance_v1(p_profile uuid, p_type text) TO service_role;

-- ACL: private.FUNCTION admin_announcement_author_v1(p_id uuid, p_type text)
REVOKE ALL ON FUNCTION private.admin_announcement_author_v1(p_id uuid, p_type text) FROM PUBLIC;

-- ACL: private.FUNCTION admin_announcement_detail_spec_v1(p_type text)
REVOKE ALL ON FUNCTION private.admin_announcement_detail_spec_v1(p_type text) FROM PUBLIC;

-- ACL: private.FUNCTION admin_announcement_display_title_v1(p_type text, p_title text, p_detail jsonb)
REVOKE ALL ON FUNCTION private.admin_announcement_display_title_v1(p_type text, p_title text, p_detail jsonb) FROM PUBLIC;

-- ACL: private.FUNCTION admin_announcement_field_v1(p_value jsonb, p_kind text, p_name_field text)
REVOKE ALL ON FUNCTION private.admin_announcement_field_v1(p_value jsonb, p_kind text, p_name_field text) FROM PUBLIC;

-- ACL: private.FUNCTION admin_announcement_image_path_valid_v1(p_value text, p_mime text)
REVOKE ALL ON FUNCTION private.admin_announcement_image_path_valid_v1(p_value text, p_mime text) FROM PUBLIC;

-- ACL: private.FUNCTION admin_announcement_list_title_v1(p_id uuid, p_type text, p_title text)
REVOKE ALL ON FUNCTION private.admin_announcement_list_title_v1(p_id uuid, p_type text, p_title text) FROM PUBLIC;

-- ACL: private.FUNCTION admin_announcement_snapshot_v1(p_id uuid)
REVOKE ALL ON FUNCTION private.admin_announcement_snapshot_v1(p_id uuid) FROM PUBLIC;

-- ACL: private.FUNCTION admin_announcement_title_text_v1(p_value text, p_limit integer)
REVOKE ALL ON FUNCTION private.admin_announcement_title_text_v1(p_value text, p_limit integer) FROM PUBLIC;

-- ACL: private.FUNCTION admin_announcement_title_values_v1(p_values jsonb, p_kind text)
REVOKE ALL ON FUNCTION private.admin_announcement_title_values_v1(p_values jsonb, p_kind text) FROM PUBLIC;

-- ACL: private.FUNCTION admin_apply_anonymous_profile_v1(p_type text, p_id uuid, p_draft jsonb)
REVOKE ALL ON FUNCTION private.admin_apply_anonymous_profile_v1(p_type text, p_id uuid, p_draft jsonb) FROM PUBLIC;

-- ACL: private.FUNCTION admin_audit_payload_before_create_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb)
REVOKE ALL ON FUNCTION private.admin_audit_payload_before_create_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb) FROM PUBLIC;

-- ACL: private.FUNCTION admin_audit_payload_before_distribution_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb)
REVOKE ALL ON FUNCTION private.admin_audit_payload_before_distribution_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb) FROM PUBLIC;

-- ACL: private.FUNCTION admin_audit_payload_before_invites_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb)
REVOKE ALL ON FUNCTION private.admin_audit_payload_before_invites_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb) FROM PUBLIC;

-- ACL: private.FUNCTION admin_audit_payload_before_profiles_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb)
REVOKE ALL ON FUNCTION private.admin_audit_payload_before_profiles_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb) FROM PUBLIC;

-- ACL: private.FUNCTION admin_audit_payload_before_reports_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb)
REVOKE ALL ON FUNCTION private.admin_audit_payload_before_reports_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb) FROM PUBLIC;

-- ACL: private.FUNCTION admin_audit_payload_before_whatsapp_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb)
REVOKE ALL ON FUNCTION private.admin_audit_payload_before_whatsapp_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb) FROM PUBLIC;

-- ACL: private.FUNCTION admin_audit_payload_valid_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb)
REVOKE ALL ON FUNCTION private.admin_audit_payload_valid_v1(p_action text, p_outcome text, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb) FROM PUBLIC;

-- ACL: private.FUNCTION admin_audit_retention_cutoff_v1(p_reference timestamp with time zone)
REVOKE ALL ON FUNCTION private.admin_audit_retention_cutoff_v1(p_reference timestamp with time zone) FROM PUBLIC;

-- ACL: private.FUNCTION admin_author_profiles_v1(p_user uuid)
REVOKE ALL ON FUNCTION private.admin_author_profiles_v1(p_user uuid) FROM PUBLIC;

-- ACL: private.FUNCTION admin_community_query_v1(p_query jsonb, p_kind text)
REVOKE ALL ON FUNCTION private.admin_community_query_v1(p_query jsonb, p_kind text) FROM PUBLIC;

-- ACL: private.FUNCTION admin_consider_invitation_v1(p_id uuid, p_considered boolean, p_expected boolean)
REVOKE ALL ON FUNCTION private.admin_consider_invitation_v1(p_id uuid, p_considered boolean, p_expected boolean) FROM PUBLIC;
GRANT ALL ON FUNCTION private.admin_consider_invitation_v1(p_id uuid, p_considered boolean, p_expected boolean) TO authenticated;

-- ACL: private.FUNCTION admin_creation_origin_v1(p_id uuid)
REVOKE ALL ON FUNCTION private.admin_creation_origin_v1(p_id uuid) FROM PUBLIC;

-- ACL: private.FUNCTION admin_distribution_read_v1(p_op text, q jsonb)
REVOKE ALL ON FUNCTION private.admin_distribution_read_v1(p_op text, q jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.admin_distribution_read_v1(p_op text, q jsonb) TO authenticated;

-- ACL: private.FUNCTION admin_distribution_write_v1(p_op text, q jsonb)
REVOKE ALL ON FUNCTION private.admin_distribution_write_v1(p_op text, q jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.admin_distribution_write_v1(p_op text, q jsonb) TO authenticated;

-- ACL: private.FUNCTION admin_get_audit_event_bridge_v1(p_id uuid)
REVOKE ALL ON FUNCTION private.admin_get_audit_event_bridge_v1(p_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION private.admin_get_audit_event_bridge_v1(p_id uuid) TO authenticated;

-- ACL: private.FUNCTION admin_get_home_chart_bridge_v1(p_metric text)
REVOKE ALL ON FUNCTION private.admin_get_home_chart_bridge_v1(p_metric text) FROM PUBLIC;
GRANT ALL ON FUNCTION private.admin_get_home_chart_bridge_v1(p_metric text) TO authenticated;

-- ACL: private.FUNCTION admin_get_home_summary_bridge_v1()
REVOKE ALL ON FUNCTION private.admin_get_home_summary_bridge_v1() FROM PUBLIC;
GRANT ALL ON FUNCTION private.admin_get_home_summary_bridge_v1() TO authenticated;

-- ACL: private.FUNCTION admin_insert_announcement_detail_v1(p_table text, p_values jsonb)
REVOKE ALL ON FUNCTION private.admin_insert_announcement_detail_v1(p_table text, p_values jsonb) FROM PUBLIC;

-- ACL: private.FUNCTION admin_invitations_v1(p_query jsonb, p_id uuid)
REVOKE ALL ON FUNCTION private.admin_invitations_v1(p_query jsonb, p_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION private.admin_invitations_v1(p_query jsonb, p_id uuid) TO authenticated;

-- ACL: private.FUNCTION admin_list_audit_events_bridge_v1(p_query jsonb)
REVOKE ALL ON FUNCTION private.admin_list_audit_events_bridge_v1(p_query jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.admin_list_audit_events_bridge_v1(p_query jsonb) TO authenticated;

-- ACL: private.FUNCTION admin_moderate_profile_v1(p_id uuid, p_type text, p_operation text, p_version integer, p_reason text)
REVOKE ALL ON FUNCTION private.admin_moderate_profile_v1(p_id uuid, p_type text, p_operation text, p_version integer, p_reason text) FROM PUBLIC;
GRANT ALL ON FUNCTION private.admin_moderate_profile_v1(p_id uuid, p_type text, p_operation text, p_version integer, p_reason text) TO authenticated;

-- ACL: private.FUNCTION admin_moderation_capabilities_v1(p_snapshot jsonb, p_detail jsonb)
REVOKE ALL ON FUNCTION private.admin_moderation_capabilities_v1(p_snapshot jsonb, p_detail jsonb) FROM PUBLIC;

-- ACL: private.FUNCTION admin_people_query_v1(p_query jsonb, p_kind text)
REVOKE ALL ON FUNCTION private.admin_people_query_v1(p_query jsonb, p_kind text) FROM PUBLIC;

-- ACL: private.FUNCTION admin_people_read_v1(p_kind text, p_query jsonb, p_id uuid, p_type text)
REVOKE ALL ON FUNCTION private.admin_people_read_v1(p_kind text, p_query jsonb, p_id uuid, p_type text) FROM PUBLIC;
GRANT ALL ON FUNCTION private.admin_people_read_v1(p_kind text, p_query jsonb, p_id uuid, p_type text) TO authenticated;

-- ACL: private.FUNCTION admin_profile_item_v1(p_id uuid, p_type text, p_detail boolean)
REVOKE ALL ON FUNCTION private.admin_profile_item_v1(p_id uuid, p_type text, p_detail boolean) FROM PUBLIC;

-- ACL: private.FUNCTION admin_profile_metrics_v1(p_id uuid, p_type text)
REVOKE ALL ON FUNCTION private.admin_profile_metrics_v1(p_id uuid, p_type text) FROM PUBLIC;

-- ACL: private.FUNCTION admin_profile_rows_v1()
REVOKE ALL ON FUNCTION private.admin_profile_rows_v1() FROM PUBLIC;

-- ACL: private.FUNCTION admin_reports_v1(p_query jsonb, p_id uuid)
REVOKE ALL ON FUNCTION private.admin_reports_v1(p_query jsonb, p_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION private.admin_reports_v1(p_query jsonb, p_id uuid) TO authenticated;

-- ACL: private.FUNCTION admin_review_issues_v1(p_detail jsonb)
REVOKE ALL ON FUNCTION private.admin_review_issues_v1(p_detail jsonb) FROM PUBLIC;

-- ACL: private.FUNCTION admin_review_url_valid_v1(p_value text)
REVOKE ALL ON FUNCTION private.admin_review_url_valid_v1(p_value text) FROM PUBLIC;

-- ACL: private.FUNCTION admin_update_report_v1(p_id uuid, p_status text, p_note text, p_version integer)
REVOKE ALL ON FUNCTION private.admin_update_report_v1(p_id uuid, p_status text, p_note text, p_version integer) FROM PUBLIC;
GRANT ALL ON FUNCTION private.admin_update_report_v1(p_id uuid, p_status text, p_note text, p_version integer) TO authenticated;

-- ACL: private.FUNCTION admin_utf16_length_v1(p_value text)
REVOKE ALL ON FUNCTION private.admin_utf16_length_v1(p_value text) FROM PUBLIC;

-- ACL: private.FUNCTION announcement_content_snapshot(p_id uuid)
REVOKE ALL ON FUNCTION private.announcement_content_snapshot(p_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION private.announcement_content_snapshot(p_id uuid) TO service_role;

-- ACL: private.FUNCTION announcement_profile_type(p_type text)
REVOKE ALL ON FUNCTION private.announcement_profile_type(p_type text) FROM PUBLIC;
GRANT ALL ON FUNCTION private.announcement_profile_type(p_type text) TO service_role;

-- ACL: private.FUNCTION announcement_whatsapp_eligible_v1(p_id uuid)
REVOKE ALL ON FUNCTION private.announcement_whatsapp_eligible_v1(p_id uuid) FROM PUBLIC;

-- ACL: private.FUNCTION announcement_whatsapp_status_v1(p_id uuid)
REVOKE ALL ON FUNCTION private.announcement_whatsapp_status_v1(p_id uuid) FROM PUBLIC;

-- ACL: private.FUNCTION append_admin_audit_event_v1(p_actor_auth_user_uuid uuid, p_actor_utente_uuid uuid, p_action text, p_resource_type text, p_resource_uuid uuid, p_outcome text, p_correlation_uuid uuid, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb)
REVOKE ALL ON FUNCTION private.append_admin_audit_event_v1(p_actor_auth_user_uuid uuid, p_actor_utente_uuid uuid, p_action text, p_resource_type text, p_resource_uuid uuid, p_outcome text, p_correlation_uuid uuid, p_reason text, p_failure_code text, p_changes jsonb, p_details jsonb) FROM PUBLIC;

-- ACL: private.FUNCTION assert_not_admin_account_v1(p_auth_user_id uuid)
REVOKE ALL ON FUNCTION private.assert_not_admin_account_v1(p_auth_user_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION private.assert_not_admin_account_v1(p_auth_user_id uuid) TO service_role;

-- ACL: private.FUNCTION assert_professional_profile_regions_v1(p_profile_id uuid)
REVOKE ALL ON FUNCTION private.assert_professional_profile_regions_v1(p_profile_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION private.assert_professional_profile_regions_v1(p_profile_id uuid) TO service_role;

-- ACL: private.FUNCTION assert_regional_announcement()
REVOKE ALL ON FUNCTION private.assert_regional_announcement() FROM PUBLIC;

-- ACL: private.FUNCTION assert_required_subprofile_fields_v1(p_profile_id uuid, p_profile_type text)
REVOKE ALL ON FUNCTION private.assert_required_subprofile_fields_v1(p_profile_id uuid, p_profile_type text) FROM PUBLIC;
GRANT ALL ON FUNCTION private.assert_required_subprofile_fields_v1(p_profile_id uuid, p_profile_type text) TO service_role;

-- ACL: private.FUNCTION assert_restricted_profile_access_v1()
REVOKE ALL ON FUNCTION private.assert_restricted_profile_access_v1() FROM PUBLIC;

-- ACL: private.FUNCTION assert_updated_profile_fields_v1(p_profile_id uuid, p_profile_type text)
REVOKE ALL ON FUNCTION private.assert_updated_profile_fields_v1(p_profile_id uuid, p_profile_type text) FROM PUBLIC;
GRANT ALL ON FUNCTION private.assert_updated_profile_fields_v1(p_profile_id uuid, p_profile_type text) TO service_role;

-- ACL: private.FUNCTION auto_approve_new_announcement_until_v1()
REVOKE ALL ON FUNCTION private.auto_approve_new_announcement_until_v1() FROM PUBLIC;

-- ACL: private.FUNCTION clean_subprofile_instance_v1()
REVOKE ALL ON FUNCTION private.clean_subprofile_instance_v1() FROM PUBLIC;
GRANT ALL ON FUNCTION private.clean_subprofile_instance_v1() TO service_role;

-- ACL: private.FUNCTION cleanup_subprofile_follow()
REVOKE ALL ON FUNCTION private.cleanup_subprofile_follow() FROM PUBLIC;
GRANT ALL ON FUNCTION private.cleanup_subprofile_follow() TO service_role;

-- ACL: private.FUNCTION confirm_registration_invitation()
REVOKE ALL ON FUNCTION private.confirm_registration_invitation() FROM PUBLIC;

-- ACL: private.FUNCTION create_anonymous_publish_profile(p_profile_type text, p_draft jsonb, p_locations jsonb)
REVOKE ALL ON FUNCTION private.create_anonymous_publish_profile(p_profile_type text, p_draft jsonb, p_locations jsonb) FROM PUBLIC;

-- ACL: private.FUNCTION current_category_label_v1(p_category text, p_tournament text)
REVOKE ALL ON FUNCTION private.current_category_label_v1(p_category text, p_tournament text) FROM PUBLIC;
GRANT ALL ON FUNCTION private.current_category_label_v1(p_category text, p_tournament text) TO service_role;

-- ACL: private.FUNCTION delete_owned_subprofile_internal_v1(p_user_id uuid, p_profile_type text)
REVOKE ALL ON FUNCTION private.delete_owned_subprofile_internal_v1(p_user_id uuid, p_profile_type text) FROM PUBLIC;
GRANT ALL ON FUNCTION private.delete_owned_subprofile_internal_v1(p_user_id uuid, p_profile_type text) TO service_role;

-- ACL: private.FUNCTION detach_hidden_base_current_teams_v1()
REVOKE ALL ON FUNCTION private.detach_hidden_base_current_teams_v1() FROM PUBLIC;
GRANT ALL ON FUNCTION private.detach_hidden_base_current_teams_v1() TO service_role;

-- ACL: private.FUNCTION distribution_channel_item_v1(p_id uuid)
REVOKE ALL ON FUNCTION private.distribution_channel_item_v1(p_id uuid) FROM PUBLIC;

-- ACL: private.FUNCTION distribution_detail_v1(p_id uuid, p_channel uuid)
REVOKE ALL ON FUNCTION private.distribution_detail_v1(p_id uuid, p_channel uuid) FROM PUBLIC;

-- ACL: private.FUNCTION distribution_hash_v1(d jsonb)
REVOKE ALL ON FUNCTION private.distribution_hash_v1(d jsonb) FROM PUBLIC;

-- ACL: private.FUNCTION distribution_key_v1(p_id uuid)
REVOKE ALL ON FUNCTION private.distribution_key_v1(p_id uuid) FROM PUBLIC;

-- ACL: private.FUNCTION distribution_public_v1(p_id uuid)
REVOKE ALL ON FUNCTION private.distribution_public_v1(p_id uuid) FROM PUBLIC;

-- ACL: private.FUNCTION distribution_record_item_v1(p_id uuid)
REVOKE ALL ON FUNCTION private.distribution_record_item_v1(p_id uuid) FROM PUBLIC;

-- ACL: private.FUNCTION distribution_source_v1(p_id uuid, p_channel uuid)
REVOKE ALL ON FUNCTION private.distribution_source_v1(p_id uuid, p_channel uuid) FROM PUBLIC;

-- ACL: private.FUNCTION distribution_state_v1(p_id uuid, p_channel uuid, p_record uuid)
REVOKE ALL ON FUNCTION private.distribution_state_v1(p_id uuid, p_channel uuid, p_record uuid) FROM PUBLIC;

-- ACL: private.FUNCTION ensure_invitation_code(p_user_id uuid)
REVOKE ALL ON FUNCTION private.ensure_invitation_code(p_user_id uuid) FROM PUBLIC;

-- ACL: private.FUNCTION expire_priority_announcements_v1()
REVOKE ALL ON FUNCTION private.expire_priority_announcements_v1() FROM PUBLIC;

-- ACL: private.FUNCTION export_admin_announcements_v1(p_query jsonb, p_selection jsonb)
REVOKE ALL ON FUNCTION private.export_admin_announcements_v1(p_query jsonb, p_selection jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.export_admin_announcements_v1(p_query jsonb, p_selection jsonb) TO authenticated;

-- ACL: private.FUNCTION facility_step13_location_is_valid(p_profile_id uuid)
REVOKE ALL ON FUNCTION private.facility_step13_location_is_valid(p_profile_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION private.facility_step13_location_is_valid(p_profile_id uuid) TO service_role;

-- ACL: private.FUNCTION finalize_announcement_fields_v1(p_result jsonb, p_payload jsonb)
REVOKE ALL ON FUNCTION private.finalize_announcement_fields_v1(p_result jsonb, p_payload jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.finalize_announcement_fields_v1(p_result jsonb, p_payload jsonb) TO service_role;

-- ACL: private.FUNCTION finalize_current_team_fields_v1(p_result jsonb, p_payload jsonb)
REVOKE ALL ON FUNCTION private.finalize_current_team_fields_v1(p_result jsonb, p_payload jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.finalize_current_team_fields_v1(p_result jsonb, p_payload jsonb) TO service_role;

-- ACL: private.FUNCTION finalize_player_highlights_visibility_v1(p_result jsonb, p_payload jsonb)
REVOKE ALL ON FUNCTION private.finalize_player_highlights_visibility_v1(p_result jsonb, p_payload jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.finalize_player_highlights_visibility_v1(p_result jsonb, p_payload jsonb) TO service_role;

-- ACL: private.FUNCTION finalize_profile_name_anonymity_v1(p_result jsonb, p_payload jsonb)
REVOKE ALL ON FUNCTION private.finalize_profile_name_anonymity_v1(p_result jsonb, p_payload jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.finalize_profile_name_anonymity_v1(p_result jsonb, p_payload jsonb) TO service_role;

-- ACL: private.FUNCTION finalize_registration_current_teams_v1(p_user uuid, p_payload jsonb)
REVOKE ALL ON FUNCTION private.finalize_registration_current_teams_v1(p_user uuid, p_payload jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.finalize_registration_current_teams_v1(p_user uuid, p_payload jsonb) TO service_role;

-- ACL: private.FUNCTION finalize_updated_profile_fields_v1(p_result jsonb, p_payload jsonb)
REVOKE ALL ON FUNCTION private.finalize_updated_profile_fields_v1(p_result jsonb, p_payload jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.finalize_updated_profile_fields_v1(p_result jsonb, p_payload jsonb) TO service_role;

-- ACL: private.FUNCTION follow_default_type(p_id uuid)
REVOKE ALL ON FUNCTION private.follow_default_type(p_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION private.follow_default_type(p_id uuid) TO service_role;

-- ACL: private.FUNCTION get_admin_announcement_before_create_v1(p_id uuid)
REVOKE ALL ON FUNCTION private.get_admin_announcement_before_create_v1(p_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION private.get_admin_announcement_before_create_v1(p_id uuid) TO authenticated;

-- ACL: private.FUNCTION get_admin_announcement_before_whatsapp_v1(p_id uuid)
REVOKE ALL ON FUNCTION private.get_admin_announcement_before_whatsapp_v1(p_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION private.get_admin_announcement_before_whatsapp_v1(p_id uuid) TO authenticated;

-- ACL: private.FUNCTION get_admin_announcement_v1(p_id uuid)
REVOKE ALL ON FUNCTION private.get_admin_announcement_v1(p_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION private.get_admin_announcement_v1(p_id uuid) TO authenticated;

-- ACL: private.FUNCTION guard_admin_announcement_visibility_v1()
REVOKE ALL ON FUNCTION private.guard_admin_announcement_visibility_v1() FROM PUBLIC;

-- ACL: private.FUNCTION guard_announcement_trash_v1()
REVOKE ALL ON FUNCTION private.guard_announcement_trash_v1() FROM PUBLIC;

-- ACL: private.FUNCTION guard_professional_location_v1()
REVOKE ALL ON FUNCTION private.guard_professional_location_v1() FROM PUBLIC;
GRANT ALL ON FUNCTION private.guard_professional_location_v1() TO service_role;

-- ACL: private.FUNCTION guard_regional_announcement_identity()
REVOKE ALL ON FUNCTION private.guard_regional_announcement_identity() FROM PUBLIC;

-- ACL: private.FUNCTION handle_auth_user_created()
REVOKE ALL ON FUNCTION private.handle_auth_user_created() FROM PUBLIC;

-- ACL: private.FUNCTION handle_auth_user_email_updated()
REVOKE ALL ON FUNCTION private.handle_auth_user_email_updated() FROM PUBLIC;

-- ACL: private.FUNCTION interest_subprofile_id(p_profile_uuid uuid, p_type text)
REVOKE ALL ON FUNCTION private.interest_subprofile_id(p_profile_uuid uuid, p_type text) FROM PUBLIC;
GRANT ALL ON FUNCTION private.interest_subprofile_id(p_profile_uuid uuid, p_type text) TO service_role;

-- ACL: private.FUNCTION keep_invitation_code_stable()
REVOKE ALL ON FUNCTION private.keep_invitation_code_stable() FROM PUBLIC;

-- ACL: private.FUNCTION list_admin_announcements_before_create_v1(p_query jsonb)
REVOKE ALL ON FUNCTION private.list_admin_announcements_before_create_v1(p_query jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.list_admin_announcements_before_create_v1(p_query jsonb) TO authenticated;

-- ACL: private.FUNCTION list_admin_announcements_before_whatsapp_v1(p_query jsonb)
REVOKE ALL ON FUNCTION private.list_admin_announcements_before_whatsapp_v1(p_query jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.list_admin_announcements_before_whatsapp_v1(p_query jsonb) TO authenticated;

-- ACL: private.FUNCTION list_admin_announcements_v1(p_query jsonb)
REVOKE ALL ON FUNCTION private.list_admin_announcements_v1(p_query jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.list_admin_announcements_v1(p_query jsonb) TO authenticated;

-- ACL: private.FUNCTION lock_announcement_child_parent_v1()
REVOKE ALL ON FUNCTION private.lock_announcement_child_parent_v1() FROM PUBLIC;

-- ACL: private.FUNCTION lock_professional_regions_v1(p_profile_id uuid)
REVOKE ALL ON FUNCTION private.lock_professional_regions_v1(p_profile_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION private.lock_professional_regions_v1(p_profile_id uuid) TO service_role;

-- ACL: private.FUNCTION manage_priority_announcement_lifecycle_v1()
REVOKE ALL ON FUNCTION private.manage_priority_announcement_lifecycle_v1() FROM PUBLIC;

-- ACL: private.FUNCTION moderate_admin_announcement_v1(p_id uuid, p_operation text, p_fingerprint text, p_reason text)
REVOKE ALL ON FUNCTION private.moderate_admin_announcement_v1(p_id uuid, p_operation text, p_fingerprint text, p_reason text) FROM PUBLIC;
GRANT ALL ON FUNCTION private.moderate_admin_announcement_v1(p_id uuid, p_operation text, p_fingerprint text, p_reason text) TO authenticated;

-- ACL: private.FUNCTION notification_display_ref(p_ref jsonb, p_owner_target boolean)
REVOKE ALL ON FUNCTION private.notification_display_ref(p_ref jsonb, p_owner_target boolean) FROM PUBLIC;
GRANT ALL ON FUNCTION private.notification_display_ref(p_ref jsonb, p_owner_target boolean) TO service_role;

-- ACL: private.FUNCTION notification_profile_ref(p_id uuid, p_type text)
REVOKE ALL ON FUNCTION private.notification_profile_ref(p_id uuid, p_type text) FROM PUBLIC;
GRANT ALL ON FUNCTION private.notification_profile_ref(p_id uuid, p_type text) TO service_role;

-- ACL: private.FUNCTION notification_profile_type_label(p_type text)
REVOKE ALL ON FUNCTION private.notification_profile_type_label(p_type text) FROM PUBLIC;
GRANT ALL ON FUNCTION private.notification_profile_type_label(p_type text) TO service_role;

-- ACL: private.FUNCTION notification_target_ref(p_announcement uuid, p_profile uuid, p_type text)
REVOKE ALL ON FUNCTION private.notification_target_ref(p_announcement uuid, p_profile uuid, p_type text) FROM PUBLIC;
GRANT ALL ON FUNCTION private.notification_target_ref(p_announcement uuid, p_profile uuid, p_type text) TO service_role;

-- ACL: private.FUNCTION notify_announcement_v1()
REVOKE ALL ON FUNCTION private.notify_announcement_v1() FROM PUBLIC;

-- ACL: private.FUNCTION notify_follow_v1()
REVOKE ALL ON FUNCTION private.notify_follow_v1() FROM PUBLIC;
GRANT ALL ON FUNCTION private.notify_follow_v1() TO service_role;

-- ACL: private.FUNCTION notify_interest_v1()
REVOKE ALL ON FUNCTION private.notify_interest_v1() FROM PUBLIC;
GRANT ALL ON FUNCTION private.notify_interest_v1() TO service_role;

-- ACL: private.FUNCTION notify_report_v1()
REVOKE ALL ON FUNCTION private.notify_report_v1() FROM PUBLIC;
GRANT ALL ON FUNCTION private.notify_report_v1() TO service_role;

-- ACL: private.FUNCTION notify_special_profile_v1()
REVOKE ALL ON FUNCTION private.notify_special_profile_v1() FROM PUBLIC;
GRANT ALL ON FUNCTION private.notify_special_profile_v1() TO service_role;

-- ACL: private.FUNCTION professional_regions_are_valid_v1(p_regions text[])
REVOKE ALL ON FUNCTION private.professional_regions_are_valid_v1(p_regions text[]) FROM PUBLIC;
GRANT ALL ON FUNCTION private.professional_regions_are_valid_v1(p_regions text[]) TO service_role;

-- ACL: private.FUNCTION profile_content_snapshot(p_id uuid, p_type text)
REVOKE ALL ON FUNCTION private.profile_content_snapshot(p_id uuid, p_type text) FROM PUBLIC;
GRANT ALL ON FUNCTION private.profile_content_snapshot(p_id uuid, p_type text) TO service_role;

-- ACL: private.FUNCTION profile_is_admin_hidden_v1(p_id uuid, p_type text)
REVOKE ALL ON FUNCTION private.profile_is_admin_hidden_v1(p_id uuid, p_type text) FROM PUBLIC;
GRANT ALL ON FUNCTION private.profile_is_admin_hidden_v1(p_id uuid, p_type text) TO anon;
GRANT ALL ON FUNCTION private.profile_is_admin_hidden_v1(p_id uuid, p_type text) TO authenticated;
GRANT ALL ON FUNCTION private.profile_is_admin_hidden_v1(p_id uuid, p_type text) TO service_role;

-- ACL: private.FUNCTION profile_owned_by_current_user_v1(p_id uuid, p_creator uuid)
REVOKE ALL ON FUNCTION private.profile_owned_by_current_user_v1(p_id uuid, p_creator uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION private.profile_owned_by_current_user_v1(p_id uuid, p_creator uuid) TO anon;
GRANT ALL ON FUNCTION private.profile_owned_by_current_user_v1(p_id uuid, p_creator uuid) TO authenticated;
GRANT ALL ON FUNCTION private.profile_owned_by_current_user_v1(p_id uuid, p_creator uuid) TO service_role;

-- ACL: private.FUNCTION profile_type_for_announcement_v1(p_type text)
REVOKE ALL ON FUNCTION private.profile_type_for_announcement_v1(p_type text) FROM PUBLIC;

-- ACL: private.FUNCTION project_admin_announcement_before_profile_hold_v1(v_snapshot jsonb)
REVOKE ALL ON FUNCTION private.project_admin_announcement_before_profile_hold_v1(v_snapshot jsonb) FROM PUBLIC;

-- ACL: private.FUNCTION project_admin_announcement_v1(v_snapshot jsonb)
REVOKE ALL ON FUNCTION private.project_admin_announcement_v1(v_snapshot jsonb) FROM PUBLIC;

-- ACL: private.FUNCTION propagate_profile_hold_v1()
REVOKE ALL ON FUNCTION private.propagate_profile_hold_v1() FROM PUBLIC;

-- ACL: private.FUNCTION protect_admin_account_v1()
REVOKE ALL ON FUNCTION private.protect_admin_account_v1() FROM PUBLIC;

-- ACL: private.FUNCTION provision_auth_user(p_user_id uuid, p_email text, p_payload jsonb)
REVOKE ALL ON FUNCTION private.provision_auth_user(p_user_id uuid, p_email text, p_payload jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.provision_auth_user(p_user_id uuid, p_email text, p_payload jsonb) TO service_role;

-- ACL: private.FUNCTION provision_auth_user_core_v1(p_user_id uuid, p_email text, p_payload jsonb)
REVOKE ALL ON FUNCTION private.provision_auth_user_core_v1(p_user_id uuid, p_email text, p_payload jsonb) FROM PUBLIC;

-- ACL: private.FUNCTION provision_auth_user_core_v2(p_user_id uuid, p_email text, p_payload jsonb)
REVOKE ALL ON FUNCTION private.provision_auth_user_core_v2(p_user_id uuid, p_email text, p_payload jsonb) FROM PUBLIC;

-- ACL: private.FUNCTION provision_auth_user_with_consents_v1(p_user_id uuid, p_email text, p_payload jsonb)
REVOKE ALL ON FUNCTION private.provision_auth_user_with_consents_v1(p_user_id uuid, p_email text, p_payload jsonb) FROM PUBLIC;

-- ACL: private.FUNCTION prune_revoked_professional_regions_v1()
REVOKE ALL ON FUNCTION private.prune_revoked_professional_regions_v1() FROM PUBLIC;
GRANT ALL ON FUNCTION private.prune_revoked_professional_regions_v1() TO service_role;

-- ACL: private.FUNCTION public_profile_name_v1(p_type text, p_anonymous boolean, p_name text)
REVOKE ALL ON FUNCTION private.public_profile_name_v1(p_type text, p_anonymous boolean, p_name text) FROM PUBLIC;
GRANT ALL ON FUNCTION private.public_profile_name_v1(p_type text, p_anonymous boolean, p_name text) TO service_role;

-- ACL: private.FUNCTION publish_announcement_core_v2(p_submission_id uuid, p_payload jsonb, p_terms_version text, p_privacy_version text, p_visibility text)
REVOKE ALL ON FUNCTION private.publish_announcement_core_v2(p_submission_id uuid, p_payload jsonb, p_terms_version text, p_privacy_version text, p_visibility text) FROM PUBLIC;

-- ACL: private.FUNCTION publish_locations_are_valid(p_value jsonb)
REVOKE ALL ON FUNCTION private.publish_locations_are_valid(p_value jsonb) FROM PUBLIC;

-- ACL: private.FUNCTION publish_object_has_only_keys(p_value jsonb, p_allowed_keys text[], p_required_keys text[])
REVOKE ALL ON FUNCTION private.publish_object_has_only_keys(p_value jsonb, p_allowed_keys text[], p_required_keys text[]) FROM PUBLIC;

-- ACL: private.FUNCTION publish_prizes_are_valid(p_value jsonb)
REVOKE ALL ON FUNCTION private.publish_prizes_are_valid(p_value jsonb) FROM PUBLIC;

-- ACL: private.FUNCTION publish_single_announcement_v2(p_submission_id uuid, p_payload jsonb, p_terms_version text, p_privacy_version text, p_visibility text)
REVOKE ALL ON FUNCTION private.publish_single_announcement_v2(p_submission_id uuid, p_payload jsonb, p_terms_version text, p_privacy_version text, p_visibility text) FROM PUBLIC;

-- ACL: private.FUNCTION publish_text_array_is_valid(p_value jsonb, p_required boolean, p_max_items integer, p_max_length integer)
REVOKE ALL ON FUNCTION private.publish_text_array_is_valid(p_value jsonb, p_required boolean, p_max_items integer, p_max_length integer) FROM PUBLIC;
GRANT ALL ON FUNCTION private.publish_text_array_is_valid(p_value jsonb, p_required boolean, p_max_items integer, p_max_length integer) TO service_role;

-- ACL: private.FUNCTION publish_text_is_valid(p_value text, p_required boolean, p_max_length integer)
REVOKE ALL ON FUNCTION private.publish_text_is_valid(p_value text, p_required boolean, p_max_length integer) FROM PUBLIC;

-- ACL: private.FUNCTION purge_admin_audit_events_v1()
REVOKE ALL ON FUNCTION private.purge_admin_audit_events_v1() FROM PUBLIC;

-- ACL: private.FUNCTION record_admin_server_audit_v1(p_action text, p_outcome text, p_correlation_uuid uuid, p_actor_auth_user_uuid uuid, p_actor_utente_uuid uuid, p_resource_uuid uuid, p_failure_code text)
REVOKE ALL ON FUNCTION private.record_admin_server_audit_v1(p_action text, p_outcome text, p_correlation_uuid uuid, p_actor_auth_user_uuid uuid, p_actor_utente_uuid uuid, p_resource_uuid uuid, p_failure_code text) FROM PUBLIC;
GRANT ALL ON FUNCTION private.record_admin_server_audit_v1(p_action text, p_outcome text, p_correlation_uuid uuid, p_actor_auth_user_uuid uuid, p_actor_utente_uuid uuid, p_resource_uuid uuid, p_failure_code text) TO service_role;

-- ACL: private.FUNCTION referee_experiences_v1(p_value jsonb, p_clear boolean)
REVOKE ALL ON FUNCTION private.referee_experiences_v1(p_value jsonb, p_clear boolean) FROM PUBLIC;
GRANT ALL ON FUNCTION private.referee_experiences_v1(p_value jsonb, p_clear boolean) TO service_role;

-- ACL: private.FUNCTION refresh_profile_activity(p_id uuid, p_type text)
REVOKE ALL ON FUNCTION private.refresh_profile_activity(p_id uuid, p_type text) FROM PUBLIC;
GRANT ALL ON FUNCTION private.refresh_profile_activity(p_id uuid, p_type text) TO service_role;

-- ACL: private.FUNCTION regional_capture_backup(p_id uuid, p_reason text)
REVOKE ALL ON FUNCTION private.regional_capture_backup(p_id uuid, p_reason text) FROM PUBLIC;

-- ACL: private.FUNCTION regional_copy_rows(p_table text, p_source uuid, p_target uuid, p_region text)
REVOKE ALL ON FUNCTION private.regional_copy_rows(p_table text, p_source uuid, p_target uuid, p_region text) FROM PUBLIC;

-- ACL: private.FUNCTION regional_emit_notification(p_id uuid, p_insert boolean, p_previous text)
REVOKE ALL ON FUNCTION private.regional_emit_notification(p_id uuid, p_insert boolean, p_previous text) FROM PUBLIC;

-- ACL: private.FUNCTION regional_publication_result(p_group uuid, p_retry boolean)
REVOKE ALL ON FUNCTION private.regional_publication_result(p_group uuid, p_retry boolean) FROM PUBLIC;

-- ACL: private.FUNCTION regional_split_announcement(p_source uuid, p_group uuid)
REVOKE ALL ON FUNCTION private.regional_split_announcement(p_source uuid, p_group uuid) FROM PUBLIC;

-- ACL: private.FUNCTION registered_internal_user_id(p_auth_user_id uuid)
REVOKE ALL ON FUNCTION private.registered_internal_user_id(p_auth_user_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION private.registered_internal_user_id(p_auth_user_id uuid) TO service_role;

-- ACL: private.FUNCTION reject_admin_personal_owner_v1()
REVOKE ALL ON FUNCTION private.reject_admin_personal_owner_v1() FROM PUBLIC;

-- ACL: private.FUNCTION reject_restricted_registration_v1()
REVOKE ALL ON FUNCTION private.reject_restricted_registration_v1() FROM PUBLIC;

-- ACL: private.FUNCTION require_admin_context_v1()
REVOKE ALL ON FUNCTION private.require_admin_context_v1() FROM PUBLIC;
GRANT ALL ON FUNCTION private.require_admin_context_v1() TO authenticated;

-- ACL: private.FUNCTION require_whatsapp_import_channel_v1(p_region text)
REVOKE ALL ON FUNCTION private.require_whatsapp_import_channel_v1(p_region text) FROM PUBLIC;

-- ACL: private.FUNCTION save_current_team_fields_v1(p_profile uuid, p_type text, p_draft jsonb)
REVOKE ALL ON FUNCTION private.save_current_team_fields_v1(p_profile uuid, p_type text, p_draft jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.save_current_team_fields_v1(p_profile uuid, p_type text, p_draft jsonb) TO service_role;

-- ACL: private.FUNCTION save_facility_announcement_fields_v1(p_announcement_id uuid, p_detail jsonb)
REVOKE ALL ON FUNCTION private.save_facility_announcement_fields_v1(p_announcement_id uuid, p_detail jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.save_facility_announcement_fields_v1(p_announcement_id uuid, p_detail jsonb) TO service_role;

-- ACL: private.FUNCTION save_facility_step13_address_v1(p_profile_id uuid, p_draft jsonb)
REVOKE ALL ON FUNCTION private.save_facility_step13_address_v1(p_profile_id uuid, p_draft jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.save_facility_step13_address_v1(p_profile_id uuid, p_draft jsonb) TO service_role;

-- ACL: private.FUNCTION save_owned_subprofile_core_v1(p_user_id uuid, p_profile_type text, p_draft jsonb, p_locations jsonb)
REVOKE ALL ON FUNCTION private.save_owned_subprofile_core_v1(p_user_id uuid, p_profile_type text, p_draft jsonb, p_locations jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.save_owned_subprofile_core_v1(p_user_id uuid, p_profile_type text, p_draft jsonb, p_locations jsonb) TO service_role;

-- ACL: private.FUNCTION save_owned_subprofile_internal_v1(p_user_id uuid, p_profile_type text, p_draft jsonb, p_locations jsonb)
REVOKE ALL ON FUNCTION private.save_owned_subprofile_internal_v1(p_user_id uuid, p_profile_type text, p_draft jsonb, p_locations jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.save_owned_subprofile_internal_v1(p_user_id uuid, p_profile_type text, p_draft jsonb, p_locations jsonb) TO service_role;

-- ACL: private.FUNCTION save_player_categories_v2(p_internal_user_id uuid, p_profile_type text, p_draft jsonb)
REVOKE ALL ON FUNCTION private.save_player_categories_v2(p_internal_user_id uuid, p_profile_type text, p_draft jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.save_player_categories_v2(p_internal_user_id uuid, p_profile_type text, p_draft jsonb) TO service_role;

-- ACL: private.FUNCTION save_player_highlights_for_profile_v1(p_profile_id uuid, p_profile_type text, p_draft jsonb)
REVOKE ALL ON FUNCTION private.save_player_highlights_for_profile_v1(p_profile_id uuid, p_profile_type text, p_draft jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.save_player_highlights_for_profile_v1(p_profile_id uuid, p_profile_type text, p_draft jsonb) TO service_role;

-- ACL: private.FUNCTION save_player_highlights_request_for_profile_v1(p_profile_id uuid, p_profile_type text, p_requested boolean)
REVOKE ALL ON FUNCTION private.save_player_highlights_request_for_profile_v1(p_profile_id uuid, p_profile_type text, p_requested boolean) FROM PUBLIC;
GRANT ALL ON FUNCTION private.save_player_highlights_request_for_profile_v1(p_profile_id uuid, p_profile_type text, p_requested boolean) TO service_role;

-- ACL: private.FUNCTION save_player_highlights_settings_v1(p_profile_id uuid, p_profile_type text, p_draft jsonb)
REVOKE ALL ON FUNCTION private.save_player_highlights_settings_v1(p_profile_id uuid, p_profile_type text, p_draft jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.save_player_highlights_settings_v1(p_profile_id uuid, p_profile_type text, p_draft jsonb) TO service_role;

-- ACL: private.FUNCTION save_player_step04_fields_v1(p_profile_id uuid, p_draft jsonb)
REVOKE ALL ON FUNCTION private.save_player_step04_fields_v1(p_profile_id uuid, p_draft jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.save_player_step04_fields_v1(p_profile_id uuid, p_draft jsonb) TO service_role;

-- ACL: private.FUNCTION save_profile_business_fields_v1(p_profile_id uuid, p_profile_type text, p_draft jsonb)
REVOKE ALL ON FUNCTION private.save_profile_business_fields_v1(p_profile_id uuid, p_profile_type text, p_draft jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.save_profile_business_fields_v1(p_profile_id uuid, p_profile_type text, p_draft jsonb) TO service_role;

-- ACL: private.FUNCTION save_profile_career_sections_v1(p_profile_id uuid, p_profile_type text, p_draft jsonb)
REVOKE ALL ON FUNCTION private.save_profile_career_sections_v1(p_profile_id uuid, p_profile_type text, p_draft jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.save_profile_career_sections_v1(p_profile_id uuid, p_profile_type text, p_draft jsonb) TO service_role;

-- ACL: private.FUNCTION save_profile_name_anonymity_v1(p_profile_id uuid, p_profile_type text, p_draft jsonb)
REVOKE ALL ON FUNCTION private.save_profile_name_anonymity_v1(p_profile_id uuid, p_profile_type text, p_draft jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.save_profile_name_anonymity_v1(p_profile_id uuid, p_profile_type text, p_draft jsonb) TO service_role;

-- ACL: private.FUNCTION save_staff_step10_fields_v1(p_profile_id uuid, p_draft jsonb)
REVOKE ALL ON FUNCTION private.save_staff_step10_fields_v1(p_profile_id uuid, p_draft jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.save_staff_step10_fields_v1(p_profile_id uuid, p_draft jsonb) TO service_role;

-- ACL: private.FUNCTION save_team_player_year_range_step06_v1(p_submission_id uuid, p_detail jsonb)
REVOKE ALL ON FUNCTION private.save_team_player_year_range_step06_v1(p_submission_id uuid, p_detail jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.save_team_player_year_range_step06_v1(p_submission_id uuid, p_detail jsonb) TO service_role;

-- ACL: private.FUNCTION save_team_staff_search_step07_v1(p_submission_id uuid, p_detail jsonb)
REVOKE ALL ON FUNCTION private.save_team_staff_search_step07_v1(p_submission_id uuid, p_detail jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.save_team_staff_search_step07_v1(p_submission_id uuid, p_detail jsonb) TO service_role;

-- ACL: private.FUNCTION save_team_step05_fields_v1(p_profile_id uuid, p_draft jsonb)
REVOKE ALL ON FUNCTION private.save_team_step05_fields_v1(p_profile_id uuid, p_draft jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.save_team_step05_fields_v1(p_profile_id uuid, p_draft jsonb) TO service_role;

-- ACL: private.FUNCTION set_owned_primary_subprofile_internal_v1(p_user_id uuid, p_profile_type text)
REVOKE ALL ON FUNCTION private.set_owned_primary_subprofile_internal_v1(p_user_id uuid, p_profile_type text) FROM PUBLIC;
GRANT ALL ON FUNCTION private.set_owned_primary_subprofile_internal_v1(p_user_id uuid, p_profile_type text) TO service_role;

-- ACL: private.FUNCTION snapshot_referee_career_sections_v1(p_submission_id uuid, p_profile_id uuid)
REVOKE ALL ON FUNCTION private.snapshot_referee_career_sections_v1(p_submission_id uuid, p_profile_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION private.snapshot_referee_career_sections_v1(p_submission_id uuid, p_profile_id uuid) TO service_role;

-- ACL: private.FUNCTION snapshot_staff_step10_v1(p_submission_id uuid, p_profile_id uuid)
REVOKE ALL ON FUNCTION private.snapshot_staff_step10_v1(p_submission_id uuid, p_profile_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION private.snapshot_staff_step10_v1(p_submission_id uuid, p_profile_id uuid) TO service_role;

-- ACL: private.FUNCTION staff_step11_detail_is_valid(p_detail jsonb)
REVOKE ALL ON FUNCTION private.staff_step11_detail_is_valid(p_detail jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.staff_step11_detail_is_valid(p_detail jsonb) TO service_role;

-- ACL: private.FUNCTION stamp_announcement_profile_hold_v1()
REVOKE ALL ON FUNCTION private.stamp_announcement_profile_hold_v1() FROM PUBLIC;

-- ACL: private.FUNCTION stamp_annuncio_visibility_update()
REVOKE ALL ON FUNCTION private.stamp_annuncio_visibility_update() FROM PUBLIC;

-- ACL: private.FUNCTION sync_current_team_dependents_v1()
REVOKE ALL ON FUNCTION private.sync_current_team_dependents_v1() FROM PUBLIC;
GRANT ALL ON FUNCTION private.sync_current_team_dependents_v1() TO service_role;

-- ACL: private.FUNCTION sync_legacy_distribution_v1()
REVOKE ALL ON FUNCTION private.sync_legacy_distribution_v1() FROM PUBLIC;

-- ACL: private.FUNCTION sync_profile_social_links_v1(p_profile_id uuid, p_profile_type text, p_social_links jsonb)
REVOKE ALL ON FUNCTION private.sync_profile_social_links_v1(p_profile_id uuid, p_profile_type text, p_social_links jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.sync_profile_social_links_v1(p_profile_id uuid, p_profile_type text, p_social_links jsonb) TO service_role;

-- ACL: private.FUNCTION sync_profile_type_state_v1()
REVOKE ALL ON FUNCTION private.sync_profile_type_state_v1() FROM PUBLIC;

-- ACL: private.FUNCTION team_category_before_tournaments_v1(p_value text)
REVOKE ALL ON FUNCTION private.team_category_before_tournaments_v1(p_value text) FROM PUBLIC;
GRANT ALL ON FUNCTION private.team_category_before_tournaments_v1(p_value text) TO service_role;

-- ACL: private.FUNCTION team_category_is_valid_v1(p_value text)
REVOKE ALL ON FUNCTION private.team_category_is_valid_v1(p_value text) FROM PUBLIC;
GRANT ALL ON FUNCTION private.team_category_is_valid_v1(p_value text) TO service_role;

-- ACL: private.FUNCTION tournament_step12_detail_is_valid(p_detail jsonb)
REVOKE ALL ON FUNCTION private.tournament_step12_detail_is_valid(p_detail jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION private.tournament_step12_detail_is_valid(p_detail jsonb) TO service_role;

-- ACL: private.FUNCTION track_announcement_activity()
REVOKE ALL ON FUNCTION private.track_announcement_activity() FROM PUBLIC;

-- ACL: private.FUNCTION track_announcement_whatsapp_origin_v1()
REVOKE ALL ON FUNCTION private.track_announcement_whatsapp_origin_v1() FROM PUBLIC;

-- ACL: private.FUNCTION track_profile_activity()
REVOKE ALL ON FUNCTION private.track_profile_activity() FROM PUBLIC;

-- ACL: public.FUNCTION admin_configure_professional_access_v1(p_profile_id uuid, p_allowed_regions text[])
REVOKE ALL ON FUNCTION public.admin_configure_professional_access_v1(p_profile_id uuid, p_allowed_regions text[]) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_configure_professional_access_v1(p_profile_id uuid, p_allowed_regions text[]) TO service_role;

-- ACL: public.FUNCTION admin_consider_invitation_v1(p_id uuid, p_considered boolean, p_expected boolean)
REVOKE ALL ON FUNCTION public.admin_consider_invitation_v1(p_id uuid, p_considered boolean, p_expected boolean) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_consider_invitation_v1(p_id uuid, p_considered boolean, p_expected boolean) TO authenticated;

-- ACL: public.FUNCTION admin_create_announcement_before_direct_v1(p_submission uuid, p_payload jsonb)
REVOKE ALL ON FUNCTION public.admin_create_announcement_before_direct_v1(p_submission uuid, p_payload jsonb) FROM PUBLIC;

-- ACL: public.FUNCTION admin_create_announcement_v1(p_submission uuid, p_payload jsonb)
REVOKE ALL ON FUNCTION public.admin_create_announcement_v1(p_submission uuid, p_payload jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_create_announcement_v1(p_submission uuid, p_payload jsonb) TO authenticated;

-- ACL: public.FUNCTION admin_create_announcement_v2(p_submission uuid, p_payload jsonb)
REVOKE ALL ON FUNCTION public.admin_create_announcement_v2(p_submission uuid, p_payload jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_create_announcement_v2(p_submission uuid, p_payload jsonb) TO authenticated;

-- ACL: public.FUNCTION admin_create_announcement_v3(p_submission uuid, p_payload jsonb)
REVOKE ALL ON FUNCTION public.admin_create_announcement_v3(p_submission uuid, p_payload jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_create_announcement_v3(p_submission uuid, p_payload jsonb) TO authenticated;

-- ACL: public.FUNCTION admin_create_announcement_v4(p_submission uuid, p_payload jsonb)
REVOKE ALL ON FUNCTION public.admin_create_announcement_v4(p_submission uuid, p_payload jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_create_announcement_v4(p_submission uuid, p_payload jsonb) TO authenticated;

-- ACL: public.FUNCTION admin_distribution_read_v1(p_operation text, p_query jsonb)
REVOKE ALL ON FUNCTION public.admin_distribution_read_v1(p_operation text, p_query jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_distribution_read_v1(p_operation text, p_query jsonb) TO authenticated;

-- ACL: public.FUNCTION admin_distribution_write_v1(p_operation text, p_input jsonb)
REVOKE ALL ON FUNCTION public.admin_distribution_write_v1(p_operation text, p_input jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_distribution_write_v1(p_operation text, p_input jsonb) TO authenticated;

-- ACL: public.FUNCTION admin_export_announcements_v1(p_query jsonb, p_selection jsonb)
REVOKE ALL ON FUNCTION public.admin_export_announcements_v1(p_query jsonb, p_selection jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_export_announcements_v1(p_query jsonb, p_selection jsonb) TO authenticated;

-- ACL: public.FUNCTION admin_get_announcement_submission_v1(p_submission uuid)
REVOKE ALL ON FUNCTION public.admin_get_announcement_submission_v1(p_submission uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_get_announcement_submission_v1(p_submission uuid) TO authenticated;

-- ACL: public.FUNCTION admin_get_announcement_v1(p_id uuid)
REVOKE ALL ON FUNCTION public.admin_get_announcement_v1(p_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_get_announcement_v1(p_id uuid) TO authenticated;

-- ACL: public.FUNCTION admin_get_announcement_whatsapp_v1(p_id uuid)
REVOKE ALL ON FUNCTION public.admin_get_announcement_whatsapp_v1(p_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_get_announcement_whatsapp_v1(p_id uuid) TO authenticated;

-- ACL: public.FUNCTION admin_get_audit_event_v1(p_id uuid)
REVOKE ALL ON FUNCTION public.admin_get_audit_event_v1(p_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_get_audit_event_v1(p_id uuid) TO authenticated;

-- ACL: public.FUNCTION admin_get_context_v1()
REVOKE ALL ON FUNCTION public.admin_get_context_v1() FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_get_context_v1() TO authenticated;

-- ACL: public.FUNCTION admin_get_creation_capabilities_v1()
REVOKE ALL ON FUNCTION public.admin_get_creation_capabilities_v1() FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_get_creation_capabilities_v1() TO authenticated;

-- ACL: public.FUNCTION admin_get_home_chart_v1(p_metric text)
REVOKE ALL ON FUNCTION public.admin_get_home_chart_v1(p_metric text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_get_home_chart_v1(p_metric text) TO authenticated;

-- ACL: public.FUNCTION admin_get_home_summary_v1()
REVOKE ALL ON FUNCTION public.admin_get_home_summary_v1() FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_get_home_summary_v1() TO authenticated;

-- ACL: public.FUNCTION admin_get_invitation_code_v1(p_id uuid, p_query jsonb)
REVOKE ALL ON FUNCTION public.admin_get_invitation_code_v1(p_id uuid, p_query jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_get_invitation_code_v1(p_id uuid, p_query jsonb) TO authenticated;

-- ACL: public.FUNCTION admin_get_profile_v1(p_id uuid, p_type text)
REVOKE ALL ON FUNCTION public.admin_get_profile_v1(p_id uuid, p_type text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_get_profile_v1(p_id uuid, p_type text) TO authenticated;

-- ACL: public.FUNCTION admin_get_report_v1(p_id uuid)
REVOKE ALL ON FUNCTION public.admin_get_report_v1(p_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_get_report_v1(p_id uuid) TO authenticated;

-- ACL: public.FUNCTION admin_get_user_v1(p_id uuid)
REVOKE ALL ON FUNCTION public.admin_get_user_v1(p_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_get_user_v1(p_id uuid) TO authenticated;

-- ACL: public.FUNCTION admin_list_announcements_v1(p_query jsonb)
REVOKE ALL ON FUNCTION public.admin_list_announcements_v1(p_query jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_list_announcements_v1(p_query jsonb) TO authenticated;

-- ACL: public.FUNCTION admin_list_audit_events_v1(p_query jsonb)
REVOKE ALL ON FUNCTION public.admin_list_audit_events_v1(p_query jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_list_audit_events_v1(p_query jsonb) TO authenticated;

-- ACL: public.FUNCTION admin_list_invitation_codes_v1(p_query jsonb)
REVOKE ALL ON FUNCTION public.admin_list_invitation_codes_v1(p_query jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_list_invitation_codes_v1(p_query jsonb) TO authenticated;

-- ACL: public.FUNCTION admin_list_profiles_v1(p_query jsonb)
REVOKE ALL ON FUNCTION public.admin_list_profiles_v1(p_query jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_list_profiles_v1(p_query jsonb) TO authenticated;

-- ACL: public.FUNCTION admin_list_reports_v1(p_query jsonb)
REVOKE ALL ON FUNCTION public.admin_list_reports_v1(p_query jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_list_reports_v1(p_query jsonb) TO authenticated;

-- ACL: public.FUNCTION admin_list_users_v1(p_query jsonb)
REVOKE ALL ON FUNCTION public.admin_list_users_v1(p_query jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_list_users_v1(p_query jsonb) TO authenticated;

-- ACL: public.FUNCTION admin_moderate_announcement_v1(p_id uuid, p_operation text, p_fingerprint text, p_reason text)
REVOKE ALL ON FUNCTION public.admin_moderate_announcement_v1(p_id uuid, p_operation text, p_fingerprint text, p_reason text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_moderate_announcement_v1(p_id uuid, p_operation text, p_fingerprint text, p_reason text) TO authenticated;

-- ACL: public.FUNCTION admin_moderate_profile_v1(p_id uuid, p_type text, p_operation text, p_version integer, p_reason text)
REVOKE ALL ON FUNCTION public.admin_moderate_profile_v1(p_id uuid, p_type text, p_operation text, p_version integer, p_reason text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_moderate_profile_v1(p_id uuid, p_type text, p_operation text, p_version integer, p_reason text) TO authenticated;

-- ACL: public.FUNCTION admin_record_server_audit_v1(p_action text, p_outcome text, p_correlation_uuid uuid, p_actor_auth_user_uuid uuid, p_actor_utente_uuid uuid, p_resource_uuid uuid, p_failure_code text)
REVOKE ALL ON FUNCTION public.admin_record_server_audit_v1(p_action text, p_outcome text, p_correlation_uuid uuid, p_actor_auth_user_uuid uuid, p_actor_utente_uuid uuid, p_resource_uuid uuid, p_failure_code text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_record_server_audit_v1(p_action text, p_outcome text, p_correlation_uuid uuid, p_actor_auth_user_uuid uuid, p_actor_utente_uuid uuid, p_resource_uuid uuid, p_failure_code text) TO service_role;

-- ACL: public.FUNCTION admin_resolve_whatsapp_import_channel_v1(p_region text)
REVOKE ALL ON FUNCTION public.admin_resolve_whatsapp_import_channel_v1(p_region text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_resolve_whatsapp_import_channel_v1(p_region text) TO authenticated;

-- ACL: public.FUNCTION admin_save_announcement_whatsapp_v1(p_id uuid, p_text text, p_url text, p_template_version text, p_version bigint, p_fingerprint text)
REVOKE ALL ON FUNCTION public.admin_save_announcement_whatsapp_v1(p_id uuid, p_text text, p_url text, p_template_version text, p_version bigint, p_fingerprint text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_save_announcement_whatsapp_v1(p_id uuid, p_text text, p_url text, p_template_version text, p_version bigint, p_fingerprint text) TO authenticated;

-- ACL: public.FUNCTION admin_search_announcement_authors_v1(p_query text)
REVOKE ALL ON FUNCTION public.admin_search_announcement_authors_v1(p_query text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_search_announcement_authors_v1(p_query text) TO authenticated;

-- ACL: public.FUNCTION admin_set_restricted_profile_access_v1(p_profile_id uuid, p_profile_type text, p_enabled boolean)
REVOKE ALL ON FUNCTION public.admin_set_restricted_profile_access_v1(p_profile_id uuid, p_profile_type text, p_enabled boolean) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_set_restricted_profile_access_v1(p_profile_id uuid, p_profile_type text, p_enabled boolean) TO service_role;

-- ACL: public.FUNCTION admin_update_report_v1(p_id uuid, p_status text, p_note text, p_version integer)
REVOKE ALL ON FUNCTION public.admin_update_report_v1(p_id uuid, p_status text, p_note text, p_version integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.admin_update_report_v1(p_id uuid, p_status text, p_note text, p_version integer) TO authenticated;

-- ACL: public.FUNCTION cancel_registration(p_token uuid)
REVOKE ALL ON FUNCTION public.cancel_registration(p_token uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.cancel_registration(p_token uuid) TO service_role;

-- ACL: public.FUNCTION complete_registration_v1(p_token uuid)
REVOKE ALL ON FUNCTION public.complete_registration_v1(p_token uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.complete_registration_v1(p_token uuid) TO authenticated;

-- ACL: public.FUNCTION consume_publish_email_otp_request_v1(p_email_hash text)
REVOKE ALL ON FUNCTION public.consume_publish_email_otp_request_v1(p_email_hash text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.consume_publish_email_otp_request_v1(p_email_hash text) TO service_role;

-- ACL: public.FUNCTION delete_owned_subprofile(p_user_id uuid, p_profile_type text)
REVOKE ALL ON FUNCTION public.delete_owned_subprofile(p_user_id uuid, p_profile_type text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.delete_owned_subprofile(p_user_id uuid, p_profile_type text) TO service_role;

-- ACL: public.FUNCTION get_notifications_v1(p_user uuid, p_limit integer, p_cursor_date timestamp with time zone, p_cursor_id bigint)
REVOKE ALL ON FUNCTION public.get_notifications_v1(p_user uuid, p_limit integer, p_cursor_date timestamp with time zone, p_cursor_id bigint) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_notifications_v1(p_user uuid, p_limit integer, p_cursor_date timestamp with time zone, p_cursor_id bigint) TO service_role;

-- ACL: public.FUNCTION get_notifications_v2(p_user uuid, p_limit integer, p_cursor_date timestamp with time zone, p_cursor_id bigint, p_type text)
REVOKE ALL ON FUNCTION public.get_notifications_v2(p_user uuid, p_limit integer, p_cursor_date timestamp with time zone, p_cursor_id bigint, p_type text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_notifications_v2(p_user uuid, p_limit integer, p_cursor_date timestamp with time zone, p_cursor_id bigint, p_type text) TO service_role;

-- ACL: public.FUNCTION get_owned_priority_checkout_v1(p_announcement_id uuid)
REVOKE ALL ON FUNCTION public.get_owned_priority_checkout_v1(p_announcement_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_owned_priority_checkout_v1(p_announcement_id uuid) TO authenticated;

-- ACL: public.FUNCTION get_owned_regional_publication_v1(p_id uuid)
REVOKE ALL ON FUNCTION public.get_owned_regional_publication_v1(p_id uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_owned_regional_publication_v1(p_id uuid) TO authenticated;

-- ACL: public.FUNCTION get_profile_activity_v1(p_ids uuid[])
REVOKE ALL ON FUNCTION public.get_profile_activity_v1(p_ids uuid[]) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_profile_activity_v1(p_ids uuid[]) TO service_role;

-- ACL: public.FUNCTION get_registration_email_identity_v1(p_email text)
REVOKE ALL ON FUNCTION public.get_registration_email_identity_v1(p_email text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.get_registration_email_identity_v1(p_email text) TO service_role;

-- ACL: public.FUNCTION latest_regional_announcement_ids_v1()
REVOKE ALL ON FUNCTION public.latest_regional_announcement_ids_v1() FROM PUBLIC;
GRANT ALL ON FUNCTION public.latest_regional_announcement_ids_v1() TO service_role;

-- ACL: public.FUNCTION mark_notifications_read_v1(p_user uuid, p_ids bigint[])
REVOKE ALL ON FUNCTION public.mark_notifications_read_v1(p_user uuid, p_ids bigint[]) FROM PUBLIC;
GRANT ALL ON FUNCTION public.mark_notifications_read_v1(p_user uuid, p_ids bigint[]) TO service_role;

-- ACL: public.FUNCTION prepare_registration(p_email text, p_payload jsonb)
REVOKE ALL ON FUNCTION public.prepare_registration(p_email text, p_payload jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.prepare_registration(p_email text, p_payload jsonb) TO service_role;

-- ACL: public.FUNCTION prepare_registration_core_v1(p_email text, p_payload jsonb)
REVOKE ALL ON FUNCTION public.prepare_registration_core_v1(p_email text, p_payload jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.prepare_registration_core_v1(p_email text, p_payload jsonb) TO service_role;

-- ACL: public.FUNCTION publish_announcement_core_v1(p_submission_id uuid, p_payload jsonb, p_terms_version text, p_privacy_version text)
REVOKE ALL ON FUNCTION public.publish_announcement_core_v1(p_submission_id uuid, p_payload jsonb, p_terms_version text, p_privacy_version text) FROM PUBLIC;

-- ACL: public.FUNCTION publish_announcement_v1(p_submission_id uuid, p_payload jsonb, p_terms_version text, p_privacy_version text)
REVOKE ALL ON FUNCTION public.publish_announcement_v1(p_submission_id uuid, p_payload jsonb, p_terms_version text, p_privacy_version text) FROM PUBLIC;

-- ACL: public.FUNCTION publish_announcement_v2(p_submission_id uuid, p_payload jsonb, p_terms_version text, p_privacy_version text, p_visibility text)
REVOKE ALL ON FUNCTION public.publish_announcement_v2(p_submission_id uuid, p_payload jsonb, p_terms_version text, p_privacy_version text, p_visibility text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.publish_announcement_v2(p_submission_id uuid, p_payload jsonb, p_terms_version text, p_privacy_version text, p_visibility text) TO authenticated;

-- ACL: public.FUNCTION publish_announcement_v3(p_submission_id uuid, p_payload jsonb, p_terms_version text, p_privacy_version text, p_visibility text)
REVOKE ALL ON FUNCTION public.publish_announcement_v3(p_submission_id uuid, p_payload jsonb, p_terms_version text, p_privacy_version text, p_visibility text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.publish_announcement_v3(p_submission_id uuid, p_payload jsonb, p_terms_version text, p_privacy_version text, p_visibility text) TO authenticated;

-- ACL: public.FUNCTION record_priority_checkout_event_v1(p_announcement_id uuid, p_submission_id uuid, p_session_id text, p_price_id text, p_checkout_status text, p_payment_status text, p_payment_intent_id text, p_paid boolean)
REVOKE ALL ON FUNCTION public.record_priority_checkout_event_v1(p_announcement_id uuid, p_submission_id uuid, p_session_id text, p_price_id text, p_checkout_status text, p_payment_status text, p_payment_intent_id text, p_paid boolean) FROM PUBLIC;
GRANT ALL ON FUNCTION public.record_priority_checkout_event_v1(p_announcement_id uuid, p_submission_id uuid, p_session_id text, p_price_id text, p_checkout_status text, p_payment_status text, p_payment_intent_id text, p_paid boolean) TO service_role;

-- ACL: public.FUNCTION record_priority_checkout_event_v1(p_announcement_id uuid, p_submission_id uuid, p_session_id text, p_price_id text, p_amount_subtotal integer, p_amount_total integer, p_checkout_status text, p_payment_status text, p_payment_intent_id text, p_paid boolean)
REVOKE ALL ON FUNCTION public.record_priority_checkout_event_v1(p_announcement_id uuid, p_submission_id uuid, p_session_id text, p_price_id text, p_amount_subtotal integer, p_amount_total integer, p_checkout_status text, p_payment_status text, p_payment_intent_id text, p_paid boolean) FROM PUBLIC;
GRANT ALL ON FUNCTION public.record_priority_checkout_event_v1(p_announcement_id uuid, p_submission_id uuid, p_session_id text, p_price_id text, p_amount_subtotal integer, p_amount_total integer, p_checkout_status text, p_payment_status text, p_payment_intent_id text, p_paid boolean) TO service_role;

-- ACL: public.FUNCTION record_priority_checkout_session_v1(p_announcement_id uuid, p_submission_id uuid, p_session_id text, p_price_id text, p_checkout_status text, p_payment_status text, p_attempt integer)
REVOKE ALL ON FUNCTION public.record_priority_checkout_session_v1(p_announcement_id uuid, p_submission_id uuid, p_session_id text, p_price_id text, p_checkout_status text, p_payment_status text, p_attempt integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.record_priority_checkout_session_v1(p_announcement_id uuid, p_submission_id uuid, p_session_id text, p_price_id text, p_checkout_status text, p_payment_status text, p_attempt integer) TO service_role;

-- ACL: public.FUNCTION record_priority_checkout_session_v1(p_announcement_id uuid, p_submission_id uuid, p_session_id text, p_price_id text, p_amount_subtotal integer, p_amount_total integer, p_checkout_status text, p_payment_status text, p_attempt integer)
REVOKE ALL ON FUNCTION public.record_priority_checkout_session_v1(p_announcement_id uuid, p_submission_id uuid, p_session_id text, p_price_id text, p_amount_subtotal integer, p_amount_total integer, p_checkout_status text, p_payment_status text, p_attempt integer) FROM PUBLIC;
GRANT ALL ON FUNCTION public.record_priority_checkout_session_v1(p_announcement_id uuid, p_submission_id uuid, p_session_id text, p_price_id text, p_amount_subtotal integer, p_amount_total integer, p_checkout_status text, p_payment_status text, p_attempt integer) TO service_role;

-- ACL: public.FUNCTION record_priority_refund_v1(p_payment_intent_id text, p_refund_id text, p_refund_status text)
REVOKE ALL ON FUNCTION public.record_priority_refund_v1(p_payment_intent_id text, p_refund_id text, p_refund_status text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.record_priority_refund_v1(p_payment_intent_id text, p_refund_id text, p_refund_status text) TO service_role;

-- ACL: public.FUNCTION record_priority_refund_v1(p_payment_intent_id text, p_refund_id text, p_refund_status text, p_amount integer, p_currency text)
REVOKE ALL ON FUNCTION public.record_priority_refund_v1(p_payment_intent_id text, p_refund_id text, p_refund_status text, p_amount integer, p_currency text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.record_priority_refund_v1(p_payment_intent_id text, p_refund_id text, p_refund_status text, p_amount integer, p_currency text) TO service_role;

-- ACL: public.FUNCTION regional_legacy_image_cleanup_candidates_v1()
REVOKE ALL ON FUNCTION public.regional_legacy_image_cleanup_candidates_v1() FROM PUBLIC;
GRANT ALL ON FUNCTION public.regional_legacy_image_cleanup_candidates_v1() TO service_role;

-- ACL: public.FUNCTION save_owned_profile_social_links_v1(p_user_id uuid, p_profile_type text, p_social_links jsonb)
REVOKE ALL ON FUNCTION public.save_owned_profile_social_links_v1(p_user_id uuid, p_profile_type text, p_social_links jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.save_owned_profile_social_links_v1(p_user_id uuid, p_profile_type text, p_social_links jsonb) TO service_role;

-- ACL: public.FUNCTION save_owned_subprofile(p_user_id uuid, p_profile_type text, p_draft jsonb, p_locations jsonb)
REVOKE ALL ON FUNCTION public.save_owned_subprofile(p_user_id uuid, p_profile_type text, p_draft jsonb, p_locations jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.save_owned_subprofile(p_user_id uuid, p_profile_type text, p_draft jsonb, p_locations jsonb) TO service_role;

-- ACL: public.FUNCTION save_owned_subprofile_with_social_links_v1(p_user_id uuid, p_profile_type text, p_draft jsonb, p_locations jsonb, p_social_links jsonb)
REVOKE ALL ON FUNCTION public.save_owned_subprofile_with_social_links_v1(p_user_id uuid, p_profile_type text, p_draft jsonb, p_locations jsonb, p_social_links jsonb) FROM PUBLIC;
GRANT ALL ON FUNCTION public.save_owned_subprofile_with_social_links_v1(p_user_id uuid, p_profile_type text, p_draft jsonb, p_locations jsonb, p_social_links jsonb) TO service_role;

-- ACL: public.FUNCTION set_owned_primary_subprofile(p_user_id uuid, p_profile_type text)
REVOKE ALL ON FUNCTION public.set_owned_primary_subprofile(p_user_id uuid, p_profile_type text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.set_owned_primary_subprofile(p_user_id uuid, p_profile_type text) TO service_role;

-- ACL: public.FUNCTION set_profile_follow_v2(p_user uuid, p_target uuid, p_target_type text, p_source_type text, p_followed boolean)
REVOKE ALL ON FUNCTION public.set_profile_follow_v2(p_user uuid, p_target uuid, p_target_type text, p_source_type text, p_followed boolean) FROM PUBLIC;
GRANT ALL ON FUNCTION public.set_profile_follow_v2(p_user uuid, p_target uuid, p_target_type text, p_source_type text, p_followed boolean) TO service_role;

-- ACL: public.FUNCTION submit_manifestazione_interesse_v1(p_sender_user_uuid uuid, p_sender_profile_type text, p_target_kind text, p_target_uuid uuid, p_target_profile_type text, p_email text, p_phone text, p_ownership_consent boolean, p_sharing_consent boolean, p_consent_version text)
REVOKE ALL ON FUNCTION public.submit_manifestazione_interesse_v1(p_sender_user_uuid uuid, p_sender_profile_type text, p_target_kind text, p_target_uuid uuid, p_target_profile_type text, p_email text, p_phone text, p_ownership_consent boolean, p_sharing_consent boolean, p_consent_version text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.submit_manifestazione_interesse_v1(p_sender_user_uuid uuid, p_sender_profile_type text, p_target_kind text, p_target_uuid uuid, p_target_profile_type text, p_email text, p_phone text, p_ownership_consent boolean, p_sharing_consent boolean, p_consent_version text) TO service_role;

-- ACL: public.FUNCTION submit_segnalazione_v1(p_target_kind text, p_target_uuid uuid, p_reporter_user_uuid uuid, p_anonymous_key_hash text, p_reason text)
REVOKE ALL ON FUNCTION public.submit_segnalazione_v1(p_target_kind text, p_target_uuid uuid, p_reporter_user_uuid uuid, p_anonymous_key_hash text, p_reason text) FROM PUBLIC;
GRANT ALL ON FUNCTION public.submit_segnalazione_v1(p_target_kind text, p_target_uuid uuid, p_reporter_user_uuid uuid, p_anonymous_key_hash text, p_reason text) TO service_role;

-- ACL: private.TABLE announcement_activity
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE private.announcement_activity TO service_role;

-- ACL: private.TABLE announcement_submission
GRANT SELECT ON TABLE private.announcement_submission TO service_role;

-- ACL: private.TABLE annunci_notificati
GRANT SELECT,INSERT,DELETE ON TABLE private.annunci_notificati TO service_role;

-- ACL: private.TABLE follow_daily_usage
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE private.follow_daily_usage TO service_role;

-- ACL: private.TABLE follow_legacy_archive
GRANT SELECT ON TABLE private.follow_legacy_archive TO service_role;

-- ACL: private.TABLE manifestazioni_interesse
GRANT SELECT,INSERT ON TABLE private.manifestazioni_interesse TO service_role;

-- ACL: private.SEQUENCE manifestazioni_interesse_id_seq
GRANT SELECT,USAGE ON SEQUENCE private.manifestazioni_interesse_id_seq TO service_role;

-- ACL: private.TABLE notifiche
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE private.notifiche TO service_role;

-- ACL: private.SEQUENCE notifiche_id_seq
GRANT SELECT,USAGE ON SEQUENCE private.notifiche_id_seq TO service_role;

-- ACL: private.TABLE profile_activity
GRANT SELECT,INSERT,DELETE,UPDATE ON TABLE private.profile_activity TO service_role;

-- ACL: private.TABLE publish_email_otp_request
GRANT SELECT,INSERT,DELETE ON TABLE private.publish_email_otp_request TO service_role;

-- ACL: private.TABLE registration_intent
GRANT SELECT,INSERT,DELETE ON TABLE private.registration_intent TO service_role;

-- ACL: private.TABLE segnalazioni
GRANT SELECT,INSERT ON TABLE private.segnalazioni TO service_role;

-- ACL: private.SEQUENCE segnalazioni_id_seq
GRANT SELECT,USAGE ON SEQUENCE private.segnalazioni_id_seq TO service_role;

-- ACL: public.TABLE annuncio
GRANT ALL ON TABLE public.annuncio TO service_role;
GRANT SELECT,DELETE ON TABLE public.annuncio TO authenticated;

-- ACL: public.COLUMN annuncio.nascosto
GRANT UPDATE(nascosto) ON TABLE public.annuncio TO authenticated;

-- ACL: public.TABLE annuncio_arbitro
GRANT ALL ON TABLE public.annuncio_arbitro TO service_role;
GRANT SELECT ON TABLE public.annuncio_arbitro TO authenticated;

-- ACL: public.TABLE annuncio_campo_impianto
GRANT ALL ON TABLE public.annuncio_campo_impianto TO service_role;
GRANT SELECT ON TABLE public.annuncio_campo_impianto TO authenticated;

-- ACL: public.TABLE annuncio_creator
GRANT ALL ON TABLE public.annuncio_creator TO service_role;
GRANT SELECT ON TABLE public.annuncio_creator TO authenticated;

-- ACL: public.TABLE annuncio_generico
GRANT ALL ON TABLE public.annuncio_generico TO service_role;
GRANT SELECT ON TABLE public.annuncio_generico TO authenticated;

-- ACL: public.TABLE annuncio_giocatore
GRANT ALL ON TABLE public.annuncio_giocatore TO service_role;
GRANT SELECT ON TABLE public.annuncio_giocatore TO authenticated;

-- ACL: public.TABLE annuncio_salvato
GRANT SELECT ON TABLE public.annuncio_salvato TO authenticated;
GRANT SELECT,INSERT,DELETE ON TABLE public.annuncio_salvato TO service_role;

-- ACL: public.TABLE annuncio_servizi_consulenze
GRANT ALL ON TABLE public.annuncio_servizi_consulenze TO service_role;
GRANT SELECT ON TABLE public.annuncio_servizi_consulenze TO authenticated;

-- ACL: public.TABLE annuncio_squadra_cerca_giocatore
GRANT ALL ON TABLE public.annuncio_squadra_cerca_giocatore TO service_role;
GRANT SELECT ON TABLE public.annuncio_squadra_cerca_giocatore TO authenticated;

-- ACL: public.TABLE annuncio_squadra_cerca_partita
GRANT ALL ON TABLE public.annuncio_squadra_cerca_partita TO service_role;
GRANT SELECT ON TABLE public.annuncio_squadra_cerca_partita TO authenticated;

-- ACL: public.TABLE annuncio_squadra_cerca_sponsor
GRANT ALL ON TABLE public.annuncio_squadra_cerca_sponsor TO service_role;
GRANT SELECT ON TABLE public.annuncio_squadra_cerca_sponsor TO authenticated;

-- ACL: public.TABLE annuncio_squadra_cerca_staff
GRANT ALL ON TABLE public.annuncio_squadra_cerca_staff TO service_role;
GRANT SELECT ON TABLE public.annuncio_squadra_cerca_staff TO authenticated;

-- ACL: public.TABLE annuncio_staff_sportivo
GRANT ALL ON TABLE public.annuncio_staff_sportivo TO service_role;
GRANT SELECT ON TABLE public.annuncio_staff_sportivo TO authenticated;

-- ACL: public.TABLE annuncio_torneo_evento
GRANT ALL ON TABLE public.annuncio_torneo_evento TO service_role;
GRANT SELECT ON TABLE public.annuncio_torneo_evento TO authenticated;

-- ACL: public.TABLE contatto_annuncio
GRANT ALL ON TABLE public.contatto_annuncio TO service_role;
GRANT SELECT ON TABLE public.contatto_annuncio TO authenticated;

-- ACL: public.SEQUENCE contatto_annuncio_id_seq
GRANT ALL ON SEQUENCE public.contatto_annuncio_id_seq TO anon;
GRANT ALL ON SEQUENCE public.contatto_annuncio_id_seq TO authenticated;
GRANT ALL ON SEQUENCE public.contatto_annuncio_id_seq TO service_role;

-- ACL: public.TABLE invito
GRANT SELECT ON TABLE public.invito TO service_role;

-- ACL: public.COLUMN invito.considerato
GRANT UPDATE(considerato) ON TABLE public.invito TO service_role;

-- ACL: public.TABLE link_social_annuncio
GRANT ALL ON TABLE public.link_social_annuncio TO service_role;
GRANT SELECT ON TABLE public.link_social_annuncio TO authenticated;

-- ACL: public.SEQUENCE link_social_annuncio_id_seq
GRANT ALL ON SEQUENCE public.link_social_annuncio_id_seq TO anon;
GRANT ALL ON SEQUENCE public.link_social_annuncio_id_seq TO authenticated;
GRANT ALL ON SEQUENCE public.link_social_annuncio_id_seq TO service_role;

-- ACL: public.TABLE link_social_profilo
GRANT ALL ON TABLE public.link_social_profilo TO service_role;
GRANT SELECT ON TABLE public.link_social_profilo TO authenticated;

-- ACL: public.SEQUENCE link_social_id_seq
GRANT ALL ON SEQUENCE public.link_social_id_seq TO anon;
GRANT ALL ON SEQUENCE public.link_social_id_seq TO authenticated;
GRANT ALL ON SEQUENCE public.link_social_id_seq TO service_role;

-- ACL: public.TABLE localita_annuncio
GRANT ALL ON TABLE public.localita_annuncio TO service_role;
GRANT SELECT ON TABLE public.localita_annuncio TO authenticated;

-- ACL: public.SEQUENCE localita_annuncio_id_seq
GRANT ALL ON SEQUENCE public.localita_annuncio_id_seq TO anon;
GRANT ALL ON SEQUENCE public.localita_annuncio_id_seq TO authenticated;
GRANT ALL ON SEQUENCE public.localita_annuncio_id_seq TO service_role;

-- ACL: public.TABLE localita_profilo
GRANT ALL ON TABLE public.localita_profilo TO service_role;
GRANT SELECT ON TABLE public.localita_profilo TO authenticated;

-- ACL: public.SEQUENCE localita_profilo_id_seq
GRANT ALL ON SEQUENCE public.localita_profilo_id_seq TO anon;
GRANT ALL ON SEQUENCE public.localita_profilo_id_seq TO authenticated;
GRANT ALL ON SEQUENCE public.localita_profilo_id_seq TO service_role;

-- ACL: public.TABLE media_annuncio
GRANT ALL ON TABLE public.media_annuncio TO service_role;
GRANT SELECT ON TABLE public.media_annuncio TO authenticated;

-- ACL: public.SEQUENCE media_annuncio_id_seq
GRANT ALL ON SEQUENCE public.media_annuncio_id_seq TO anon;
GRANT ALL ON SEQUENCE public.media_annuncio_id_seq TO authenticated;
GRANT ALL ON SEQUENCE public.media_annuncio_id_seq TO service_role;

-- ACL: public.TABLE media_profilo
GRANT ALL ON TABLE public.media_profilo TO service_role;
GRANT SELECT ON TABLE public.media_profilo TO authenticated;

-- ACL: public.SEQUENCE media_profilo_id_seq
GRANT ALL ON SEQUENCE public.media_profilo_id_seq TO anon;
GRANT ALL ON SEQUENCE public.media_profilo_id_seq TO authenticated;
GRANT ALL ON SEQUENCE public.media_profilo_id_seq TO service_role;

-- ACL: public.TABLE profile_type_state
GRANT SELECT ON TABLE public.profile_type_state TO service_role;
GRANT SELECT ON TABLE public.profile_type_state TO authenticated;

-- ACL: public.TABLE profilo
GRANT ALL ON TABLE public.profilo TO service_role;
GRANT SELECT ON TABLE public.profilo TO authenticated;

-- ACL: public.TABLE profilo_arbitro
GRANT ALL ON TABLE public.profilo_arbitro TO service_role;
GRANT SELECT ON TABLE public.profilo_arbitro TO authenticated;

-- ACL: public.SEQUENCE profilo_arbitro_id_seq
GRANT ALL ON SEQUENCE public.profilo_arbitro_id_seq TO anon;
GRANT ALL ON SEQUENCE public.profilo_arbitro_id_seq TO authenticated;
GRANT ALL ON SEQUENCE public.profilo_arbitro_id_seq TO service_role;

-- ACL: public.TABLE profilo_campi_impianti
GRANT ALL ON TABLE public.profilo_campi_impianti TO service_role;
GRANT SELECT ON TABLE public.profilo_campi_impianti TO authenticated;

-- ACL: public.SEQUENCE profilo_campi_impianti_id_seq
GRANT ALL ON SEQUENCE public.profilo_campi_impianti_id_seq TO anon;
GRANT ALL ON SEQUENCE public.profilo_campi_impianti_id_seq TO authenticated;
GRANT ALL ON SEQUENCE public.profilo_campi_impianti_id_seq TO service_role;

-- ACL: public.TABLE profilo_creator
GRANT ALL ON TABLE public.profilo_creator TO service_role;
GRANT SELECT ON TABLE public.profilo_creator TO authenticated;

-- ACL: public.SEQUENCE profilo_creators_id_seq
GRANT ALL ON SEQUENCE public.profilo_creators_id_seq TO anon;
GRANT ALL ON SEQUENCE public.profilo_creators_id_seq TO authenticated;
GRANT ALL ON SEQUENCE public.profilo_creators_id_seq TO service_role;

-- ACL: public.TABLE profilo_follow
GRANT SELECT ON TABLE public.profilo_follow TO authenticated;
GRANT SELECT,INSERT,DELETE ON TABLE public.profilo_follow TO service_role;

-- ACL: public.TABLE profilo_giocatore
GRANT ALL ON TABLE public.profilo_giocatore TO service_role;
GRANT SELECT ON TABLE public.profilo_giocatore TO authenticated;

-- ACL: public.SEQUENCE profilo_giocatore_id_seq
GRANT ALL ON SEQUENCE public.profilo_giocatore_id_seq TO anon;
GRANT ALL ON SEQUENCE public.profilo_giocatore_id_seq TO authenticated;
GRANT ALL ON SEQUENCE public.profilo_giocatore_id_seq TO service_role;

-- ACL: public.TABLE profilo_servizi_consulenze
GRANT ALL ON TABLE public.profilo_servizi_consulenze TO service_role;
GRANT SELECT ON TABLE public.profilo_servizi_consulenze TO authenticated;

-- ACL: public.SEQUENCE profilo_servizi_consulenze_id_seq
GRANT ALL ON SEQUENCE public.profilo_servizi_consulenze_id_seq TO anon;
GRANT ALL ON SEQUENCE public.profilo_servizi_consulenze_id_seq TO authenticated;
GRANT ALL ON SEQUENCE public.profilo_servizi_consulenze_id_seq TO service_role;

-- ACL: public.TABLE profilo_squadra
GRANT ALL ON TABLE public.profilo_squadra TO service_role;
GRANT SELECT ON TABLE public.profilo_squadra TO authenticated;

-- ACL: public.SEQUENCE profilo_squadra_id_seq
GRANT ALL ON SEQUENCE public.profilo_squadra_id_seq TO anon;
GRANT ALL ON SEQUENCE public.profilo_squadra_id_seq TO authenticated;
GRANT ALL ON SEQUENCE public.profilo_squadra_id_seq TO service_role;

-- ACL: public.TABLE profilo_staff_sportivo
GRANT ALL ON TABLE public.profilo_staff_sportivo TO service_role;
GRANT SELECT ON TABLE public.profilo_staff_sportivo TO authenticated;

-- ACL: public.SEQUENCE profilo_staff_sportivo_id_seq
GRANT ALL ON SEQUENCE public.profilo_staff_sportivo_id_seq TO anon;
GRANT ALL ON SEQUENCE public.profilo_staff_sportivo_id_seq TO authenticated;
GRANT ALL ON SEQUENCE public.profilo_staff_sportivo_id_seq TO service_role;

-- ACL: public.TABLE profilo_torneo_evento
GRANT ALL ON TABLE public.profilo_torneo_evento TO service_role;
GRANT SELECT ON TABLE public.profilo_torneo_evento TO authenticated;

-- ACL: public.SEQUENCE profilo_torneo_evento_id_seq
GRANT ALL ON SEQUENCE public.profilo_torneo_evento_id_seq TO anon;
GRANT ALL ON SEQUENCE public.profilo_torneo_evento_id_seq TO authenticated;
GRANT ALL ON SEQUENCE public.profilo_torneo_evento_id_seq TO service_role;

-- ACL: public.TABLE restricted_profile_access
GRANT ALL ON TABLE public.restricted_profile_access TO service_role;

-- ACL: public.TABLE utente
GRANT ALL ON TABLE public.utente TO service_role;
GRANT SELECT ON TABLE public.utente TO authenticated;

-- DEFAULT ACL: public.DEFAULT PRIVILEGES FOR SEQUENCES
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON SEQUENCES TO postgres;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON SEQUENCES TO anon;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON SEQUENCES TO authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON SEQUENCES TO service_role;

-- DEFAULT ACL: public.DEFAULT PRIVILEGES FOR SEQUENCES
ALTER DEFAULT PRIVILEGES FOR ROLE supabase_admin IN SCHEMA public GRANT ALL ON SEQUENCES TO postgres;
ALTER DEFAULT PRIVILEGES FOR ROLE supabase_admin IN SCHEMA public GRANT ALL ON SEQUENCES TO anon;
ALTER DEFAULT PRIVILEGES FOR ROLE supabase_admin IN SCHEMA public GRANT ALL ON SEQUENCES TO authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE supabase_admin IN SCHEMA public GRANT ALL ON SEQUENCES TO service_role;

-- DEFAULT ACL: public.DEFAULT PRIVILEGES FOR FUNCTIONS
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON FUNCTIONS TO postgres;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON FUNCTIONS TO anon;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON FUNCTIONS TO authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON FUNCTIONS TO service_role;

-- DEFAULT ACL: public.DEFAULT PRIVILEGES FOR FUNCTIONS
ALTER DEFAULT PRIVILEGES FOR ROLE supabase_admin IN SCHEMA public GRANT ALL ON FUNCTIONS TO postgres;
ALTER DEFAULT PRIVILEGES FOR ROLE supabase_admin IN SCHEMA public GRANT ALL ON FUNCTIONS TO anon;
ALTER DEFAULT PRIVILEGES FOR ROLE supabase_admin IN SCHEMA public GRANT ALL ON FUNCTIONS TO authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE supabase_admin IN SCHEMA public GRANT ALL ON FUNCTIONS TO service_role;

-- DEFAULT ACL: public.DEFAULT PRIVILEGES FOR TABLES
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON TABLES TO postgres;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON TABLES TO anon;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON TABLES TO authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE postgres IN SCHEMA public GRANT ALL ON TABLES TO service_role;

-- DEFAULT ACL: public.DEFAULT PRIVILEGES FOR TABLES
ALTER DEFAULT PRIVILEGES FOR ROLE supabase_admin IN SCHEMA public GRANT ALL ON TABLES TO postgres;
ALTER DEFAULT PRIVILEGES FOR ROLE supabase_admin IN SCHEMA public GRANT ALL ON TABLES TO anon;
ALTER DEFAULT PRIVILEGES FOR ROLE supabase_admin IN SCHEMA public GRANT ALL ON TABLES TO authenticated;
ALTER DEFAULT PRIVILEGES FOR ROLE supabase_admin IN SCHEMA public GRANT ALL ON TABLES TO service_role;

-- EVENT TRIGGER: -.ensure_rls
CREATE EVENT TRIGGER ensure_rls ON ddl_command_end
         WHEN TAG IN ('CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO')
   EXECUTE FUNCTION public.rls_auto_enable();


ALTER EVENT TRIGGER ensure_rls OWNER TO postgres;
