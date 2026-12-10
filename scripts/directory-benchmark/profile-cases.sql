-- Supplemental data is installed only after validating the B13 golden.
begin;
set local session_replication_role=replica;

insert into public.profilo(uuid,uuid_utente,nascosto,tipologia_principale,ultima_modifica_il)
values ('b1500000-0000-4000-8000-0000416f463a','b1300000-0000-4000-8001-000000000023',false,'squadra','2026-01-01'),
       ('b1500000-0000-4000-8000-0000971554d2','b1300000-0000-4000-8001-000000000046',false,'squadra','2026-01-01');
insert into public.profilo_squadra(id,uuid_profilo,nome_societa,nominativo_anonimo,presentazione,tipologie_sport,categoria_attuale)
select 81000+row_number() over(order by uuid),uuid,'Identità riservata',true,'Caffè_% prova',
  array['Calcio a 11'],'Calcio a 11 maschile::Tornei' from public.profilo where uuid::text like 'b150%';
insert into public.profile_type_state(profile_id,profile_type,admin_hidden)
select uuid,'squadra',false from public.profilo where uuid::text like 'b150%';
insert into private.profile_activity(profile_id,profile_type,content_hash,last_activity)
select uuid,'squadra','fixture',case when uuid::text like '%463a' then timestamptz '2026-11-01 01:00:00.123001+00'
  else timestamptz '2026-11-01 01:00:00.123999+00' end from public.profilo where uuid::text like 'b150%';
insert into public.profilo_arbitro(id,uuid_profilo,nome,cognome,giorno_nascita,mese_nascita,anno_nascita,disponibilita,
  presentazione,lista_esperienze,qualifiche_licenze)
values (81100,'b1300000-0000-4000-8000-000000000002','Giudice','Gara','29','Febbraio','2008','disponibile-subito',
  'Segreteria: prova@example.test o https://example.test/mail%253Aprova%2540example.test. Graduatoria B15',
  '[{"ente":"Associazione"}]','[{"stato":"conseguito"}]');
insert into public.profilo_torneo_evento(id,uuid_profilo,nome_organizzazione,presentazione,tipologie_sport)
values (81101,'b1300000-0000-4000-8000-000000000002','Torneo Élite','Scrivi su wa.me/393331234567. Graduatoria B15',array['Calcio a 7']),
       (81102,'b1300000-0000-4000-8000-000000000003','StatoAssente',null,'{}');
insert into public.profile_type_state(profile_id,profile_type,admin_hidden)
values ('b1300000-0000-4000-8000-000000000002','arbitro',false),
       ('b1300000-0000-4000-8000-000000000002','torneo-evento',false);
insert into private.profile_activity(profile_id,profile_type,content_hash,last_activity)
values ('b1300000-0000-4000-8000-000000000002','arbitro','fixture','2026-03-01'),
       ('b1300000-0000-4000-8000-000000000002','torneo-evento','fixture','2026-02-01');
insert into public.localita_profilo(uuid_profilo,sottoprofilo,id_sottoprofilo,regione,citta)
values ('b1300000-0000-4000-8000-000000000002','arbitro',81100,'Lazio','Roma'),
       ('b1300000-0000-4000-8000-000000000002','arbitro',90000,'Sicilia','IstanzaErrata'),
       ('b1300000-0000-4000-8000-000000000002','torneo-evento',81101,'Veneto','Verona');
-- The current CHECK requires scoped rows to carry an instance ID. Model a
-- historical row predating it in this disposable database only.
alter table public.localita_profilo drop constraint localita_profilo_sottoprofilo_check;
insert into public.localita_profilo(uuid_profilo,sottoprofilo,id_sottoprofilo,regione,citta)
values ('b1300000-0000-4000-8000-000000000002','arbitro',null,'Lazio','Storica');
update public.profilo_giocatore set categoria_attuale='Serie D',presentazione='Porta Élite',
  ruoli_sport='{"principali":["Difensore"],"specifici":["Libero"]}',nazionalita='BR'
where id=5;
-- Replay the previous multi-video shape and check newest-by-id precedence.
drop index public.media_profilo_video_highlights_uidx;
insert into public.media_profilo(uuid_profilo,formato_media,sottoprofilo,link_media)
values ('b1300000-0000-4000-8000-000000000005','video_highlights','giocatore','bad link'),
       ('b1300000-0000-4000-8000-000000000002','foto_profilo','arbitro',''),
       ('b1300000-0000-4000-8000-000000000002','foto_profilo','torneo-evento','/api/profili/immagine?id=legacy&type=main&v=estate');
update public.profilo set link_foto_profilo='/fixture/foto.jpg' where uuid='b1300000-0000-4000-8000-000000000002';
-- The runner rolls back this transaction after checking the supplemental data.
set local session_replication_role=origin;
