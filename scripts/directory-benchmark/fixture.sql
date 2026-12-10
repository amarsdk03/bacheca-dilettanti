-- Synthetic snapshot. Fixed IDs and timestamps avoid writers that fill them from UUIDs and the current clock.
begin;
set local session_replication_role = replica;

create temporary table directory_fixture on commit drop as
select n,
  ('b1300000-0000-4000-8000-' || lpad(n::text,12,'0'))::uuid as profile_id,
  ('b1300000-0000-4000-8001-' || lpad(n::text,12,'0'))::uuid as account_id,
  ('b1300000-0000-4000-8002-' || lpad(n::text,12,'0'))::uuid as publication_id,
  (array['Lazio','Toscana','Lombardia','Veneto'])[1+(hashtextextended(n::text, fixture_seed) & 3)::int] as region,
  fixture_clock - (n%11)*interval '1 day' as updated_at
from directory_config cross join lateral generate_series(1, account_count) n;

insert into auth.users(id,email,created_at,email_confirmed_at)
select account_id,n || '@example.test',updated_at,updated_at from directory_fixture;

insert into public.utente(utente_uuid, auth_user_uuid, tipologia_utente, indirizzo_email, registrato_il, creato_il, ultima_modifica_il)
select account_id, account_id, 'Utente', n || '@example.test', updated_at, updated_at, updated_at from directory_fixture;

insert into public.profilo(uuid, uuid_utente, nascosto, tipologia_principale, creato_il, ultima_modifica_il, confermato_il)
select profile_id, case when n%23<>0 then account_id end, n%19=0, 'giocatore', updated_at, updated_at,
  case when n%5=0 then updated_at end
from directory_fixture;

insert into public.profilo_giocatore(id, uuid_profilo, nome, cognome, giorno_nascita, mese_nascita, anno_nascita,
  genere, nazionalita, disponibilita, tipologie_sport, ruoli_sport, presentazione, nominativo_anonimo, nascosto)
select n, profile_id, 'Andrea', 'Campione ' || n, '15','Gennaio',(1990+n%14)::text,
  case when n%5=0 then 'Donna' else 'Uomo' end, 'IT', 'svincolato', array['Calcio 11'],
  '{"principali":["Portiere"],"secondari":[]}', case when n%2=0 then 'Calcio e allenamento' end, n%13=0, n%17=0
from directory_fixture;

insert into public.profilo_staff_sportivo(id, uuid_profilo, nome, cognome, giorno_nascita, mese_nascita,
  anno_nascita, disponibilita, figure_professionali, presentazione, nascosto)
select n, profile_id,'Alex','Campione ' || n,'12','Marzo','1990','disponibile-subito',
  array['Allenatore'],'Preparazione atletica',n%29=0 from directory_fixture where n%2=0;

insert into public.localita_profilo(uuid_profilo,sottoprofilo,id_sottoprofilo,regione,citta)
select profile_id,'giocatore',n,region,null from directory_fixture
union all select profile_id,'giocatore',n,'Sicilia','Palermo' from directory_fixture where n%7=0
union all select profile_id,'staff-sportivo',n,region,null from directory_fixture where n%2=0;

insert into public.profile_type_state(profile_id,profile_type,admin_hidden,verified_at,updated_at)
select profile_id,'giocatore',n%31=0,case when n%5=0 then updated_at end,updated_at from directory_fixture
union all select profile_id,'staff-sportivo',n%27=0,null,updated_at from directory_fixture where n%2=0 and n%43<>0;

insert into public.media_profilo(uuid_profilo,formato_media,sottoprofilo,link_media)
select profile_id,'foto_profilo','giocatore','fixture/' || n || '.jpg' from directory_fixture where n%4=0
union all select profile_id,'video_highlights','giocatore','https://example.test/video/' || n
from directory_fixture where n%5=0;

insert into private.profile_activity(profile_id,profile_type,content_hash,last_activity)
select profile_id,'giocatore','fixture',updated_at from directory_fixture where n%2=0
union all select profile_id,'staff-sportivo','fixture',updated_at from directory_fixture where n%4=0;

create temporary table directory_announcements on commit drop as
select f.*, sibling,
  ('b1300000-0000-4000-8003-' || lpad((n*2+sibling)::text,12,'0'))::uuid as id,
  case sibling when 0 then region else 'Sicilia' end as announcement_region,
  case when n%4=0 then 'annuncio_staff_sportivo' else 'annuncio_giocatore' end as type
from directory_fixture f cross join lateral generate_series(0,case when n%6=0 then 1 else 0 end) sibling;

insert into private.regional_publication(id,owner_id,created_at)
select publication_id,case when n%23<>0 then account_id end,updated_at from directory_fixture;

insert into public.annuncio(uuid, autore_annuncio, tipologia_annuncio, titolo_annuncio, stato_annuncio,
  creato_il, ultima_modifica_il, livello_annuncio, priorita_attiva, priorita_inizio_il, priorita_fine_il,
  privato, nascosto, profile_admin_hidden, oscurato_da_admin, eliminato_il, eliminato_da,
  gruppo_pubblicazione, regione_pubblicazione)
select id,profile_id,type,'Ricerca Calcio ' || n,case when n%13=0 then 'in_revisione' else 'pubblicato' end,
  updated_at,updated_at,case when n%10=0 then 'prioritario' else 'gratuito' end,n%10=0 and n%13<>0,
  case when n%10=0 then updated_at end,case when n%10=0 then updated_at + interval '30 days' end,
  n%11=0,n%17=0 or n%37=0,n%31=0,n%37=0,case when n%37=0 then updated_at end,
  case when n%37=0 then account_id end,publication_id,announcement_region
from directory_announcements;

insert into private.regional_publication_item(publication_id,announcement_id,region)
select publication_id,id,announcement_region from directory_announcements;

insert into public.annuncio_giocatore(uuid_annuncio,tipologie_sport,ruoli_principali,categorie_ricercate,descrizione_aggiuntiva)
select id,array['Calcio 11'],array['Portiere'],array['Qualsiasi'],'Ricerca portiere' from directory_announcements
where type='annuncio_giocatore';

insert into public.annuncio_staff_sportivo(uuid_annuncio,tipologie_sport,figure_professionali,categorie_ricercate)
select id,array['Calcio 11'],array['Allenatore'],array['Qualsiasi'] from directory_announcements
where type='annuncio_staff_sportivo';

insert into public.localita_annuncio(uuid_annuncio,regione,citta)
select id,announcement_region,null from directory_announcements
union all select id,announcement_region,'Comune di prova' from directory_announcements where n%9=0;

commit;
analyze;
