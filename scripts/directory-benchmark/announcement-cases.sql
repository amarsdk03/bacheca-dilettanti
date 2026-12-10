-- Additional cases are loaded after the immutable B13 golden has been checked.
begin;
set local session_replication_role = replica;
create temporary table directory_cases on commit drop as
select n,('b1400000-0000-4000-8000-'||lpad(n::text,12,'0'))::uuid id,kind
from unnest(array['annuncio_giocatore','annuncio_squadra_cerca_giocatore','annuncio_squadra_cerca_staff',
  'annuncio_squadra_cerca_partita','annuncio_squadra_cerca_sponsor','annuncio_staff_sportivo',
  'annuncio_arbitro','annuncio_torneo_evento','annuncio_creators','annuncio_squadra_cerca_sponsor'])
  with ordinality as types(kind,n);

insert into public.annuncio(uuid,tipologia_annuncio,stato_annuncio,creato_il,livello_annuncio,nascosto,privato,
  priorita_attiva,priorita_inizio_il,priorita_fine_il)
select id,kind,'pubblicato','2026-10-01',case when n=5 then 'prioritario' else 'gratuito' end,false,n=10,
  n=5,case when n=5 then date '2026-10-01' end,case when n=5 then date '2026-11-01' end from directory_cases;
insert into public.localita_annuncio(uuid_annuncio,regione,citta)
select id,'Lazio','Città_' from directory_cases
union all select id,'Lazio','Zeta' from directory_cases where n=1;

insert into public.annuncio_giocatore(uuid_annuncio,tipologie_sport,ruoli_secondari,categorie_ricercate)
select id,array['Calcio a 11'],array['Libero'],array['Serie D'] from directory_cases where n=1;
insert into public.annuncio_squadra_cerca_giocatore(uuid_annuncio,annata_da,annata_a,ruoli_principali,ruoli_secondari)
select id,1999,2004,array['Attaccante'],array['Centravanti'] from directory_cases where n=2;
insert into public.annuncio_squadra_cerca_staff(uuid_annuncio,figure_ricercate,requisiti)
select id,array['Commerciale/Business'],'Presenza al 50%' from directory_cases where n=3;
insert into public.annuncio_squadra_cerca_partita(uuid_annuncio,periodo_dal,periodo_al,orario_dalle,orario_alle,categorie_avversario)
select id,'2026-11-01','2026-11-03','19:45','21:00',array['Regionale'] from directory_cases where n=4;
insert into public.annuncio_squadra_cerca_sponsor(uuid_annuncio,categoria_settore)
select id,case n when 5 then 'Caffè_blu' else 'Sponsor privato' end from directory_cases where n in (5,10);
insert into public.profilo_squadra(id,uuid_profilo,nome_societa,nominativo_anonimo)
values (81001,'b1300000-0000-4000-8000-000000000001','Atletica Rinnovata',false),
  (81002,'b1300000-0000-4000-8000-000000000002','Società Riservata',true),
  (81003,'b1300000-0000-4000-8000-000000000003','Squadra Moderata',false);
insert into public.profile_type_state(profile_id,profile_type,admin_hidden)
values ('b1300000-0000-4000-8000-000000000001','squadra',false),
  ('b1300000-0000-4000-8000-000000000002','squadra',false),
  ('b1300000-0000-4000-8000-000000000003','squadra',true);
insert into public.annuncio_staff_sportivo(uuid_annuncio,figure_professionali,lista_esperienze,qualifiche_licenze,categorie_ricercate)
select id,array['Allenatore'],
  '[{"titolo":"VecchioClub","squadraProfiloId":"b1300000-0000-4000-8000-000000000001"},
    {"titolo":"Segreto","ente":"Segreto","squadraProfiloId":"b1300000-0000-4000-8000-000000000002"},
    {"titolo":"CopiaModerata","squadraProfiloId":"b1300000-0000-4000-8000-000000000003"},
    {"titolo":"IstanzaStorica","squadraIstanzaId":321,"squadraProfiloId":"b1300000-0000-4000-8000-000000000001"}]',
  '[{"titolo":"Licenza","ente":"Nascosta","stato":"conseguito","squadraProfiloId":"b1300000-0000-4000-8000-000000000002"}]',
  array['Calcio 7 (Maschile)::Open A'] from directory_cases where n=6;
insert into public.annuncio_arbitro(uuid_annuncio,automunito,qualifiche_licenze)
select id,'Automunito','[{"titolo":"Corso federale","stato":"in-corso","periodoDa":"2014","periodoA":"2018"}]'
from directory_cases where n=7;
insert into public.annuncio_torneo_evento(uuid_annuncio,nome_evento,modalita_iscrizione,lista_premi_trofei,tipo_partecipazione)
select id,'Trofeo Élite','su-invito','[{"posto":"1°","titoloPremio":"Coppa Argento"}]','giocatori'
from directory_cases where n=8;
insert into public.annuncio(uuid,tipologia_annuncio,stato_annuncio,creato_il,titolo_annuncio)
values ('b1400000-0000-4000-8000-000000000011','annuncio_squadra_cerca_partita','pubblicato','2026-10-01','FineGiornata');
insert into public.annuncio_squadra_cerca_partita(uuid_annuncio,periodo_dal,orario_dalle,orario_alle)
values ('b1400000-0000-4000-8000-000000000011','2026-11-01','20:00','24:00');
commit;
