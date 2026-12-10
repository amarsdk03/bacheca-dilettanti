-- Run across the B11 → B12 upgrade on the disposable PostgreSQL cluster.
begin;
insert into public.sport(nome) values ('Calcio');
insert into private.regional_publication_release(enabled) values (true);
insert into auth.users(id, email, email_confirmed_at)
select ('b1200000-0000-4000-8000-00000000000' || n)::uuid, 'staff-' || n || '@example.test', now()
from generate_series(1,3) n;
insert into public.utente(auth_user_uuid, indirizzo_email, tipologia_utente)
select id, email, 'Admin' from auth.users where email='staff-3@example.test';
insert into private.admin_session_policy_v1(verified_at,unsupported_auth_settings) values(now(),false);
insert into auth.sessions(id,user_id,created_at)
values ('b1200000-0000-4000-8000-000000000009','b1200000-0000-4000-8000-000000000003',now());

create function pg_temp.publish_staff(writer text, submission int, invalid boolean, actor int, bad_category boolean default false)
returns jsonb language plpgsql as $$
declare
  key uuid := ('b1200000-0000-4000-8001-' || lpad(submission::text,12,'0'))::uuid;
  payload jsonb := '{
    "profile_type":"staff-sportivo", "announcement_type":"annuncio_staff_sportivo",
    "profile_draft":{"nome":"Mario","cognome":"Rossi","giorno_nascita":"1","mese_nascita":"Gennaio","anno_nascita":"2000",
      "disponibilita":"disponibile-subito","figure_professionali":["Allenatore"],"tipologie_sport":["Calcio 11"],
      "lista_esperienze":[],"qualifiche_licenze":[],"storico_esperienze":[],"sport_principale":"Calcio",
      "disponibile_remoto":false,"nominativo_anonimo":false,"presentazione":null},
    "profile_update":null,"profile_locations":[{"regione":"Lazio","citta":"Roma"}],
    "announcement_title":"Ricerca Staff","announcement_locations":[{"regione":"Lazio","citta":"Roma"},{"regione":"Toscana","citta":null}],
    "detail":{"tipologie_sport":["Calcio 11"],"categorie_ricercate":["Qualsiasi"],"disponibilita_spostamento":"Si","descrizione_aggiuntiva":null},
    "contacts":{"email":"staff@example.test","phone":null,"contactRole":null},
    "extras":{"generic_link":null,"image_path":null,"image_mime":null,"video_highlights":null}
  }';
begin
  perform set_config('request.jwt.claims', jsonb_build_object('role','authenticated',
    'sub','b1200000-0000-4000-8000-00000000000' || actor,'email','staff-' || actor || '@example.test',
    'session_id','b1200000-0000-4000-8000-000000000009','exp',trunc(extract(epoch from now()))+1800)::text,true);
  if invalid then payload := jsonb_set(payload,'{detail,disponibilita_spostamento}','"Forse"'); end if;
  if bad_category then payload := jsonb_set(payload,'{detail,categorie_ricercate}','["Fuori catalogo"]'); end if;
  if writer='web' then
    return public.publish_announcement_v4(key,payload,'2026-09-23','2026-09-23','gratuito',false);
  end if;
  payload := payload || '{"author_mode":"unregistered","authorized":true}'::jsonb;
  if writer='approval' then
    return public.admin_create_announcement_v2(key,payload || '{"approve_immediately":true}');
  elsif writer='import' then
    return public.admin_create_announcement_v4(key,payload || '{"source":"whatsapp","original_text":"prova","message_url":"https://wa.me/123456"}');
  end if;
  return public.admin_create_announcement_v1(key,payload);
end $$;

set local role authenticated;
create temporary table historical_receipts as
  select pg_temp.publish_staff('web',1,true,1) as web, pg_temp.publish_staff('admin',2,true,3) as admin;
reset role;

-- Apply B12 here.

set local role authenticated;
do $$
declare old record; writer text; got jsonb; actor int; n int := 10;
begin
  select * into strict old from historical_receipts;
  foreach writer in array array['web','admin','approval','import'] loop
    actor := case writer when 'web' then 2 else 3 end;
    n := n+1;
    begin
      perform pg_temp.publish_staff(writer,n,true,actor);
      raise exception 'Accepted invalid Staff detail on %',writer;
    exception when invalid_parameter_value then
      if sqlerrm <> 'INVALID_STAFF_ANNOUNCEMENT_DETAIL' then raise; end if;
    end;
    begin
      perform pg_temp.publish_staff(writer,n,false,actor,true);
      raise exception 'Accepted invalid Staff category on %',writer;
    exception when invalid_parameter_value then
      if sqlerrm <> 'INVALID_STAFF_ANNOUNCEMENT_DETAIL' then raise; end if;
    end;
    got := pg_temp.publish_staff(writer,n,false,actor);
    if got->>'status' is distinct from 'success' or got->>'idempotent' is distinct from 'false'
      or jsonb_array_length(got->'announcements') is distinct from 2 then
      raise exception 'Invalid fresh receipt on %: %',writer,got;
    end if;
    if writer='approval' and exists (
      select from jsonb_array_elements(got->'announcements') a where a->>'status' is distinct from 'pubblicato'
    ) then raise exception 'Direct approval left announcements pending'; end if;
  end loop;
  if pg_temp.publish_staff('web',1,true,1) is distinct from (old.web || '{"idempotent":true}')
    or pg_temp.publish_staff('admin',2,true,3) is distinct from (old.admin || '{"idempotent":true}') then
    raise exception 'Historical receipt changed';
  end if;
  begin
    perform pg_temp.publish_staff('admin',2,false,3);
    raise exception 'Accepted different payload on historical Admin receipt';
  exception when serialization_failure then if sqlerrm <> 'ADMIN_CREATION_CONFLICT' then raise; end if;
  end;
end $$;
reset role;
do $$ begin
  if (select count(*) from public.annuncio) <> 12 or (select count(*) from private.regional_publication) <> 6
    or (select count(*) from private.announcement_submission) <> 2
    or (select count(*) from private.admin_creation_submission_v1) <> 4 then
    raise exception 'Unexpected partial writes or duplicate publications';
  end if;
end $$;
rollback;
