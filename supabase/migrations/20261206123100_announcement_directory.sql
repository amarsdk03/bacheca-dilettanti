begin;

create collation private.directory_italian_v1 (provider=icu, locale='it-IT');

-- Read-only public discovery. All helpers remain in the unexposed schema.
create function private.directory_fold_v1(value text) returns text
language sql immutable strict parallel safe as $$
  select lower(regexp_replace(normalize(value, NFD), U&'[\0300-\036f]', '', 'g') collate private.directory_italian_v1)
$$;

create function private.directory_clean_v1(value text, max_length integer default 5000) returns text
language sql immutable strict parallel safe as $$
  select case when s !~* '^vedi (il )?profilo[.!]?$' then left(nullif(s,''),max_length) end
  from (select trim(regexp_replace(value,'[[:space:]]+',' ','g')) s) v
$$;

-- Catalog entries are frozen alongside this reader. The parity fixture compares
-- the versioned projection to the application's current title and filter labels.
create table private.directory_catalog_v1 (
  kind text not null, source text not null, canonical text not null, label text not null,
  primary key (kind,source)
);
alter table private.directory_catalog_v1 enable row level security;
revoke all on private.directory_catalog_v1 from public, anon, authenticated, service_role;
grant select on private.directory_catalog_v1 to service_role;


insert into private.directory_catalog_v1 (kind,source,canonical,label)
select kind,source,coalesce(key,source),coalesce(display,regexp_replace(case when kind='staff' then regexp_replace(source,'::',' · ') else source end,'[[:space:]]+—[[:space:]]+(Nazionale|Regionale|Territoriale)$','','i'))
from (values
  ('category', 'Serie C', 'Calcio 11 (Maschile)::Serie C', 'Calcio 11 (Maschile) · Serie C'),
  ('staff', 'Serie C', null, 'Calcio 11 (Maschile) · Serie C'),
  ('category', 'Calcio 11 (Maschile)::Serie C', null, 'Calcio 11 (Maschile) · Serie C'),
  ('staff', 'Calcio 11 (Maschile)::Serie C', 'Calcio a 11 maschile::Serie C', 'Calcio a 11 maschile — Serie C'),
  ('category', 'Serie D', 'Calcio 11 (Maschile)::Serie D', 'Calcio 11 (Maschile) · Serie D'),
  ('staff', 'Serie D', null, 'Calcio 11 (Maschile) · Serie D'),
  ('category', 'Calcio 11 (Maschile)::Serie D', null, 'Calcio 11 (Maschile) · Serie D'),
  ('staff', 'Calcio 11 (Maschile)::Serie D', 'Calcio a 11 maschile::Serie D', 'Calcio a 11 maschile — Serie D'),
  ('category', 'Eccellenza', 'Calcio 11 (Maschile)::Eccellenza', 'Calcio 11 (Maschile) · Eccellenza'),
  ('staff', 'Eccellenza', null, 'Calcio 11 (Maschile) · Eccellenza'),
  ('category', 'Calcio 11 (Maschile)::Eccellenza', null, 'Calcio 11 (Maschile) · Eccellenza'),
  ('staff', 'Calcio 11 (Maschile)::Eccellenza', 'Calcio a 11 maschile::Eccellenza', 'Calcio a 11 maschile — Eccellenza'),
  ('category', 'Promozione', 'Calcio 11 (Maschile)::Promozione', 'Calcio 11 (Maschile) · Promozione'),
  ('staff', 'Promozione', null, 'Calcio 11 (Maschile) · Promozione'),
  ('category', 'Calcio 11 (Maschile)::Promozione', null, 'Calcio 11 (Maschile) · Promozione'),
  ('staff', 'Calcio 11 (Maschile)::Promozione', 'Calcio a 11 maschile::Promozione', 'Calcio a 11 maschile — Promozione'),
  ('category', 'Prima Categoria', 'Calcio 11 (Maschile)::Prima Categoria', 'Calcio 11 (Maschile) · Prima Categoria'),
  ('staff', 'Prima Categoria', null, 'Calcio 11 (Maschile) · Prima Categoria'),
  ('category', 'Calcio 11 (Maschile)::Prima Categoria', null, 'Calcio 11 (Maschile) · Prima Categoria'),
  ('staff', 'Calcio 11 (Maschile)::Prima Categoria', 'Calcio a 11 maschile::Prima Categoria', 'Calcio a 11 maschile — Prima Categoria'),
  ('category', 'Seconda Categoria', 'Calcio 11 (Maschile)::Seconda Categoria', 'Calcio 11 (Maschile) · Seconda Categoria'),
  ('staff', 'Seconda Categoria', null, 'Calcio 11 (Maschile) · Seconda Categoria'),
  ('category', 'Calcio 11 (Maschile)::Seconda Categoria', null, 'Calcio 11 (Maschile) · Seconda Categoria'),
  ('staff', 'Calcio 11 (Maschile)::Seconda Categoria', 'Calcio a 11 maschile::Seconda Categoria', 'Calcio a 11 maschile — Seconda Categoria'),
  ('category', 'Terza Categoria', 'Calcio 11 (Maschile)::Terza Categoria', 'Calcio 11 (Maschile) · Terza Categoria'),
  ('staff', 'Terza Categoria', null, 'Calcio 11 (Maschile) · Terza Categoria'),
  ('category', 'Calcio 11 (Maschile)::Terza Categoria', null, 'Calcio 11 (Maschile) · Terza Categoria'),
  ('staff', 'Calcio 11 (Maschile)::Terza Categoria', 'Calcio a 11 maschile::Terza Categoria', 'Calcio a 11 maschile — Terza Categoria'),
  ('category', 'Primavera 1', 'Calcio 11 (Maschile)::Primavera 1', 'Calcio 11 (Maschile) · Primavera 1'),
  ('staff', 'Primavera 1', null, 'Calcio 11 (Maschile) · Primavera 1'),
  ('category', 'Calcio 11 (Maschile)::Primavera 1', null, 'Calcio 11 (Maschile) · Primavera 1'),
  ('category', 'Primavera 2', 'Calcio 11 (Maschile)::Primavera 2', 'Calcio 11 (Maschile) · Primavera 2'),
  ('staff', 'Primavera 2', null, 'Calcio 11 (Maschile) · Primavera 2'),
  ('category', 'Calcio 11 (Maschile)::Primavera 2', null, 'Calcio 11 (Maschile) · Primavera 2'),
  ('category', 'Primavera 3', 'Calcio 11 (Maschile)::Primavera 3', 'Calcio 11 (Maschile) · Primavera 3'),
  ('staff', 'Primavera 3', null, 'Calcio 11 (Maschile) · Primavera 3'),
  ('category', 'Calcio 11 (Maschile)::Primavera 3', null, 'Calcio 11 (Maschile) · Primavera 3'),
  ('category', 'Primavera 4', 'Calcio 11 (Maschile)::Primavera 4', 'Calcio 11 (Maschile) · Primavera 4'),
  ('staff', 'Primavera 4', null, 'Calcio 11 (Maschile) · Primavera 4'),
  ('category', 'Calcio 11 (Maschile)::Primavera 4', null, 'Calcio 11 (Maschile) · Primavera 4'),
  ('category', 'Juniores Nazionali', 'Calcio 11 (Maschile)::Juniores Nazionali', 'Calcio 11 (Maschile) · Juniores Nazionali'),
  ('staff', 'Juniores Nazionali', null, 'Calcio 11 (Maschile) · Juniores Nazionali'),
  ('category', 'Calcio 11 (Maschile)::Juniores Nazionali', null, 'Calcio 11 (Maschile) · Juniores Nazionali'),
  ('category', 'Juniores Regionali', 'Calcio 11 (Maschile)::Juniores Regionali', 'Calcio 11 (Maschile) · Juniores Regionali'),
  ('staff', 'Juniores Regionali', null, 'Calcio 11 (Maschile) · Juniores Regionali'),
  ('category', 'Calcio 11 (Maschile)::Juniores Regionali', null, 'Calcio 11 (Maschile) · Juniores Regionali'),
  ('category', 'Juniores Provinciali', 'Calcio 11 (Maschile)::Juniores Provinciali', 'Calcio 11 (Maschile) · Juniores Provinciali'),
  ('staff', 'Juniores Provinciali', null, 'Calcio 11 (Maschile) · Juniores Provinciali'),
  ('category', 'Calcio 11 (Maschile)::Juniores Provinciali', null, 'Calcio 11 (Maschile) · Juniores Provinciali'),
  ('category', 'Under 18 Nazionale', 'Calcio 11 (Maschile)::Under 18 Nazionale', 'Calcio 11 (Maschile) · Under 18 Nazionale'),
  ('staff', 'Under 18 Nazionale', null, 'Calcio 11 (Maschile) · Under 18 Nazionale'),
  ('category', 'Calcio 11 (Maschile)::Under 18 Nazionale', null, 'Calcio 11 (Maschile) · Under 18 Nazionale'),
  ('category', 'Under 17 Nazionali', 'Calcio 11 (Maschile)::Under 17 Nazionali', 'Calcio 11 (Maschile) · Under 17 Nazionali'),
  ('staff', 'Under 17 Nazionali', null, 'Calcio 11 (Maschile) · Under 17 Nazionali'),
  ('category', 'Calcio 11 (Maschile)::Under 17 Nazionali', null, 'Calcio 11 (Maschile) · Under 17 Nazionali'),
  ('category', 'Under 17 Regionali', 'Calcio 11 (Maschile)::Under 17 Regionali', 'Calcio 11 (Maschile) · Under 17 Regionali'),
  ('staff', 'Under 17 Regionali', null, 'Calcio 11 (Maschile) · Under 17 Regionali'),
  ('category', 'Calcio 11 (Maschile)::Under 17 Regionali', null, 'Calcio 11 (Maschile) · Under 17 Regionali'),
  ('category', 'Under 17 Provinciali', 'Calcio 11 (Maschile)::Under 17 Provinciali', 'Calcio 11 (Maschile) · Under 17 Provinciali'),
  ('staff', 'Under 17 Provinciali', null, 'Calcio 11 (Maschile) · Under 17 Provinciali'),
  ('category', 'Calcio 11 (Maschile)::Under 17 Provinciali', null, 'Calcio 11 (Maschile) · Under 17 Provinciali'),
  ('category', 'Under 16 Nazionali', 'Calcio 11 (Maschile)::Under 16 Nazionali', 'Calcio 11 (Maschile) · Under 16 Nazionali'),
  ('staff', 'Under 16 Nazionali', null, 'Calcio 11 (Maschile) · Under 16 Nazionali'),
  ('category', 'Calcio 11 (Maschile)::Under 16 Nazionali', null, 'Calcio 11 (Maschile) · Under 16 Nazionali'),
  ('category', 'Under 16 Regionali', 'Calcio 11 (Maschile)::Under 16 Regionali', 'Calcio 11 (Maschile) · Under 16 Regionali'),
  ('staff', 'Under 16 Regionali', null, 'Calcio 11 (Maschile) · Under 16 Regionali'),
  ('category', 'Calcio 11 (Maschile)::Under 16 Regionali', null, 'Calcio 11 (Maschile) · Under 16 Regionali'),
  ('category', 'Under 16 Provinciali', 'Calcio 11 (Maschile)::Under 16 Provinciali', 'Calcio 11 (Maschile) · Under 16 Provinciali'),
  ('staff', 'Under 16 Provinciali', null, 'Calcio 11 (Maschile) · Under 16 Provinciali'),
  ('category', 'Calcio 11 (Maschile)::Under 16 Provinciali', null, 'Calcio 11 (Maschile) · Under 16 Provinciali'),
  ('category', 'Under 15 Nazionali', 'Calcio 11 (Maschile)::Under 15 Nazionali', 'Calcio 11 (Maschile) · Under 15 Nazionali'),
  ('staff', 'Under 15 Nazionali', null, 'Calcio 11 (Maschile) · Under 15 Nazionali'),
  ('category', 'Calcio 11 (Maschile)::Under 15 Nazionali', null, 'Calcio 11 (Maschile) · Under 15 Nazionali'),
  ('category', 'Under 15 Regionali', 'Calcio 11 (Maschile)::Under 15 Regionali', 'Calcio 11 (Maschile) · Under 15 Regionali'),
  ('staff', 'Under 15 Regionali', null, 'Calcio 11 (Maschile) · Under 15 Regionali'),
  ('category', 'Calcio 11 (Maschile)::Under 15 Regionali', null, 'Calcio 11 (Maschile) · Under 15 Regionali'),
  ('category', 'Under 15 Provinciali', 'Calcio 11 (Maschile)::Under 15 Provinciali', 'Calcio 11 (Maschile) · Under 15 Provinciali'),
  ('staff', 'Under 15 Provinciali', null, 'Calcio 11 (Maschile) · Under 15 Provinciali'),
  ('category', 'Calcio 11 (Maschile)::Under 15 Provinciali', null, 'Calcio 11 (Maschile) · Under 15 Provinciali'),
  ('category', 'Calcio 7 (Maschile)::Open Eccellenza', null, 'Calcio 7 (Maschile) · Open Eccellenza'),
  ('staff', 'Calcio 7 (Maschile)::Open Eccellenza', 'Calcio a 7 maschile::CSI — Open Eccellenza', 'Calcio a 7 maschile — CSI — Open Eccellenza'),
  ('category', 'Calcio 7 (Maschile)::Open Serie A', null, 'Calcio 7 (Maschile) · Open Serie A'),
  ('staff', 'Calcio 7 (Maschile)::Open Serie A', 'Calcio a 7 maschile::CSI — Open Serie A', 'Calcio a 7 maschile — CSI — Open Serie A'),
  ('category', 'Calcio 7 (Maschile)::Open Serie B', null, 'Calcio 7 (Maschile) · Open Serie B'),
  ('staff', 'Calcio 7 (Maschile)::Open Serie B', 'Calcio a 7 maschile::CSI — Open Serie B', 'Calcio a 7 maschile — CSI — Open Serie B'),
  ('category', 'Open Serie C1', 'Calcio 7 (Maschile)::Open Serie C1', 'Calcio 7 (Maschile) · Open Serie C1'),
  ('staff', 'Open Serie C1', null, 'Calcio 7 (Maschile) · Open Serie C1'),
  ('category', 'Calcio 7 (Maschile)::Open Serie C1', null, 'Calcio 7 (Maschile) · Open Serie C1'),
  ('category', 'Open Serie C2', 'Calcio 7 (Maschile)::Open Serie C2', 'Calcio 7 (Maschile) · Open Serie C2'),
  ('staff', 'Open Serie C2', null, 'Calcio 7 (Maschile) · Open Serie C2'),
  ('category', 'Calcio 7 (Maschile)::Open Serie C2', null, 'Calcio 7 (Maschile) · Open Serie C2'),
  ('category', 'Open A', 'Calcio 7 (Maschile)::Open A', 'Calcio 7 (Maschile) · Open A'),
  ('staff', 'Open A', null, 'Calcio 7 (Maschile) · Open A'),
  ('category', 'Calcio 7 (Maschile)::Open A', null, 'Calcio 7 (Maschile) · Open A'),
  ('staff', 'Calcio 7 (Maschile)::Open A', 'Calcio a 7 maschile::CSI — Open A', 'Calcio a 7 maschile — CSI — Open A'),
  ('category', 'Open B', 'Calcio 7 (Maschile)::Open B', 'Calcio 7 (Maschile) · Open B'),
  ('staff', 'Open B', null, 'Calcio 7 (Maschile) · Open B'),
  ('category', 'Calcio 7 (Maschile)::Open B', null, 'Calcio 7 (Maschile) · Open B'),
  ('staff', 'Calcio 7 (Maschile)::Open B', 'Calcio a 7 maschile::CSI — Open B', 'Calcio a 7 maschile — CSI — Open B'),
  ('category', 'Open C', 'Calcio 7 (Maschile)::Open C', 'Calcio 7 (Maschile) · Open C'),
  ('staff', 'Open C', null, 'Calcio 7 (Maschile) · Open C'),
  ('category', 'Calcio 7 (Maschile)::Open C', null, 'Calcio 7 (Maschile) · Open C'),
  ('staff', 'Calcio 7 (Maschile)::Open C', 'Calcio a 7 maschile::CSI — Open C', 'Calcio a 7 maschile — CSI — Open C'),
  ('category', 'Open Divisione Unica', 'Calcio 7 (Maschile)::Open Divisione Unica', 'Calcio 7 (Maschile) · Open Divisione Unica'),
  ('staff', 'Open Divisione Unica', null, 'Calcio 7 (Maschile) · Open Divisione Unica'),
  ('category', 'Calcio 7 (Maschile)::Open Divisione Unica', null, 'Calcio 7 (Maschile) · Open Divisione Unica'),
  ('category', 'Top Junior', 'Calcio 7 (Maschile)::Top Junior', 'Calcio 7 (Maschile) · Top Junior'),
  ('staff', 'Top Junior', null, 'Calcio 7 (Maschile) · Top Junior'),
  ('category', 'Calcio 7 (Maschile)::Top Junior', null, 'Calcio 7 (Maschile) · Top Junior'),
  ('category', 'Calcio 7 (Maschile)::Under 19', null, 'Calcio 7 (Maschile) · Under 19'),
  ('category', 'Juniores', 'Calcio 7 (Maschile)::Juniores', 'Calcio 7 (Maschile) · Juniores'),
  ('staff', 'Juniores', null, 'Calcio 7 (Maschile) · Juniores'),
  ('category', 'Calcio 7 (Maschile)::Juniores', null, 'Calcio 7 (Maschile) · Juniores'),
  ('category', 'Calcio 7 (Maschile)::Under 17', null, 'Calcio 7 (Maschile) · Under 17'),
  ('category', 'Under 16', 'Calcio 7 (Maschile)::Under 16', 'Calcio 7 (Maschile) · Under 16'),
  ('staff', 'Under 16', null, 'Calcio 7 (Maschile) · Under 16'),
  ('category', 'Calcio 7 (Maschile)::Under 16', null, 'Calcio 7 (Maschile) · Under 16'),
  ('category', 'Allievi', 'Calcio 7 (Maschile)::Allievi', 'Calcio 7 (Maschile) · Allievi'),
  ('staff', 'Allievi', null, 'Calcio 7 (Maschile) · Allievi'),
  ('category', 'Calcio 7 (Maschile)::Allievi', null, 'Calcio 7 (Maschile) · Allievi'),
  ('category', 'Calcio 7 (Maschile)::Under 15', null, 'Calcio 7 (Maschile) · Under 15'),
  ('category', 'Calcio 5 (Maschile)::Serie A', null, 'Calcio 5 (Maschile) · Serie A'),
  ('staff', 'Calcio 5 (Maschile)::Serie A', 'Calcio a 5 maschile::FIGC-LND — Serie A', 'Calcio a 5 maschile — FIGC-LND — Serie A'),
  ('category', 'Serie A2 Élite', 'Calcio 5 (Maschile)::Serie A2 Élite', 'Calcio 5 (Maschile) · Serie A2 Élite'),
  ('staff', 'Serie A2 Élite', null, 'Calcio 5 (Maschile) · Serie A2 Élite'),
  ('category', 'Calcio 5 (Maschile)::Serie A2 Élite', null, 'Calcio 5 (Maschile) · Serie A2 Élite'),
  ('staff', 'Calcio 5 (Maschile)::Serie A2 Élite', 'Calcio a 5 maschile::FIGC-LND — Serie A2 Élite', 'Calcio a 5 maschile — FIGC-LND — Serie A2 Élite'),
  ('category', 'Serie A2', 'Calcio 5 (Maschile)::Serie A2', 'Calcio 5 (Maschile) · Serie A2'),
  ('staff', 'Serie A2', null, 'Calcio 5 (Maschile) · Serie A2'),
  ('category', 'Calcio 5 (Maschile)::Serie A2', null, 'Calcio 5 (Maschile) · Serie A2'),
  ('staff', 'Calcio 5 (Maschile)::Serie A2', 'Calcio a 5 maschile::FIGC-LND — Serie A2', 'Calcio a 5 maschile — FIGC-LND — Serie A2'),
  ('category', 'Calcio 5 (Maschile)::Serie B', null, 'Calcio 5 (Maschile) · Serie B'),
  ('staff', 'Calcio 5 (Maschile)::Serie B', 'Calcio a 5 maschile::FIGC-LND — Serie B', 'Calcio a 5 maschile — FIGC-LND — Serie B'),
  ('category', 'Serie C1', 'Calcio 5 (Maschile)::Serie C1', 'Calcio 5 (Maschile) · Serie C1'),
  ('staff', 'Serie C1', null, 'Calcio 5 (Maschile) · Serie C1'),
  ('category', 'Calcio 5 (Maschile)::Serie C1', null, 'Calcio 5 (Maschile) · Serie C1'),
  ('staff', 'Calcio 5 (Maschile)::Serie C1', 'Calcio a 5 maschile::FIGC-LND — Serie C1', 'Calcio a 5 maschile — FIGC-LND — Serie C1'),
  ('category', 'Serie C2', 'Calcio 5 (Maschile)::Serie C2', 'Calcio 5 (Maschile) · Serie C2'),
  ('staff', 'Serie C2', null, 'Calcio 5 (Maschile) · Serie C2'),
  ('category', 'Calcio 5 (Maschile)::Serie C2', null, 'Calcio 5 (Maschile) · Serie C2'),
  ('staff', 'Calcio 5 (Maschile)::Serie C2', 'Calcio a 5 maschile::FIGC-LND — Serie C2', 'Calcio a 5 maschile — FIGC-LND — Serie C2'),
  ('category', 'Calcio 5 (Maschile)::Serie D', null, 'Calcio 5 (Maschile) · Serie D'),
  ('staff', 'Calcio 5 (Maschile)::Serie D', 'Calcio a 5 maschile::FIGC-LND — Serie D', 'Calcio a 5 maschile — FIGC-LND — Serie D'),
  ('category', 'Under 21', 'Calcio 5 (Maschile)::Under 21', 'Calcio 5 (Maschile) · Under 21'),
  ('staff', 'Under 21', null, 'Calcio 5 (Maschile) · Under 21'),
  ('category', 'Calcio 5 (Maschile)::Under 21', null, 'Calcio 5 (Maschile) · Under 21'),
  ('category', 'Under 19 Nazionali', 'Calcio 5 (Maschile)::Under 19 Nazionali', 'Calcio 5 (Maschile) · Under 19 Nazionali'),
  ('staff', 'Under 19 Nazionali', null, 'Calcio 5 (Maschile) · Under 19 Nazionali'),
  ('category', 'Calcio 5 (Maschile)::Under 19 Nazionali', null, 'Calcio 5 (Maschile) · Under 19 Nazionali'),
  ('category', 'Under 19 Regionali', 'Calcio 5 (Maschile)::Under 19 Regionali', 'Calcio 5 (Maschile) · Under 19 Regionali'),
  ('staff', 'Under 19 Regionali', null, 'Calcio 5 (Maschile) · Under 19 Regionali'),
  ('category', 'Calcio 5 (Maschile)::Under 19 Regionali', null, 'Calcio 5 (Maschile) · Under 19 Regionali'),
  ('category', 'Calcio 5 (Maschile)::Under 17', null, 'Calcio 5 (Maschile) · Under 17'),
  ('category', 'Calcio 5 (Maschile)::Under 15', null, 'Calcio 5 (Maschile) · Under 15'),
  ('category', 'Serie A Femminile', 'Calcio 11 (Femminile)::Serie A Femminile', 'Calcio 11 (Femminile) · Serie A Femminile'),
  ('staff', 'Serie A Femminile', null, 'Calcio 11 (Femminile) · Serie A Femminile'),
  ('category', 'Calcio 11 (Femminile)::Serie A Femminile', null, 'Calcio 11 (Femminile) · Serie A Femminile'),
  ('staff', 'Calcio 11 (Femminile)::Serie A Femminile', 'Calcio a 11 femminile::FIGC — Serie A Women', 'Calcio a 11 femminile — FIGC — Serie A Women'),
  ('category', 'Serie B Femminile', 'Calcio 11 (Femminile)::Serie B Femminile', 'Calcio 11 (Femminile) · Serie B Femminile'),
  ('staff', 'Serie B Femminile', null, 'Calcio 11 (Femminile) · Serie B Femminile'),
  ('category', 'Calcio 11 (Femminile)::Serie B Femminile', null, 'Calcio 11 (Femminile) · Serie B Femminile'),
  ('staff', 'Calcio 11 (Femminile)::Serie B Femminile', 'Calcio a 11 femminile::FIGC — Serie B', 'Calcio a 11 femminile — FIGC — Serie B'),
  ('category', 'Serie C Femminile', 'Calcio 11 (Femminile)::Serie C Femminile', 'Calcio 11 (Femminile) · Serie C Femminile'),
  ('staff', 'Serie C Femminile', null, 'Calcio 11 (Femminile) · Serie C Femminile'),
  ('category', 'Calcio 11 (Femminile)::Serie C Femminile', null, 'Calcio 11 (Femminile) · Serie C Femminile'),
  ('staff', 'Calcio 11 (Femminile)::Serie C Femminile', 'Calcio a 11 femminile::FIGC-LND — Serie C', 'Calcio a 11 femminile — FIGC-LND — Serie C'),
  ('category', 'Eccellenza Femminile', 'Calcio 11 (Femminile)::Eccellenza Femminile', 'Calcio 11 (Femminile) · Eccellenza Femminile'),
  ('staff', 'Eccellenza Femminile', null, 'Calcio 11 (Femminile) · Eccellenza Femminile'),
  ('category', 'Calcio 11 (Femminile)::Eccellenza Femminile', null, 'Calcio 11 (Femminile) · Eccellenza Femminile'),
  ('staff', 'Calcio 11 (Femminile)::Eccellenza Femminile', 'Calcio a 11 femminile::FIGC-LND — Eccellenza', 'Calcio a 11 femminile — FIGC-LND — Eccellenza'),
  ('category', 'Campionato Primavera 1', 'Calcio 11 (Femminile)::Campionato Primavera 1', 'Calcio 11 (Femminile) · Campionato Primavera 1'),
  ('staff', 'Campionato Primavera 1', null, 'Calcio 11 (Femminile) · Campionato Primavera 1'),
  ('category', 'Calcio 11 (Femminile)::Campionato Primavera 1', null, 'Calcio 11 (Femminile) · Campionato Primavera 1'),
  ('category', 'Campionato Primavera 2', 'Calcio 11 (Femminile)::Campionato Primavera 2', 'Calcio 11 (Femminile) · Campionato Primavera 2'),
  ('staff', 'Campionato Primavera 2', null, 'Calcio 11 (Femminile) · Campionato Primavera 2'),
  ('category', 'Calcio 11 (Femminile)::Campionato Primavera 2', null, 'Calcio 11 (Femminile) · Campionato Primavera 2'),
  ('category', 'Under 17 Femminile', 'Calcio 11 (Femminile)::Under 17 Femminile', 'Calcio 11 (Femminile) · Under 17 Femminile'),
  ('staff', 'Under 17 Femminile', null, 'Calcio 11 (Femminile) · Under 17 Femminile'),
  ('category', 'Calcio 11 (Femminile)::Under 17 Femminile', null, 'Calcio 11 (Femminile) · Under 17 Femminile'),
  ('category', 'Under 15 Femminile', 'Calcio 11 (Femminile)::Under 15 Femminile', 'Calcio 11 (Femminile) · Under 15 Femminile'),
  ('staff', 'Under 15 Femminile', null, 'Calcio 11 (Femminile) · Under 15 Femminile'),
  ('category', 'Calcio 11 (Femminile)::Under 15 Femminile', null, 'Calcio 11 (Femminile) · Under 15 Femminile'),
  ('category', 'Calcio 7 (Femminile)::Open Eccellenza', null, 'Calcio 7 (Femminile) · Open Eccellenza'),
  ('staff', 'Calcio 7 (Femminile)::Open Eccellenza', 'Calcio a 7 femminile::CSI — Open Eccellenza', 'Calcio a 7 femminile — CSI — Open Eccellenza'),
  ('category', 'Calcio 7 (Femminile)::Open Serie A', null, 'Calcio 7 (Femminile) · Open Serie A'),
  ('category', 'Calcio 7 (Femminile)::Open Serie B', null, 'Calcio 7 (Femminile) · Open Serie B'),
  ('category', 'Calcio 7 (Femminile)::Under 19', null, 'Calcio 7 (Femminile) · Under 19'),
  ('category', 'Calcio 7 (Femminile)::Under 17', null, 'Calcio 7 (Femminile) · Under 17'),
  ('category', 'Calcio 7 (Femminile)::Under 15', null, 'Calcio 7 (Femminile) · Under 15'),
  ('category', 'Calcio 5 (Femminile)::Serie A', null, 'Calcio 5 (Femminile) · Serie A'),
  ('staff', 'Calcio 5 (Femminile)::Serie A', 'Calcio a 5 femminile::FIGC-LND — Serie A', 'Calcio a 5 femminile — FIGC-LND — Serie A'),
  ('category', 'Calcio 5 (Femminile)::Serie B', null, 'Calcio 5 (Femminile) · Serie B'),
  ('staff', 'Calcio 5 (Femminile)::Serie B', 'Calcio a 5 femminile::FIGC-LND — Serie B', 'Calcio a 5 femminile — FIGC-LND — Serie B'),
  ('category', 'Calcio 5 (Femminile)::Serie C', null, 'Calcio 5 (Femminile) · Serie C'),
  ('staff', 'Calcio 5 (Femminile)::Serie C', 'Calcio a 5 femminile::FIGC-LND — Serie C / Campionato regionale', 'Calcio a 5 femminile — FIGC-LND — Serie C / Campionato regionale'),
  ('category', 'Calcio 5 (Femminile)::Serie D', null, 'Calcio 5 (Femminile) · Serie D'),
  ('staff', 'Calcio 5 (Femminile)::Serie D', 'Calcio a 5 femminile::FIGC-LND — Serie D', 'Calcio a 5 femminile — FIGC-LND — Serie D'),
  ('category', 'Calcio 5 (Femminile)::Under 19', null, 'Calcio 5 (Femminile) · Under 19'),
  ('category', 'Calcio 5 (Femminile)::Under 17', null, 'Calcio 5 (Femminile) · Under 17'),
  ('category', 'Calcio 5 (Femminile)::Under 15', null, 'Calcio 5 (Femminile) · Under 15'),
  ('category', 'Calcio a 11 maschile::Qualsiasi', null, 'Calcio a 11 maschile — Qualsiasi'),
  ('category', 'FIGC — Under 15 nazionale Serie A e B', 'Calcio a 11 maschile::FIGC — Under 15 nazionale Serie A e B', 'Calcio a 11 maschile — FIGC — Under 15 nazionale Serie A e B'),
  ('staff', 'FIGC — Under 15 nazionale Serie A e B', null, 'Calcio a 11 maschile — FIGC — Under 15 nazionale Serie A e B'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 15 nazionale Serie A e B', null, 'Calcio a 11 maschile — FIGC — Under 15 nazionale Serie A e B'),
  ('category', 'FIGC — Under 15 nazionale Serie C', 'Calcio a 11 maschile::FIGC — Under 15 nazionale Serie C', 'Calcio a 11 maschile — FIGC — Under 15 nazionale Serie C'),
  ('staff', 'FIGC — Under 15 nazionale Serie C', null, 'Calcio a 11 maschile — FIGC — Under 15 nazionale Serie C'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 15 nazionale Serie C', null, 'Calcio a 11 maschile — FIGC — Under 15 nazionale Serie C'),
  ('category', 'FIGC — Under 15 regionale Élite', 'Calcio a 11 maschile::FIGC — Under 15 regionale Élite', 'Calcio a 11 maschile — FIGC — Under 15 regionale Élite'),
  ('staff', 'FIGC — Under 15 regionale Élite', null, 'Calcio a 11 maschile — FIGC — Under 15 regionale Élite'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 15 regionale Élite', null, 'Calcio a 11 maschile — FIGC — Under 15 regionale Élite'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 15 regionale', null, 'Calcio a 11 maschile — FIGC — Under 15 regionale'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 15 provinciale / interprovinciale', null, 'Calcio a 11 maschile — FIGC — Under 15 provinciale / interprovinciale'),
  ('category', 'FIGC — Under 16 nazionale Serie A e B', 'Calcio a 11 maschile::FIGC — Under 16 nazionale Serie A e B', 'Calcio a 11 maschile — FIGC — Under 16 nazionale Serie A e B'),
  ('staff', 'FIGC — Under 16 nazionale Serie A e B', null, 'Calcio a 11 maschile — FIGC — Under 16 nazionale Serie A e B'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 16 nazionale Serie A e B', null, 'Calcio a 11 maschile — FIGC — Under 16 nazionale Serie A e B'),
  ('category', 'FIGC — Under 16 nazionale Serie C', 'Calcio a 11 maschile::FIGC — Under 16 nazionale Serie C', 'Calcio a 11 maschile — FIGC — Under 16 nazionale Serie C'),
  ('staff', 'FIGC — Under 16 nazionale Serie C', null, 'Calcio a 11 maschile — FIGC — Under 16 nazionale Serie C'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 16 nazionale Serie C', null, 'Calcio a 11 maschile — FIGC — Under 16 nazionale Serie C'),
  ('category', 'FIGC — Under 16 regionale', 'Calcio a 11 maschile::FIGC — Under 16 regionale', 'Calcio a 11 maschile — FIGC — Under 16 regionale'),
  ('staff', 'FIGC — Under 16 regionale', null, 'Calcio a 11 maschile — FIGC — Under 16 regionale'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 16 regionale', null, 'Calcio a 11 maschile — FIGC — Under 16 regionale'),
  ('category', 'FIGC — Under 16 provinciale / interprovinciale', 'Calcio a 11 maschile::FIGC — Under 16 provinciale / interprovinciale', 'Calcio a 11 maschile — FIGC — Under 16 provinciale / interprovinciale'),
  ('staff', 'FIGC — Under 16 provinciale / interprovinciale', null, 'Calcio a 11 maschile — FIGC — Under 16 provinciale / interprovinciale'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 16 provinciale / interprovinciale', null, 'Calcio a 11 maschile — FIGC — Under 16 provinciale / interprovinciale'),
  ('category', 'FIGC — Under 17 nazionale Serie A e B', 'Calcio a 11 maschile::FIGC — Under 17 nazionale Serie A e B', 'Calcio a 11 maschile — FIGC — Under 17 nazionale Serie A e B'),
  ('staff', 'FIGC — Under 17 nazionale Serie A e B', null, 'Calcio a 11 maschile — FIGC — Under 17 nazionale Serie A e B'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 17 nazionale Serie A e B', null, 'Calcio a 11 maschile — FIGC — Under 17 nazionale Serie A e B'),
  ('category', 'FIGC — Under 17 nazionale Serie C', 'Calcio a 11 maschile::FIGC — Under 17 nazionale Serie C', 'Calcio a 11 maschile — FIGC — Under 17 nazionale Serie C'),
  ('staff', 'FIGC — Under 17 nazionale Serie C', null, 'Calcio a 11 maschile — FIGC — Under 17 nazionale Serie C'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 17 nazionale Serie C', null, 'Calcio a 11 maschile — FIGC — Under 17 nazionale Serie C'),
  ('category', 'FIGC — Under 17 regionale Élite', 'Calcio a 11 maschile::FIGC — Under 17 regionale Élite', 'Calcio a 11 maschile — FIGC — Under 17 regionale Élite'),
  ('staff', 'FIGC — Under 17 regionale Élite', null, 'Calcio a 11 maschile — FIGC — Under 17 regionale Élite'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 17 regionale Élite', null, 'Calcio a 11 maschile — FIGC — Under 17 regionale Élite'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 17 regionale', null, 'Calcio a 11 maschile — FIGC — Under 17 regionale'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 17 provinciale / interprovinciale', null, 'Calcio a 11 maschile — FIGC — Under 17 provinciale / interprovinciale'),
  ('category', 'FIGC — Under 18 nazionale professionisti', 'Calcio a 11 maschile::FIGC — Under 18 nazionale professionisti', 'Calcio a 11 maschile — FIGC — Under 18 nazionale professionisti'),
  ('staff', 'FIGC — Under 18 nazionale professionisti', null, 'Calcio a 11 maschile — FIGC — Under 18 nazionale professionisti'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 18 nazionale professionisti', null, 'Calcio a 11 maschile — FIGC — Under 18 nazionale professionisti'),
  ('category', 'FIGC — Under 18 regionale', 'Calcio a 11 maschile::FIGC — Under 18 regionale', 'Calcio a 11 maschile — FIGC — Under 18 regionale'),
  ('staff', 'FIGC — Under 18 regionale', null, 'Calcio a 11 maschile — FIGC — Under 18 regionale'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 18 regionale', null, 'Calcio a 11 maschile — FIGC — Under 18 regionale'),
  ('category', 'FIGC-LND — Juniores Under 19 nazionale', 'Calcio a 11 maschile::FIGC-LND — Juniores Under 19 nazionale', 'Calcio a 11 maschile — FIGC-LND — Juniores Under 19 nazionale'),
  ('staff', 'FIGC-LND — Juniores Under 19 nazionale', null, 'Calcio a 11 maschile — FIGC-LND — Juniores Under 19 nazionale'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Juniores Under 19 nazionale', null, 'Calcio a 11 maschile — FIGC-LND — Juniores Under 19 nazionale'),
  ('category', 'FIGC-LND — Juniores Under 19 regionale Élite', 'Calcio a 11 maschile::FIGC-LND — Juniores Under 19 regionale Élite', 'Calcio a 11 maschile — FIGC-LND — Juniores Under 19 regionale Élite'),
  ('staff', 'FIGC-LND — Juniores Under 19 regionale Élite', null, 'Calcio a 11 maschile — FIGC-LND — Juniores Under 19 regionale Élite'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Juniores Under 19 regionale Élite', null, 'Calcio a 11 maschile — FIGC-LND — Juniores Under 19 regionale Élite'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Juniores Under 19 regionale', null, 'Calcio a 11 maschile — FIGC-LND — Juniores Under 19 regionale'),
  ('category', 'FIGC-LND — Juniores Under 19 provinciale / interprovinciale', 'Calcio a 11 maschile::FIGC-LND — Juniores Under 19 provinciale / interprovinciale', 'Calcio a 11 maschile — FIGC-LND — Juniores Under 19 provinciale / interprovinciale'),
  ('staff', 'FIGC-LND — Juniores Under 19 provinciale / interprovinciale', null, 'Calcio a 11 maschile — FIGC-LND — Juniores Under 19 provinciale / interprovinciale'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Juniores Under 19 provinciale / interprovinciale', null, 'Calcio a 11 maschile — FIGC-LND — Juniores Under 19 provinciale / interprovinciale'),
  ('category', 'FIGC — Primavera 1', 'Calcio a 11 maschile::FIGC — Primavera 1', 'Calcio a 11 maschile — FIGC — Primavera 1'),
  ('staff', 'FIGC — Primavera 1', null, 'Calcio a 11 maschile — FIGC — Primavera 1'),
  ('category', 'Calcio a 11 maschile::FIGC — Primavera 1', null, 'Calcio a 11 maschile — FIGC — Primavera 1'),
  ('category', 'FIGC — Primavera 2', 'Calcio a 11 maschile::FIGC — Primavera 2', 'Calcio a 11 maschile — FIGC — Primavera 2'),
  ('staff', 'FIGC — Primavera 2', null, 'Calcio a 11 maschile — FIGC — Primavera 2'),
  ('category', 'Calcio a 11 maschile::FIGC — Primavera 2', null, 'Calcio a 11 maschile — FIGC — Primavera 2'),
  ('category', 'FIGC — Primavera 3', 'Calcio a 11 maschile::FIGC — Primavera 3', 'Calcio a 11 maschile — FIGC — Primavera 3'),
  ('staff', 'FIGC — Primavera 3', null, 'Calcio a 11 maschile — FIGC — Primavera 3'),
  ('category', 'Calcio a 11 maschile::FIGC — Primavera 3', null, 'Calcio a 11 maschile — FIGC — Primavera 3'),
  ('category', 'FIGC — Primavera 4', 'Calcio a 11 maschile::FIGC — Primavera 4', 'Calcio a 11 maschile — FIGC — Primavera 4'),
  ('staff', 'FIGC — Primavera 4', null, 'Calcio a 11 maschile — FIGC — Primavera 4'),
  ('category', 'Calcio a 11 maschile::FIGC — Primavera 4', null, 'Calcio a 11 maschile — FIGC — Primavera 4'),
  ('category', 'Calcio a 11 maschile::CSI — Under 15', null, 'Calcio a 11 maschile — CSI — Under 15'),
  ('category', 'Calcio a 11 maschile::CSI — Under 16', null, 'Calcio a 11 maschile — CSI — Under 16'),
  ('category', 'Calcio a 11 maschile::CSI — Under 17', null, 'Calcio a 11 maschile — CSI — Under 17'),
  ('category', 'Calcio a 11 maschile::CSI — Under 18', null, 'Calcio a 11 maschile — CSI — Under 18'),
  ('category', 'Calcio a 11 maschile::CSI — Under 20', null, 'Calcio a 11 maschile — CSI — Under 20'),
  ('category', 'Calcio a 11 maschile::CSI — Under 22', null, 'Calcio a 11 maschile — CSI — Under 22'),
  ('category', 'FIGC — Serie C — Nazionale', 'Calcio a 11 maschile::FIGC — Serie C — Nazionale', 'Calcio a 11 maschile — FIGC — Serie C'),
  ('staff', 'FIGC — Serie C — Nazionale', null, 'Calcio a 11 maschile — FIGC — Serie C'),
  ('category', 'Calcio a 11 maschile::FIGC — Serie C — Nazionale', null, 'Calcio a 11 maschile — FIGC — Serie C'),
  ('category', 'FIGC-LND — Serie D — Nazionale', 'Calcio a 11 maschile::FIGC-LND — Serie D — Nazionale', 'Calcio a 11 maschile — FIGC-LND — Serie D'),
  ('staff', 'FIGC-LND — Serie D — Nazionale', null, 'Calcio a 11 maschile — FIGC-LND — Serie D'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Serie D — Nazionale', null, 'Calcio a 11 maschile — FIGC-LND — Serie D'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Eccellenza — Regionale', null, 'Calcio a 11 maschile — FIGC-LND — Eccellenza'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Promozione — Regionale', null, 'Calcio a 11 maschile — FIGC-LND — Promozione'),
  ('category', 'FIGC-LND — Prima Categoria — Regionale', 'Calcio a 11 maschile::FIGC-LND — Prima Categoria — Regionale', 'Calcio a 11 maschile — FIGC-LND — Prima Categoria'),
  ('staff', 'FIGC-LND — Prima Categoria — Regionale', null, 'Calcio a 11 maschile — FIGC-LND — Prima Categoria'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Prima Categoria — Regionale', null, 'Calcio a 11 maschile — FIGC-LND — Prima Categoria'),
  ('category', 'FIGC-LND — Seconda Categoria — Territoriale', 'Calcio a 11 maschile::FIGC-LND — Seconda Categoria — Territoriale', 'Calcio a 11 maschile — FIGC-LND — Seconda Categoria'),
  ('staff', 'FIGC-LND — Seconda Categoria — Territoriale', null, 'Calcio a 11 maschile — FIGC-LND — Seconda Categoria'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Seconda Categoria — Territoriale', null, 'Calcio a 11 maschile — FIGC-LND — Seconda Categoria'),
  ('category', 'FIGC-LND — Terza Categoria — Territoriale', 'Calcio a 11 maschile::FIGC-LND — Terza Categoria — Territoriale', 'Calcio a 11 maschile — FIGC-LND — Terza Categoria'),
  ('staff', 'FIGC-LND — Terza Categoria — Territoriale', null, 'Calcio a 11 maschile — FIGC-LND — Terza Categoria'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Terza Categoria — Territoriale', null, 'Calcio a 11 maschile — FIGC-LND — Terza Categoria'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Amatori', null, 'Calcio a 11 maschile — FIGC-LND — Amatori'),
  ('staff', 'Calcio a 11 maschile::FIGC-LND — Amatori', null, 'Calcio a 11 maschile — FIGC-LND — Amatori'),
  ('category', 'Calcio a 11 maschile::CSI — Open Eccellenza', null, 'Calcio a 11 maschile — CSI — Open Eccellenza'),
  ('staff', 'Calcio a 11 maschile::CSI — Open Eccellenza', null, 'Calcio a 11 maschile — CSI — Open Eccellenza'),
  ('category', 'Calcio a 11 maschile::CSI — Open A', null, 'Calcio a 11 maschile — CSI — Open A'),
  ('staff', 'Calcio a 11 maschile::CSI — Open A', null, 'Calcio a 11 maschile — CSI — Open A'),
  ('category', 'Calcio a 11 maschile::CSI — Open B', null, 'Calcio a 11 maschile — CSI — Open B'),
  ('staff', 'Calcio a 11 maschile::CSI — Open B', null, 'Calcio a 11 maschile — CSI — Open B'),
  ('category', 'CSI — Master', 'Calcio a 11 maschile::CSI — Master', 'Calcio a 11 maschile — CSI — Master'),
  ('staff', 'CSI — Master', null, 'Calcio a 11 maschile — CSI — Master'),
  ('category', 'Calcio a 11 maschile::CSI — Master', null, 'Calcio a 11 maschile — CSI — Master'),
  ('staff', 'Calcio a 11 maschile::CSI — Master', null, 'Calcio a 11 maschile — CSI — Master'),
  ('category', 'UISP — Serie A1', 'Calcio a 11 maschile::UISP — Serie A1', 'Calcio a 11 maschile — UISP — Serie A1'),
  ('staff', 'UISP — Serie A1', null, 'Calcio a 11 maschile — UISP — Serie A1'),
  ('category', 'Calcio a 11 maschile::UISP — Serie A1', null, 'Calcio a 11 maschile — UISP — Serie A1'),
  ('staff', 'Calcio a 11 maschile::UISP — Serie A1', null, 'Calcio a 11 maschile — UISP — Serie A1'),
  ('category', 'UISP — Serie A2', 'Calcio a 11 maschile::UISP — Serie A2', 'Calcio a 11 maschile — UISP — Serie A2'),
  ('staff', 'UISP — Serie A2', null, 'Calcio a 11 maschile — UISP — Serie A2'),
  ('category', 'Calcio a 11 maschile::UISP — Serie A2', null, 'Calcio a 11 maschile — UISP — Serie A2'),
  ('staff', 'Calcio a 11 maschile::UISP — Serie A2', null, 'Calcio a 11 maschile — UISP — Serie A2'),
  ('category', 'Calcio a 11 maschile::Altra categoria', null, 'Calcio a 11 maschile — Altra categoria'),
  ('staff', 'Calcio a 11 maschile::Altra categoria', null, 'Calcio a 11 maschile — Altra categoria'),
  ('category', 'Calcio a 8 maschile::Qualsiasi', null, 'Calcio a 8 maschile — Qualsiasi'),
  ('category', 'Calcio a 8 maschile::AiCS — Pro League Youth Under 15', null, 'Calcio a 8 maschile — AiCS — Pro League Youth Under 15'),
  ('category', 'Calcio a 8 maschile::AiCS — Pro League Youth Under 17', null, 'Calcio a 8 maschile — AiCS — Pro League Youth Under 17'),
  ('category', 'AiCS — Pro League Youth Under 19', 'Calcio a 8 maschile::AiCS — Pro League Youth Under 19', 'Calcio a 8 maschile — AiCS — Pro League Youth Under 19'),
  ('staff', 'AiCS — Pro League Youth Under 19', null, 'Calcio a 8 maschile — AiCS — Pro League Youth Under 19'),
  ('category', 'Calcio a 8 maschile::AiCS — Pro League Youth Under 19', null, 'Calcio a 8 maschile — AiCS — Pro League Youth Under 19'),
  ('category', 'AiCS — Pro League Youth Under 21', 'Calcio a 8 maschile::AiCS — Pro League Youth Under 21', 'Calcio a 8 maschile — AiCS — Pro League Youth Under 21'),
  ('staff', 'AiCS — Pro League Youth Under 21', null, 'Calcio a 8 maschile — AiCS — Pro League Youth Under 21'),
  ('category', 'Calcio a 8 maschile::AiCS — Pro League Youth Under 21', null, 'Calcio a 8 maschile — AiCS — Pro League Youth Under 21'),
  ('category', 'Lega Calcio a 8 — Serie A', 'Calcio a 8 maschile::Lega Calcio a 8 — Serie A', 'Calcio a 8 maschile — Lega Calcio a 8 — Serie A'),
  ('staff', 'Lega Calcio a 8 — Serie A', null, 'Calcio a 8 maschile — Lega Calcio a 8 — Serie A'),
  ('category', 'Calcio a 8 maschile::Lega Calcio a 8 — Serie A', null, 'Calcio a 8 maschile — Lega Calcio a 8 — Serie A'),
  ('staff', 'Calcio a 8 maschile::Lega Calcio a 8 — Serie A', null, 'Calcio a 8 maschile — Lega Calcio a 8 — Serie A'),
  ('category', 'Lega Calcio a 8 — Serie A2', 'Calcio a 8 maschile::Lega Calcio a 8 — Serie A2', 'Calcio a 8 maschile — Lega Calcio a 8 — Serie A2'),
  ('staff', 'Lega Calcio a 8 — Serie A2', null, 'Calcio a 8 maschile — Lega Calcio a 8 — Serie A2'),
  ('category', 'Calcio a 8 maschile::Lega Calcio a 8 — Serie A2', null, 'Calcio a 8 maschile — Lega Calcio a 8 — Serie A2'),
  ('staff', 'Calcio a 8 maschile::Lega Calcio a 8 — Serie A2', null, 'Calcio a 8 maschile — Lega Calcio a 8 — Serie A2'),
  ('category', 'Lega Calcio a 8 — Serie B', 'Calcio a 8 maschile::Lega Calcio a 8 — Serie B', 'Calcio a 8 maschile — Lega Calcio a 8 — Serie B'),
  ('staff', 'Lega Calcio a 8 — Serie B', null, 'Calcio a 8 maschile — Lega Calcio a 8 — Serie B'),
  ('category', 'Calcio a 8 maschile::Lega Calcio a 8 — Serie B', null, 'Calcio a 8 maschile — Lega Calcio a 8 — Serie B'),
  ('staff', 'Calcio a 8 maschile::Lega Calcio a 8 — Serie B', null, 'Calcio a 8 maschile — Lega Calcio a 8 — Serie B'),
  ('category', 'Lega Calcio a 8 — Over 35', 'Calcio a 8 maschile::Lega Calcio a 8 — Over 35', 'Calcio a 8 maschile — Lega Calcio a 8 — Over 35'),
  ('staff', 'Lega Calcio a 8 — Over 35', null, 'Calcio a 8 maschile — Lega Calcio a 8 — Over 35'),
  ('category', 'Calcio a 8 maschile::Lega Calcio a 8 — Over 35', null, 'Calcio a 8 maschile — Lega Calcio a 8 — Over 35'),
  ('category', 'Pro League UP — Open', 'Calcio a 8 maschile::Pro League UP — Open', 'Calcio a 8 maschile — Pro League UP — Open'),
  ('staff', 'Pro League UP — Open', null, 'Calcio a 8 maschile — Pro League UP — Open'),
  ('category', 'Calcio a 8 maschile::Pro League UP — Open', null, 'Calcio a 8 maschile — Pro League UP — Open'),
  ('category', 'Calcio a 8 maschile::FIGC-LND — Amatori', null, 'Calcio a 8 maschile — FIGC-LND — Amatori'),
  ('category', 'Calcio a 8 maschile::UISP', null, 'Calcio a 8 maschile — UISP'),
  ('staff', 'Calcio a 8 maschile::UISP', null, 'Calcio a 8 maschile — UISP'),
  ('category', 'AiCS', 'Calcio a 8 maschile::AiCS', 'Calcio a 8 maschile — AiCS'),
  ('staff', 'AiCS', null, 'Calcio a 8 maschile — AiCS'),
  ('category', 'Calcio a 8 maschile::AiCS', null, 'Calcio a 8 maschile — AiCS'),
  ('category', 'ASI', 'Calcio a 8 maschile::ASI', 'Calcio a 8 maschile — ASI'),
  ('staff', 'ASI', null, 'Calcio a 8 maschile — ASI'),
  ('category', 'Calcio a 8 maschile::ASI', null, 'Calcio a 8 maschile — ASI'),
  ('staff', 'Calcio a 8 maschile::ASI', null, 'Calcio a 8 maschile — ASI'),
  ('category', 'Calcio a 8 maschile::Altra categoria', null, 'Calcio a 8 maschile — Altra categoria'),
  ('staff', 'Calcio a 8 maschile::Altra categoria', null, 'Calcio a 8 maschile — Altra categoria'),
  ('category', 'Calcio a 7 maschile::Qualsiasi', null, 'Calcio a 7 maschile — Qualsiasi'),
  ('category', 'Calcio a 7 maschile::CSI — Under 15', null, 'Calcio a 7 maschile — CSI — Under 15'),
  ('category', 'Calcio a 7 maschile::CSI — Under 16', null, 'Calcio a 7 maschile — CSI — Under 16'),
  ('category', 'Calcio a 7 maschile::CSI — Under 17', null, 'Calcio a 7 maschile — CSI — Under 17'),
  ('category', 'Calcio a 7 maschile::CSI — Under 18', null, 'Calcio a 7 maschile — CSI — Under 18'),
  ('category', 'Calcio a 7 maschile::CSI — Under 20', null, 'Calcio a 7 maschile — CSI — Under 20'),
  ('category', 'Calcio a 7 maschile::CSI — Under 22', null, 'Calcio a 7 maschile — CSI — Under 22'),
  ('category', 'CSI — Allievi', 'Calcio a 7 maschile::CSI — Allievi', 'Calcio a 7 maschile — CSI — Allievi'),
  ('staff', 'CSI — Allievi', null, 'Calcio a 7 maschile — CSI — Allievi'),
  ('category', 'Calcio a 7 maschile::CSI — Allievi', null, 'Calcio a 7 maschile — CSI — Allievi'),
  ('category', 'Calcio a 7 maschile::CSI — Juniores', null, 'Calcio a 7 maschile — CSI — Juniores'),
  ('category', 'CSI — Top Junior', 'Calcio a 7 maschile::CSI — Top Junior', 'Calcio a 7 maschile — CSI — Top Junior'),
  ('staff', 'CSI — Top Junior', null, 'Calcio a 7 maschile — CSI — Top Junior'),
  ('category', 'Calcio a 7 maschile::CSI — Top Junior', null, 'Calcio a 7 maschile — CSI — Top Junior'),
  ('category', 'Calcio a 7 maschile::FIGC-LND — Amatori', null, 'Calcio a 7 maschile — FIGC-LND — Amatori'),
  ('staff', 'Calcio a 7 maschile::FIGC-LND — Amatori', null, 'Calcio a 7 maschile — FIGC-LND — Amatori'),
  ('category', 'CSI — Open / Amatori', 'Calcio a 7 maschile::CSI — Open / Amatori', 'Calcio a 7 maschile — CSI — Open / Amatori'),
  ('staff', 'CSI — Open / Amatori', null, 'Calcio a 7 maschile — CSI — Open / Amatori'),
  ('category', 'Calcio a 7 maschile::CSI — Open / Amatori', null, 'Calcio a 7 maschile — CSI — Open / Amatori'),
  ('staff', 'Calcio a 7 maschile::CSI — Open / Amatori', null, 'Calcio a 7 maschile — CSI — Open / Amatori'),
  ('category', 'Calcio a 7 maschile::CSI — Open Eccellenza', null, 'Calcio a 7 maschile — CSI — Open Eccellenza'),
  ('staff', 'Calcio a 7 maschile::CSI — Open Eccellenza', null, 'Calcio a 7 maschile — CSI — Open Eccellenza'),
  ('category', 'Calcio a 7 maschile::CSI — Open A', null, 'Calcio a 7 maschile — CSI — Open A'),
  ('staff', 'Calcio a 7 maschile::CSI — Open A', null, 'Calcio a 7 maschile — CSI — Open A'),
  ('category', 'Calcio a 7 maschile::CSI — Open B', null, 'Calcio a 7 maschile — CSI — Open B'),
  ('staff', 'Calcio a 7 maschile::CSI — Open B', null, 'Calcio a 7 maschile — CSI — Open B'),
  ('category', 'CSI — Open C', 'Calcio a 7 maschile::CSI — Open C', 'Calcio a 7 maschile — CSI — Open C'),
  ('staff', 'CSI — Open C', null, 'Calcio a 7 maschile — CSI — Open C'),
  ('category', 'Calcio a 7 maschile::CSI — Open C', null, 'Calcio a 7 maschile — CSI — Open C'),
  ('staff', 'Calcio a 7 maschile::CSI — Open C', null, 'Calcio a 7 maschile — CSI — Open C'),
  ('category', 'CSI — Open Serie A', 'Calcio a 7 maschile::CSI — Open Serie A', 'Calcio a 7 maschile — CSI — Open Serie A'),
  ('staff', 'CSI — Open Serie A', null, 'Calcio a 7 maschile — CSI — Open Serie A'),
  ('category', 'Calcio a 7 maschile::CSI — Open Serie A', null, 'Calcio a 7 maschile — CSI — Open Serie A'),
  ('staff', 'Calcio a 7 maschile::CSI — Open Serie A', null, 'Calcio a 7 maschile — CSI — Open Serie A'),
  ('category', 'CSI — Open Serie B', 'Calcio a 7 maschile::CSI — Open Serie B', 'Calcio a 7 maschile — CSI — Open Serie B'),
  ('staff', 'CSI — Open Serie B', null, 'Calcio a 7 maschile — CSI — Open Serie B'),
  ('category', 'Calcio a 7 maschile::CSI — Open Serie B', null, 'Calcio a 7 maschile — CSI — Open Serie B'),
  ('staff', 'Calcio a 7 maschile::CSI — Open Serie B', null, 'Calcio a 7 maschile — CSI — Open Serie B'),
  ('category', 'CSI — Open Serie C', 'Calcio a 7 maschile::CSI — Open Serie C', 'Calcio a 7 maschile — CSI — Open Serie C'),
  ('staff', 'CSI — Open Serie C', null, 'Calcio a 7 maschile — CSI — Open Serie C'),
  ('category', 'Calcio a 7 maschile::CSI — Open Serie C', null, 'Calcio a 7 maschile — CSI — Open Serie C'),
  ('staff', 'Calcio a 7 maschile::CSI — Open Serie C', null, 'Calcio a 7 maschile — CSI — Open Serie C'),
  ('category', 'CSI — Open Golden League', 'Calcio a 7 maschile::CSI — Open Golden League', 'Calcio a 7 maschile — CSI — Open Golden League'),
  ('staff', 'CSI — Open Golden League', null, 'Calcio a 7 maschile — CSI — Open Golden League'),
  ('category', 'Calcio a 7 maschile::CSI — Open Golden League', null, 'Calcio a 7 maschile — CSI — Open Golden League'),
  ('staff', 'Calcio a 7 maschile::CSI — Open Golden League', null, 'Calcio a 7 maschile — CSI — Open Golden League'),
  ('category', 'CSI — Open Silver League', 'Calcio a 7 maschile::CSI — Open Silver League', 'Calcio a 7 maschile — CSI — Open Silver League'),
  ('staff', 'CSI — Open Silver League', null, 'Calcio a 7 maschile — CSI — Open Silver League'),
  ('category', 'Calcio a 7 maschile::CSI — Open Silver League', null, 'Calcio a 7 maschile — CSI — Open Silver League'),
  ('staff', 'Calcio a 7 maschile::CSI — Open Silver League', null, 'Calcio a 7 maschile — CSI — Open Silver League'),
  ('category', 'CSI — Open Bronze League', 'Calcio a 7 maschile::CSI — Open Bronze League', 'Calcio a 7 maschile — CSI — Open Bronze League'),
  ('staff', 'CSI — Open Bronze League', null, 'Calcio a 7 maschile — CSI — Open Bronze League'),
  ('category', 'Calcio a 7 maschile::CSI — Open Bronze League', null, 'Calcio a 7 maschile — CSI — Open Bronze League'),
  ('staff', 'Calcio a 7 maschile::CSI — Open Bronze League', null, 'Calcio a 7 maschile — CSI — Open Bronze League'),
  ('category', 'CSI — Master Senior', 'Calcio a 7 maschile::CSI — Master Senior', 'Calcio a 7 maschile — CSI — Master Senior'),
  ('staff', 'CSI — Master Senior', null, 'Calcio a 7 maschile — CSI — Master Senior'),
  ('category', 'Calcio a 7 maschile::CSI — Master Senior', null, 'Calcio a 7 maschile — CSI — Master Senior'),
  ('staff', 'Calcio a 7 maschile::CSI — Master Senior', null, 'Calcio a 7 maschile — CSI — Master Senior'),
  ('category', 'Calcio a 7 maschile::Altra categoria', null, 'Calcio a 7 maschile — Altra categoria'),
  ('staff', 'Calcio a 7 maschile::Altra categoria', null, 'Calcio a 7 maschile — Altra categoria'),
  ('category', 'Calcio a 5 maschile::Qualsiasi', null, 'Calcio a 5 maschile — Qualsiasi'),
  ('category', 'Calcio a 5 maschile::FIGC — Under 15 regionale', null, 'Calcio a 5 maschile — FIGC — Under 15 regionale'),
  ('category', 'Calcio a 5 maschile::FIGC — Under 15 provinciale / interprovinciale', null, 'Calcio a 5 maschile — FIGC — Under 15 provinciale / interprovinciale'),
  ('category', 'Calcio a 5 maschile::FIGC — Under 17 regionale', null, 'Calcio a 5 maschile — FIGC — Under 17 regionale'),
  ('category', 'Calcio a 5 maschile::FIGC — Under 17 provinciale / interprovinciale', null, 'Calcio a 5 maschile — FIGC — Under 17 provinciale / interprovinciale'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Under 19 nazionale', null, 'Calcio a 5 maschile — FIGC-LND — Under 19 nazionale'),
  ('category', 'FIGC-LND — Under 19 regionale', 'Calcio a 5 maschile::FIGC-LND — Under 19 regionale', 'Calcio a 5 maschile — FIGC-LND — Under 19 regionale'),
  ('staff', 'FIGC-LND — Under 19 regionale', null, 'Calcio a 5 maschile — FIGC-LND — Under 19 regionale'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Under 19 regionale', null, 'Calcio a 5 maschile — FIGC-LND — Under 19 regionale'),
  ('category', 'FIGC-LND — Under 21 regionale', 'Calcio a 5 maschile::FIGC-LND — Under 21 regionale', 'Calcio a 5 maschile — FIGC-LND — Under 21 regionale'),
  ('staff', 'FIGC-LND — Under 21 regionale', null, 'Calcio a 5 maschile — FIGC-LND — Under 21 regionale'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Under 21 regionale', null, 'Calcio a 5 maschile — FIGC-LND — Under 21 regionale'),
  ('category', 'Calcio a 5 maschile::AiCS — Pro League Youth Under 15', null, 'Calcio a 5 maschile — AiCS — Pro League Youth Under 15'),
  ('category', 'AiCS — Pro League Youth Under 16', 'Calcio a 5 maschile::AiCS — Pro League Youth Under 16', 'Calcio a 5 maschile — AiCS — Pro League Youth Under 16'),
  ('staff', 'AiCS — Pro League Youth Under 16', null, 'Calcio a 5 maschile — AiCS — Pro League Youth Under 16'),
  ('category', 'Calcio a 5 maschile::AiCS — Pro League Youth Under 16', null, 'Calcio a 5 maschile — AiCS — Pro League Youth Under 16'),
  ('category', 'Calcio a 5 maschile::AiCS — Pro League Youth Under 17', null, 'Calcio a 5 maschile — AiCS — Pro League Youth Under 17'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Serie A — Nazionale', null, 'Calcio a 5 maschile — FIGC-LND — Serie A'),
  ('category', 'FIGC-LND — Serie A2 Élite — Nazionale', 'Calcio a 5 maschile::FIGC-LND — Serie A2 Élite — Nazionale', 'Calcio a 5 maschile — FIGC-LND — Serie A2 Élite'),
  ('staff', 'FIGC-LND — Serie A2 Élite — Nazionale', null, 'Calcio a 5 maschile — FIGC-LND — Serie A2 Élite'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Serie A2 Élite — Nazionale', null, 'Calcio a 5 maschile — FIGC-LND — Serie A2 Élite'),
  ('category', 'FIGC-LND — Serie A2 — Nazionale', 'Calcio a 5 maschile::FIGC-LND — Serie A2 — Nazionale', 'Calcio a 5 maschile — FIGC-LND — Serie A2'),
  ('staff', 'FIGC-LND — Serie A2 — Nazionale', null, 'Calcio a 5 maschile — FIGC-LND — Serie A2'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Serie A2 — Nazionale', null, 'Calcio a 5 maschile — FIGC-LND — Serie A2'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Serie B — Nazionale', null, 'Calcio a 5 maschile — FIGC-LND — Serie B'),
  ('category', 'FIGC-LND — Serie C1 — Regionale', 'Calcio a 5 maschile::FIGC-LND — Serie C1 — Regionale', 'Calcio a 5 maschile — FIGC-LND — Serie C1'),
  ('staff', 'FIGC-LND — Serie C1 — Regionale', null, 'Calcio a 5 maschile — FIGC-LND — Serie C1'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Serie C1 — Regionale', null, 'Calcio a 5 maschile — FIGC-LND — Serie C1'),
  ('category', 'FIGC-LND — Serie C2 — Regionale', 'Calcio a 5 maschile::FIGC-LND — Serie C2 — Regionale', 'Calcio a 5 maschile — FIGC-LND — Serie C2'),
  ('staff', 'FIGC-LND — Serie C2 — Regionale', null, 'Calcio a 5 maschile — FIGC-LND — Serie C2'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Serie C2 — Regionale', null, 'Calcio a 5 maschile — FIGC-LND — Serie C2'),
  ('category', 'FIGC-LND — Serie C — Regionale', 'Calcio a 5 maschile::FIGC-LND — Serie C — Regionale', 'Calcio a 5 maschile — FIGC-LND — Serie C'),
  ('staff', 'FIGC-LND — Serie C — Regionale', null, 'Calcio a 5 maschile — FIGC-LND — Serie C'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Serie C — Regionale', null, 'Calcio a 5 maschile — FIGC-LND — Serie C'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Serie D — Territoriale', null, 'Calcio a 5 maschile — FIGC-LND — Serie D'),
  ('category', 'Calcio a 5 maschile::CSI — Open', null, 'Calcio a 5 maschile — CSI — Open'),
  ('staff', 'Calcio a 5 maschile::CSI — Open', null, 'Calcio a 5 maschile — CSI — Open'),
  ('category', 'Calcio a 5 maschile::Altra categoria', null, 'Calcio a 5 maschile — Altra categoria'),
  ('staff', 'Calcio a 5 maschile::Altra categoria', null, 'Calcio a 5 maschile — Altra categoria'),
  ('category', 'Calcio a 11 femminile::Qualsiasi', null, 'Calcio a 11 femminile — Qualsiasi'),
  ('category', 'FIGC — Under 15 fase regionale a 9', 'Calcio a 11 femminile::FIGC — Under 15 fase regionale a 9', 'Calcio femminile — FIGC — Under 15 fase regionale a 9'),
  ('staff', 'FIGC — Under 15 fase regionale a 9', null, 'Calcio femminile — FIGC — Under 15 fase regionale a 9'),
  ('category', 'Calcio a 11 femminile::FIGC — Under 15 fase regionale a 9', null, 'Calcio femminile — FIGC — Under 15 fase regionale a 9'),
  ('category', 'FIGC — Under 15 Girone Unico Nazionale', 'Calcio a 11 femminile::FIGC — Under 15 Girone Unico Nazionale', 'Calcio a 11 femminile — FIGC — Under 15 Girone Unico Nazionale'),
  ('staff', 'FIGC — Under 15 Girone Unico Nazionale', null, 'Calcio a 11 femminile — FIGC — Under 15 Girone Unico Nazionale'),
  ('category', 'Calcio a 11 femminile::FIGC — Under 15 Girone Unico Nazionale', null, 'Calcio a 11 femminile — FIGC — Under 15 Girone Unico Nazionale'),
  ('category', 'FIGC — Under 15 fase interregionale / nazionale', 'Calcio a 11 femminile::FIGC — Under 15 fase interregionale / nazionale', 'Calcio a 11 femminile — FIGC — Under 15 fase interregionale / nazionale'),
  ('staff', 'FIGC — Under 15 fase interregionale / nazionale', null, 'Calcio a 11 femminile — FIGC — Under 15 fase interregionale / nazionale'),
  ('category', 'Calcio a 11 femminile::FIGC — Under 15 fase interregionale / nazionale', null, 'Calcio a 11 femminile — FIGC — Under 15 fase interregionale / nazionale'),
  ('category', 'FIGC — Under 17 fase regionale', 'Calcio a 11 femminile::FIGC — Under 17 fase regionale', 'Calcio a 11 femminile — FIGC — Under 17 fase regionale'),
  ('staff', 'FIGC — Under 17 fase regionale', null, 'Calcio a 11 femminile — FIGC — Under 17 fase regionale'),
  ('category', 'Calcio a 11 femminile::FIGC — Under 17 fase regionale', null, 'Calcio a 11 femminile — FIGC — Under 17 fase regionale'),
  ('category', 'FIGC — Under 17 Girone Unico Nazionale', 'Calcio a 11 femminile::FIGC — Under 17 Girone Unico Nazionale', 'Calcio a 11 femminile — FIGC — Under 17 Girone Unico Nazionale'),
  ('staff', 'FIGC — Under 17 Girone Unico Nazionale', null, 'Calcio a 11 femminile — FIGC — Under 17 Girone Unico Nazionale'),
  ('category', 'Calcio a 11 femminile::FIGC — Under 17 Girone Unico Nazionale', null, 'Calcio a 11 femminile — FIGC — Under 17 Girone Unico Nazionale'),
  ('category', 'FIGC — Under 17 fase interregionale / nazionale', 'Calcio a 11 femminile::FIGC — Under 17 fase interregionale / nazionale', 'Calcio a 11 femminile — FIGC — Under 17 fase interregionale / nazionale'),
  ('staff', 'FIGC — Under 17 fase interregionale / nazionale', null, 'Calcio a 11 femminile — FIGC — Under 17 fase interregionale / nazionale'),
  ('category', 'Calcio a 11 femminile::FIGC — Under 17 fase interregionale / nazionale', null, 'Calcio a 11 femminile — FIGC — Under 17 fase interregionale / nazionale'),
  ('category', 'Calcio a 11 femminile::FIGC-LND — Juniores Under 19 regionale', null, 'Calcio a 11 femminile — FIGC-LND — Juniores Under 19 regionale'),
  ('category', 'FIGC — Primavera 1 — Nazionale', 'Calcio a 11 femminile::FIGC — Primavera 1 — Nazionale', 'Calcio a 11 femminile — FIGC — Primavera 1'),
  ('staff', 'FIGC — Primavera 1 — Nazionale', null, 'Calcio a 11 femminile — FIGC — Primavera 1'),
  ('category', 'Calcio a 11 femminile::FIGC — Primavera 1 — Nazionale', null, 'Calcio a 11 femminile — FIGC — Primavera 1'),
  ('category', 'FIGC — Primavera 2 — Nazionale', 'Calcio a 11 femminile::FIGC — Primavera 2 — Nazionale', 'Calcio a 11 femminile — FIGC — Primavera 2'),
  ('staff', 'FIGC — Primavera 2 — Nazionale', null, 'Calcio a 11 femminile — FIGC — Primavera 2'),
  ('category', 'Calcio a 11 femminile::FIGC — Primavera 2 — Nazionale', null, 'Calcio a 11 femminile — FIGC — Primavera 2'),
  ('category', 'FIGC — Serie A Women — Nazionale', 'Calcio a 11 femminile::FIGC — Serie A Women — Nazionale', 'Calcio a 11 femminile — FIGC — Serie A Women'),
  ('staff', 'FIGC — Serie A Women — Nazionale', null, 'Calcio a 11 femminile — FIGC — Serie A Women'),
  ('category', 'Calcio a 11 femminile::FIGC — Serie A Women — Nazionale', null, 'Calcio a 11 femminile — FIGC — Serie A Women'),
  ('category', 'FIGC — Serie B — Nazionale', 'Calcio a 11 femminile::FIGC — Serie B — Nazionale', 'Calcio a 11 femminile — FIGC — Serie B'),
  ('staff', 'FIGC — Serie B — Nazionale', null, 'Calcio a 11 femminile — FIGC — Serie B'),
  ('category', 'Calcio a 11 femminile::FIGC — Serie B — Nazionale', null, 'Calcio a 11 femminile — FIGC — Serie B'),
  ('category', 'FIGC-LND — Serie C — Nazionale', 'Calcio a 11 femminile::FIGC-LND — Serie C — Nazionale', 'Calcio a 11 femminile — FIGC-LND — Serie C'),
  ('staff', 'FIGC-LND — Serie C — Nazionale', null, 'Calcio a 11 femminile — FIGC-LND — Serie C'),
  ('category', 'Calcio a 11 femminile::FIGC-LND — Serie C — Nazionale', null, 'Calcio a 11 femminile — FIGC-LND — Serie C'),
  ('category', 'Calcio a 11 femminile::FIGC-LND — Eccellenza — Regionale', null, 'Calcio a 11 femminile — FIGC-LND — Eccellenza'),
  ('category', 'Calcio a 11 femminile::FIGC-LND — Promozione — Regionale', null, 'Calcio a 11 femminile — FIGC-LND — Promozione'),
  ('category', 'Calcio a 11 femminile::Altra categoria', null, 'Calcio a 11 femminile — Altra categoria'),
  ('staff', 'Calcio a 11 femminile::Altra categoria', null, 'Calcio a 11 femminile — Altra categoria'),
  ('category', 'Calcio a 8 femminile::Qualsiasi', null, 'Calcio a 8 femminile — Qualsiasi'),
  ('category', 'UISP — Top League', 'Calcio a 8 femminile::UISP — Top League', 'Calcio a 8 femminile — UISP — Top League'),
  ('staff', 'UISP — Top League', null, 'Calcio a 8 femminile — UISP — Top League'),
  ('category', 'Calcio a 8 femminile::UISP — Top League', null, 'Calcio a 8 femminile — UISP — Top League'),
  ('staff', 'Calcio a 8 femminile::UISP — Top League', null, 'Calcio a 8 femminile — UISP — Top League'),
  ('category', 'UISP — Fun League', 'Calcio a 8 femminile::UISP — Fun League', 'Calcio a 8 femminile — UISP — Fun League'),
  ('staff', 'UISP — Fun League', null, 'Calcio a 8 femminile — UISP — Fun League'),
  ('category', 'Calcio a 8 femminile::UISP — Fun League', null, 'Calcio a 8 femminile — UISP — Fun League'),
  ('staff', 'Calcio a 8 femminile::UISP — Fun League', null, 'Calcio a 8 femminile — UISP — Fun League'),
  ('category', 'Calcio a 8 femminile::UISP', null, 'Calcio a 8 femminile — UISP'),
  ('staff', 'Calcio a 8 femminile::UISP', null, 'Calcio a 8 femminile — UISP'),
  ('category', 'Calcio a 8 femminile::Altra categoria', null, 'Calcio a 8 femminile — Altra categoria'),
  ('staff', 'Calcio a 8 femminile::Altra categoria', null, 'Calcio a 8 femminile — Altra categoria'),
  ('category', 'Calcio a 7 femminile::Qualsiasi', null, 'Calcio a 7 femminile — Qualsiasi'),
  ('category', 'Calcio a 7 femminile::CSI — Under 15', null, 'Calcio a 7 femminile — CSI — Under 15'),
  ('category', 'Calcio a 7 femminile::CSI — Under 16', null, 'Calcio a 7 femminile — CSI — Under 16'),
  ('category', 'Calcio a 7 femminile::CSI — Under 18', null, 'Calcio a 7 femminile — CSI — Under 18'),
  ('category', 'CSI — Allieve', 'Calcio a 7 femminile::CSI — Allieve', 'Calcio a 7 femminile — CSI — Allieve'),
  ('staff', 'CSI — Allieve', null, 'Calcio a 7 femminile — CSI — Allieve'),
  ('category', 'Calcio a 7 femminile::CSI — Allieve', null, 'Calcio a 7 femminile — CSI — Allieve'),
  ('category', 'Calcio a 7 femminile::CSI — Juniores', null, 'Calcio a 7 femminile — CSI — Juniores'),
  ('category', 'Calcio a 7 femminile::CSI — Open', null, 'Calcio a 7 femminile — CSI — Open'),
  ('staff', 'Calcio a 7 femminile::CSI — Open', null, 'Calcio a 7 femminile — CSI — Open'),
  ('category', 'Calcio a 7 femminile::CSI — Open Eccellenza', null, 'Calcio a 7 femminile — CSI — Open Eccellenza'),
  ('staff', 'Calcio a 7 femminile::CSI — Open Eccellenza', null, 'Calcio a 7 femminile — CSI — Open Eccellenza'),
  ('category', 'Calcio a 7 femminile::CSI — Open A', null, 'Calcio a 7 femminile — CSI — Open A'),
  ('staff', 'Calcio a 7 femminile::CSI — Open A', null, 'Calcio a 7 femminile — CSI — Open A'),
  ('category', 'Calcio a 7 femminile::CSI — Open B', null, 'Calcio a 7 femminile — CSI — Open B'),
  ('staff', 'Calcio a 7 femminile::CSI — Open B', null, 'Calcio a 7 femminile — CSI — Open B'),
  ('category', 'Calcio a 7 femminile::Altra categoria', null, 'Calcio a 7 femminile — Altra categoria'),
  ('staff', 'Calcio a 7 femminile::Altra categoria', null, 'Calcio a 7 femminile — Altra categoria'),
  ('category', 'Calcio a 5 femminile::Qualsiasi', null, 'Calcio a 5 femminile — Qualsiasi'),
  ('category', 'FIGC — Under 15 territoriale', 'Calcio a 5 femminile::FIGC — Under 15 territoriale', 'Calcio a 5 femminile — FIGC — Under 15 territoriale'),
  ('staff', 'FIGC — Under 15 territoriale', null, 'Calcio a 5 femminile — FIGC — Under 15 territoriale'),
  ('category', 'Calcio a 5 femminile::FIGC — Under 15 territoriale', null, 'Calcio a 5 femminile — FIGC — Under 15 territoriale'),
  ('category', 'Calcio a 5 femminile::AiCS — Pro League Youth Under 15', null, 'Calcio a 5 femminile — AiCS — Pro League Youth Under 15'),
  ('category', 'Calcio a 5 femminile::FIGC-LND — Under 19 nazionale', null, 'Calcio a 5 femminile — FIGC-LND — Under 19 nazionale'),
  ('category', 'Calcio a 5 femminile::FIGC-LND — Serie A — Nazionale', null, 'Calcio a 5 femminile — FIGC-LND — Serie A'),
  ('category', 'Calcio a 5 femminile::FIGC-LND — Serie B — Nazionale', null, 'Calcio a 5 femminile — FIGC-LND — Serie B'),
  ('category', 'FIGC-LND — Serie C / Campionato regionale', 'Calcio a 5 femminile::FIGC-LND — Serie C / Campionato regionale', 'Calcio a 5 femminile — FIGC-LND — Serie C / Campionato regionale'),
  ('staff', 'FIGC-LND — Serie C / Campionato regionale', null, 'Calcio a 5 femminile — FIGC-LND — Serie C / Campionato regionale'),
  ('category', 'Calcio a 5 femminile::FIGC-LND — Serie C / Campionato regionale', null, 'Calcio a 5 femminile — FIGC-LND — Serie C / Campionato regionale'),
  ('staff', 'Calcio a 5 femminile::FIGC-LND — Serie C / Campionato regionale', null, 'Calcio a 5 femminile — FIGC-LND — Serie C / Campionato regionale'),
  ('category', 'Calcio a 5 femminile::FIGC-LND — Serie D — Territoriale', null, 'Calcio a 5 femminile — FIGC-LND — Serie D'),
  ('category', 'Calcio a 5 femminile::Altra categoria', null, 'Calcio a 5 femminile — Altra categoria'),
  ('staff', 'Calcio a 5 femminile::Altra categoria', null, 'Calcio a 5 femminile — Altra categoria'),
  ('staff', 'Calcio a 11 maschile::Settore giovanile', null, 'Calcio a 11 maschile — Settore giovanile'),
  ('staff', 'Calcio a 11 maschile::Prime squadre', null, 'Calcio a 11 maschile — Prime squadre'),
  ('staff', 'Calcio a 11 maschile::Qualsiasi categoria', null, 'Calcio a 11 maschile — Qualsiasi categoria'),
  ('staff', 'Calcio a 11 maschile::Serie C', null, 'Calcio a 11 maschile — Serie C'),
  ('staff', 'Calcio a 11 maschile::Serie D', null, 'Calcio a 11 maschile — Serie D'),
  ('staff', 'Calcio a 11 maschile::Eccellenza', null, 'Calcio a 11 maschile — Eccellenza'),
  ('staff', 'Calcio a 11 maschile::Promozione', null, 'Calcio a 11 maschile — Promozione'),
  ('staff', 'Calcio a 11 maschile::Prima Categoria', null, 'Calcio a 11 maschile — Prima Categoria'),
  ('staff', 'Calcio a 11 maschile::Seconda Categoria', null, 'Calcio a 11 maschile — Seconda Categoria'),
  ('staff', 'Calcio a 11 maschile::Terza Categoria', null, 'Calcio a 11 maschile — Terza Categoria'),
  ('staff', 'Calcio a 8 maschile::Settore giovanile', null, 'Calcio a 8 maschile — Settore giovanile'),
  ('staff', 'Calcio a 8 maschile::Prime squadre', null, 'Calcio a 8 maschile — Prime squadre'),
  ('staff', 'Calcio a 8 maschile::Qualsiasi categoria', null, 'Calcio a 8 maschile — Qualsiasi categoria'),
  ('staff', 'Calcio a 8 maschile::AICS', null, 'Calcio a 8 maschile — AICS'),
  ('staff', 'Calcio a 7 maschile::Settore giovanile', null, 'Calcio a 7 maschile — Settore giovanile'),
  ('staff', 'Calcio a 7 maschile::Prime squadre', null, 'Calcio a 7 maschile — Prime squadre'),
  ('staff', 'Calcio a 7 maschile::Qualsiasi categoria', null, 'Calcio a 7 maschile — Qualsiasi categoria'),
  ('staff', 'Calcio a 5 maschile::Settore giovanile', null, 'Calcio a 5 maschile — Settore giovanile'),
  ('staff', 'Calcio a 5 maschile::Prime squadre', null, 'Calcio a 5 maschile — Prime squadre'),
  ('staff', 'Calcio a 5 maschile::Qualsiasi categoria', null, 'Calcio a 5 maschile — Qualsiasi categoria'),
  ('staff', 'Calcio a 5 maschile::FIGC-LND — Serie A', null, 'Calcio a 5 maschile — FIGC-LND — Serie A'),
  ('staff', 'Calcio a 5 maschile::FIGC-LND — Serie A2 Élite', null, 'Calcio a 5 maschile — FIGC-LND — Serie A2 Élite'),
  ('staff', 'Calcio a 5 maschile::FIGC-LND — Serie A2', null, 'Calcio a 5 maschile — FIGC-LND — Serie A2'),
  ('staff', 'Calcio a 5 maschile::FIGC-LND — Serie B', null, 'Calcio a 5 maschile — FIGC-LND — Serie B'),
  ('staff', 'Calcio a 5 maschile::FIGC-LND — Serie C1', null, 'Calcio a 5 maschile — FIGC-LND — Serie C1'),
  ('staff', 'Calcio a 5 maschile::FIGC-LND — Serie C2', null, 'Calcio a 5 maschile — FIGC-LND — Serie C2'),
  ('staff', 'Calcio a 5 maschile::FIGC-LND — Serie C regionale', null, 'Calcio a 5 maschile — FIGC-LND — Serie C regionale'),
  ('staff', 'Calcio a 5 maschile::FIGC-LND — Serie D', null, 'Calcio a 5 maschile — FIGC-LND — Serie D'),
  ('staff', 'Calcio a 11 femminile::Settore giovanile', null, 'Calcio a 11 femminile — Settore giovanile'),
  ('staff', 'Calcio a 11 femminile::Prime squadre', null, 'Calcio a 11 femminile — Prime squadre'),
  ('staff', 'Calcio a 11 femminile::Qualsiasi categoria', null, 'Calcio a 11 femminile — Qualsiasi categoria'),
  ('staff', 'Calcio a 11 femminile::FIGC — Serie A Women', null, 'Calcio a 11 femminile — FIGC — Serie A Women'),
  ('staff', 'Calcio a 11 femminile::FIGC — Serie B', null, 'Calcio a 11 femminile — FIGC — Serie B'),
  ('staff', 'Calcio a 11 femminile::FIGC-LND — Serie C', null, 'Calcio a 11 femminile — FIGC-LND — Serie C'),
  ('staff', 'Calcio a 11 femminile::FIGC-LND — Eccellenza', null, 'Calcio a 11 femminile — FIGC-LND — Eccellenza'),
  ('staff', 'Calcio a 11 femminile::FIGC-LND — Promozione', null, 'Calcio a 11 femminile — FIGC-LND — Promozione'),
  ('staff', 'Calcio a 8 femminile::Settore giovanile', null, 'Calcio a 8 femminile — Settore giovanile'),
  ('staff', 'Calcio a 8 femminile::Prime squadre', null, 'Calcio a 8 femminile — Prime squadre'),
  ('staff', 'Calcio a 8 femminile::Qualsiasi categoria', null, 'Calcio a 8 femminile — Qualsiasi categoria'),
  ('staff', 'Calcio a 7 femminile::Settore giovanile', null, 'Calcio a 7 femminile — Settore giovanile'),
  ('staff', 'Calcio a 7 femminile::Prime squadre', null, 'Calcio a 7 femminile — Prime squadre'),
  ('staff', 'Calcio a 7 femminile::Qualsiasi categoria', null, 'Calcio a 7 femminile — Qualsiasi categoria'),
  ('staff', 'Calcio a 5 femminile::Settore giovanile', null, 'Calcio a 5 femminile — Settore giovanile'),
  ('staff', 'Calcio a 5 femminile::Prime squadre', null, 'Calcio a 5 femminile — Prime squadre'),
  ('staff', 'Calcio a 5 femminile::Qualsiasi categoria', null, 'Calcio a 5 femminile — Qualsiasi categoria'),
  ('staff', 'Calcio a 5 femminile::FIGC-LND — Serie A', null, 'Calcio a 5 femminile — FIGC-LND — Serie A'),
  ('staff', 'Calcio a 5 femminile::FIGC-LND — Serie B', null, 'Calcio a 5 femminile — FIGC-LND — Serie B'),
  ('staff', 'Calcio a 5 femminile::FIGC-LND — Serie D', null, 'Calcio a 5 femminile — FIGC-LND — Serie D')
) as catalog(kind,source,key,display);

create function private.directory_array_v1(data jsonb) returns text[]
language sql immutable parallel safe as $$
  select coalesce(array_agg(value order by position), '{}') from (
    select private.directory_clean_v1(element #>> '{}',160) value, min(n) position
    from jsonb_array_elements(case when jsonb_typeof(data)='array' then data else '[]' end)
      with ordinality as a(element,n)
    where jsonb_typeof(element)='string' group by 1
  ) v where value is not null
$$;

create function private.directory_categories_v1(raw text[], kind_name text)
returns table(keys text[], labels text[]) language sql stable as $$
  with inputs as (
    select source_value,case when kind_name='staff' then
      regexp_match(source_value,'^Calcio (11|7|5) \((Maschile|Femminile)\)::(.+)$') end old
    from unnest(case when kind_name <> 'opponent' and 'Qualsiasi'=any(raw) then array['Qualsiasi'] else raw end) source_value
  ), aliases as (
    select source_value,case when old is not null then 'Calcio a '||old[1]||' '||lower(old[2])||'::'||
      case when starts_with(old[3],'Settore Giovanile') then 'Settore giovanile'
        when old[1]='7' then 'CSI — '||old[3]
        when old[1]='5' then 'FIGC-LND — '||case old[3] when 'Serie C' then 'Serie C / Campionato regionale' else old[3] end
        when old[2]='Femminile' then case regexp_replace(old[3],' Femminile$','')
          when 'Serie A' then 'FIGC — Serie A Women' when 'Serie B' then 'FIGC — Serie B'
          else 'FIGC-LND — '||regexp_replace(old[3],' Femminile$','') end else old[3] end end alias
    from inputs
  ), mapped as (
    select distinct coalesce(legacy.canonical,c.canonical,source_value) key,
      coalesce(legacy.label,c.label,regexp_replace(case when kind_name='staff' then regexp_replace(source_value,'::',' · ')
        else source_value end,'[[:space:]]+—[[:space:]]+(Nazionale|Regionale|Territoriale)$','','i')) label,
      c.source is not null and strpos(c.label,'::')=0 known
    from aliases
    left join private.directory_catalog_v1 legacy on legacy.kind='staff' and legacy.source=alias
    left join private.directory_catalog_v1 c on c.kind=case when kind_name='staff' then 'staff' else 'category' end
      and c.source=source_value and (kind_name <> 'opponent' or strpos(source_value,'::')>0)
  )
  select coalesce(array_agg(key),'{}'),coalesce(array_agg(label),'{}') from mapped m
  where kind_name <> 'category' or not known or key like '%::Qualsiasi' or not exists
    (select from mapped a where a.key=split_part(m.key,'::',1)||'::Qualsiasi')
$$;

-- Sanitize stored team references before constructing the searchable history
-- and before returning it to the application. Team eligibility matches the Web reader.
create function private.directory_history_v1(data jsonb, field_name text, teams jsonb)
returns jsonb language plpgsql immutable as $$
declare item jsonb; team jsonb; id text; name text; result jsonb := '[]';
begin
  if jsonb_typeof(data) is distinct from 'array' then return data; end if;
  for item in select value from jsonb_array_elements(data) loop
    id := lower(trim(item->>'squadraProfiloId'));
    if id ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$' then
      team := teams->id;
      if jsonb_typeof(item->'squadraIstanzaId')='number' and team->'id' is distinct from item->'squadraIstanzaId' then
        item := item || '{"squadraProfiloId":null}';
      else
        name := coalesce(team->>'name','Squadra');
        if team is null or (team->>'anonymous')::boolean then
          item := item || case when item->'ente' is not distinct from item->field_name then jsonb_build_object('ente',name) else '{}'::jsonb end
            || case when item->'titolo' is not distinct from item->field_name then jsonb_build_object('titolo',name) else '{}'::jsonb end;
        end if;
        item := item || jsonb_build_object(field_name,name);
      end if;
    end if;
    result := result || jsonb_build_array(item);
  end loop;
  return result;
end $$;

-- Historical JSON arrays may contain non-string field values.
create function private.directory_field_v1(item jsonb, key text, max_length integer default 5000)
returns text language sql immutable strict as $$
  select case when jsonb_typeof(item->key)='string' then private.directory_clean_v1(item->>key,max_length) end
$$;

create function private.directory_history_text_v1(data jsonb, qualification boolean)
returns text language sql immutable as $$
  select string_agg(case when jsonb_typeof(item)='object' then
    concat_ws(' · ',private.directory_field_v1(item,'titolo',120),private.directory_field_v1(item,'ente',120),
      nullif(concat_ws('–',private.directory_field_v1(item,'periodoDa',4),private.directory_field_v1(item,'periodoA',4)),''),
      private.directory_field_v1(item,'descrizione'),case when qualification then case item->>'stato'
        when 'in-corso' then 'In corso' when 'conseguito' then 'Conseguito' end end)
    else item #>> '{}' end,' ')
  from jsonb_array_elements(case when jsonb_typeof(data)='array' then data else '[]' end) item
$$;

create function private.directory_matches_v1(kind text, d jsonb, include_title boolean, tokens text[], filters jsonb, last_year integer)
returns boolean language plpgsql stable as $$
declare
  sports text[] := '{}'; primary_roles text[] := '{}'; specific_roles text[] := '{}'; figures text[] := '{}';
  categories text[] := '{}'; labels text[] := '{}'; title text := 'Ricerca opportunità';
  other_text text; search_text text; occupation text; years text; period_text text; time_text text;
  val text; filter_key text; choices text[]; category_kind text;
begin
  select coalesce(array_agg(distinct case when x in ('Calcio a 11','Calcio a 8','Calcio a 7','Calcio a 5')
    then replace(x,' a ',' ') else x end),'{}') into sports from unnest(private.directory_array_v1(d->'tipologie_sport')) x;
  if kind in ('annuncio_giocatore','annuncio_squadra_cerca_giocatore') then
    select coalesce(array_agg(x),'{}') into primary_roles from unnest(private.directory_array_v1(d->'ruoli_principali')) x
      where x in ('Portiere','Difensore','Centrocampista','Attaccante');
    select coalesce(array_agg(distinct role),'{}') into specific_roles from (
      select case x when 'Libero' then 'Difensore centrale' when 'Esterno sinistro a tutta fascia' then 'Esterno sinistro'
        when 'Centrocampista sinistro' then 'Esterno sinistro' when 'Centrale' then 'Centrocampista Centrale'
        when 'Centrocampista centrale' then 'Centrocampista Centrale' when 'Centrocampista destro' then 'Esterno destro'
        when 'Esterno destro a tutta fascia' then 'Esterno destro' when 'Attaccante sinistro / Seconda punta sinistra' then 'Ala sinistra'
        when 'Attaccante destro / Seconda punta destra' then 'Ala destra' when 'Centravanti' then 'Punta centrale'
        when 'Seconda punta' then 'Seconda Punta' else x end role from unnest(private.directory_array_v1(d->'ruoli_secondari')) x
    ) r where role in ('Terzino destro','Difensore centrale','Terzino sinistro','Mediano','Esterno sinistro',
      'Centrocampista Centrale','Esterno destro','Trequartista','Ala sinistra','Seconda Punta','Ala destra','Punta centrale');
  end if;
  if kind in ('annuncio_squadra_cerca_staff','annuncio_staff_sportivo') then
    select coalesce(array_agg(distinct case x when 'Fisioterapia/Medicina sportiva' then 'Fisioterapia / Medicina sportiva'
      when 'Commerciale/Business' then 'Commerciale / Business' else x end),'{}') into figures
      from unnest(private.directory_array_v1(coalesce(d->'figure_professionali',d->'figure_ricercate'))) x;
  end if;
  category_kind := case kind when 'annuncio_giocatore' then 'category' when 'annuncio_staff_sportivo' then 'staff'
    when 'annuncio_squadra_cerca_partita' then 'opponent' end;
  if category_kind is not null then
    categories := private.directory_array_v1(coalesce(d->'categorie_ricercate',d->'categorie_avversario'));
    if categories=array['Qualsiasi'] then
      labels := categories;
    elsif cardinality(categories)>0 then
      select case when category_kind='opponent' then categories else c.keys end, c.labels into categories,labels
        from private.directory_categories_v1(categories,category_kind) c;
    end if;
  end if;
  for filter_key,val in select key,value from jsonb_each_text(filters - array['annoDa','annoA','genere']) loop
    choices := case filter_key when 'tipologia' then sports when 'ruolo' then primary_roles || specific_roles
      when 'figura' then figures when 'categorieRicercate' then categories end;
    if not exists(select from unnest(choices) x where private.directory_fold_v1(x)=val) then return false; end if;
  end loop;
  if cardinality(tokens)=0 then return true; end if;
  case kind
    when 'annuncio_squadra_cerca_giocatore' then
      title := case when cardinality(primary_roles)<=1 and cardinality(specific_roles)=1 then 'Ricerca '||specific_roles[1]
        when cardinality(primary_roles)=1 and cardinality(specific_roles)=0 then 'Ricerca '||primary_roles[1] else 'Ricerca giocatori' end;
      select string_agg(y::text,' ') into years from generate_series((d->>'annata_da')::integer,
        least((d->>'annata_a')::integer,last_year)) y;
      other_text := concat_ws(' ',years,private.directory_clean_v1(d->>'stagione',80),private.directory_clean_v1(d->>'gruppo_squadra',160));
    when 'annuncio_squadra_cerca_staff' then
      title := case when cardinality(figures)=1 then 'Ricerca '||figures[1] else 'Ricerca staff sportivo' end;
      other_text := concat_ws(' ',private.directory_clean_v1(d->>'settore',160),private.directory_clean_v1(d->>'stagione',80),private.directory_clean_v1(d->>'requisiti'));
    when 'annuncio_squadra_cerca_partita' then
      title := 'Ricerca partite/amichevoli';
      period_text := case when d->>'periodo_dal' is not null then concat_ws(' ','Dal',to_char((d->>'periodo_dal')::date,'DD/MM/YYYY'),
        case when d->>'periodo_al' is not null then 'al '||to_char((d->>'periodo_al')::date,'DD/MM/YYYY') end)
        when d->>'periodo_al' is not null then 'Fino al '||to_char((d->>'periodo_al')::date,'DD/MM/YYYY') else 'Non specificato' end;
      time_text := case when left(d->>'orario_dalle',8) ~ '^([01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9]$'
        and left(d->>'orario_alle',8) ~ '^([01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9]$'
        then 'Dalle '||left(d->>'orario_dalle',5)||' alle '||left(d->>'orario_alle',5) else 'Non specificato' end;
      other_text := concat_ws(' ',period_text,time_text,private.directory_clean_v1(d->>'disponibilita_trasferta',40),private.directory_clean_v1(d->>'gruppo_squadra',160));
    when 'annuncio_squadra_cerca_sponsor' then
      title := 'Ricerca sponsor';
      other_text := concat_ws(' ',private.directory_clean_v1(d->>'categoria_settore',160),private.directory_clean_v1(d->>'offerta_fornita'));
    when 'annuncio_torneo_evento' then
      title := coalesce(private.directory_clean_v1(d->>'nome_evento',160),title);
      occupation := nullif(private.directory_clean_v1(d->>'modalita_iscrizione',160),'non-specificare');
      select string_agg(concat_ws(': ',private.directory_field_v1(p,'posto',160),private.directory_field_v1(p,'titoloPremio',160)),'; ')
        into other_text from jsonb_array_elements(case when jsonb_typeof(d->'lista_premi_trofei')='array'
        then d->'lista_premi_trofei' else '[]' end) p where private.directory_field_v1(p,'titoloPremio',160) is not null;
      val := lower(private.directory_clean_v1(d->>'tipo_partecipazione',40));
      other_text := concat_ws(' ',coalesce(other_text,'Non specificato'),coalesce(replace(occupation,'-',' '),'Non specificato'),
        case val when 'squadre' then 'squadra' when 'giocatori' then 'giocatore' else val end,
        coalesce(nullif(concat_ws(' – ',private.directory_clean_v1(d->>'annate_ammesse_da',4),private.directory_clean_v1(d->>'annate_ammesse_a',4)),''),'Non specificato'));
    when 'annuncio_staff_sportivo','annuncio_arbitro' then
      other_text := concat_ws(' ',private.directory_clean_v1(d->>'disponibilita_occupazione',160),private.directory_clean_v1(d->>'disponibilita_spostamento',40),
        private.directory_clean_v1(d->>'automunito',40),private.directory_history_text_v1(d->'lista_esperienze',false),
        private.directory_history_text_v1(d->'qualifiche_licenze',true));
      if kind='annuncio_staff_sportivo' then
        select concat_ws(' ',other_text,string_agg(name,' ')) into other_text from (
          select distinct on (lower(trim(e->>'squadraProfiloId'))) trim(e->>'titolo') name
          from jsonb_array_elements(case when jsonb_typeof(d->'lista_esperienze')='array' then d->'lista_esperienze' else '[]' end)
            with ordinality entries(e,n) where lower(trim(e->>'squadraProfiloId')) ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$'
            and nullif(trim(e->>'titolo'),'') is not null order by lower(trim(e->>'squadraProfiloId')),n
        ) refs;
      end if;
    else null;
  end case;
  search_text := private.directory_fold_v1(concat_ws(' ',case when include_title then title end,
    array_to_string(sports||primary_roles||specific_roles||figures||labels,' '), other_text));
  return not exists(select from unnest(tokens) t where strpos(search_text,t)=0);
end $$;


create view private.directory_detail_v1 with (security_invoker=true) as
  select 'annuncio_giocatore'::text kind, uuid_annuncio, jsonb_build_object(
    'tipologie_sport',tipologie_sport,
    'ruoli_principali',ruoli_principali,
    'ruoli_secondari',ruoli_secondari,
    'categorie_ricercate',categorie_ricercate,
    'descrizione_aggiuntiva',descrizione_aggiuntiva) detail
  from public.annuncio_giocatore
  union all
  select 'annuncio_squadra_cerca_giocatore'::text kind, uuid_annuncio, jsonb_build_object(
    'gruppo_squadra',gruppo_squadra,
    'tipologie_sport',tipologie_sport,
    'ruoli_principali',ruoli_principali,
    'ruoli_secondari',ruoli_secondari,
    'annata_da',annata_da,
    'annata_a',annata_a,
    'stagione',stagione,
    'descrizione_aggiuntiva',descrizione_aggiuntiva) detail
  from public.annuncio_squadra_cerca_giocatore
  union all
  select 'annuncio_squadra_cerca_staff'::text kind, uuid_annuncio, jsonb_build_object(
    'figure_ricercate',figure_ricercate,
    'settore',settore,
    'compenso_mensile',compenso_mensile,
    'requisiti',requisiti,
    'stagione',stagione,
    'descrizione_aggiuntiva',descrizione_aggiuntiva) detail
  from public.annuncio_squadra_cerca_staff
  union all
  select 'annuncio_squadra_cerca_partita'::text kind, uuid_annuncio, jsonb_build_object(
    'gruppo_squadra',gruppo_squadra,
    'categorie_avversario',categorie_avversario,
    'disponibilita_trasferta',disponibilita_trasferta,
    'periodo_dal',periodo_dal,
    'periodo_al',periodo_al,
    'orario_dalle',orario_dalle,
    'orario_alle',orario_alle,
    'descrizione_aggiuntiva',descrizione_aggiuntiva) detail
  from public.annuncio_squadra_cerca_partita
  union all
  select 'annuncio_squadra_cerca_sponsor'::text kind, uuid_annuncio, jsonb_build_object(
    'categoria_settore',categoria_settore,
    'offerta_fornita',offerta_fornita,
    'descrizione_aggiuntiva',descrizione_aggiuntiva) detail
  from public.annuncio_squadra_cerca_sponsor
  union all
  select 'annuncio_staff_sportivo'::text kind, uuid_annuncio, jsonb_build_object(
    'figure_professionali',figure_professionali,
    'tipologie_sport',tipologie_sport,
    'categorie_ricercate',categorie_ricercate,
    'disponibilita_occupazione',disponibilita_occupazione,
    'disponibilita_spostamento',disponibilita_spostamento,
    'disponibile_remoto',disponibile_remoto,
    'descrizione_aggiuntiva',descrizione_aggiuntiva,
    'lista_esperienze',lista_esperienze,
    'qualifiche_licenze',qualifiche_licenze) detail
  from public.annuncio_staff_sportivo
  union all
  select 'annuncio_arbitro'::text kind, uuid_annuncio, jsonb_build_object(
    'tipologie_sport',tipologie_sport,
    'disponibilita_occupazione',disponibilita_occupazione,
    'disponibilita_spostamento',disponibilita_spostamento,
    'automunito',automunito,
    'descrizione_aggiuntiva',descrizione_aggiuntiva,
    'lista_esperienze',lista_esperienze,
    'qualifiche_licenze',qualifiche_licenze) detail
  from public.annuncio_arbitro
  union all
  select 'annuncio_torneo_evento'::text kind, uuid_annuncio, jsonb_build_object(
    'nome_evento',nome_evento,
    'modalita_iscrizione',modalita_iscrizione,
    'annate_ammesse_da',annate_ammesse_da,
    'annate_ammesse_a',annate_ammesse_a,
    'numero_squadre',numero_squadre,
    'costo_partecipazione',costo_partecipazione,
    'tipo_partecipazione',tipo_partecipazione,
    'lista_premi_trofei',lista_premi_trofei,
    'descrizione_aggiuntiva',descrizione_aggiuntiva,
    'tipologie_sport',tipologie_sport) detail
  from public.annuncio_torneo_evento;
revoke all on private.directory_detail_v1 from public, anon, authenticated, service_role;
grant select on private.directory_detail_v1 to service_role;

create function public.announcement_directory_v1(
  p_types text[], p_tokens text[], p_filters jsonb, p_regions text[], p_page bigint, p_last_year integer, p_labels jsonb
) returns jsonb language sql stable security invoker set search_path = '' as $$
with candidates as materialized (
  select a.uuid,a.gruppo_pubblicazione,a.regione_pubblicazione,a.titolo_annuncio,a.autore_annuncio,a.tipologia_annuncio,
    a.creato_il,a.livello_annuncio,a.priorita_attiva,a.priorita_fine_il,a.stato_annuncio,a.nascosto,a.privato,d.detail
  from public.annuncio a left join private.directory_detail_v1 d on d.uuid_annuncio=a.uuid and d.kind=a.tipologia_annuncio
  where a.tipologia_annuncio=any(p_types) and a.tipologia_annuncio in ('annuncio_giocatore','annuncio_staff_sportivo',
    'annuncio_arbitro','annuncio_torneo_evento','annuncio_squadra_cerca_giocatore','annuncio_squadra_cerca_staff',
    'annuncio_squadra_cerca_partita','annuncio_squadra_cerca_sponsor')
    and a.stato_annuncio='pubblicato' and not a.nascosto and not a.privato and not a.profile_admin_hidden and a.eliminato_il is null
), reference_ids as (
  select distinct lower(trim(e->>'squadraProfiloId')) id from candidates c cross join lateral
    jsonb_array_elements(case when c.tipologia_annuncio='annuncio_staff_sportivo' and jsonb_typeof(c.detail->'lista_esperienze')='array'
      then c.detail->'lista_esperienze' else '[]' end) e where nullif(trim(e->>'titolo'),'') is not null
), teams as materialized (
  select coalesce(jsonb_object_agg(ref.id,jsonb_build_object('id',s.id,'anonymous',s.nominativo_anonimo,
    'name',case when s.nominativo_anonimo then 'Squadra' else trim(s.nome_societa) end)),'{}') names
  from reference_ids ref join public.profilo p on p.uuid=case when ref.id ~ '^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$' then ref.id::uuid end
  join public.profilo_squadra s on s.uuid_profilo=p.uuid and not s.nascosto
  join public.profile_type_state st on st.profile_id=p.uuid and st.profile_type='squadra' and not st.admin_hidden
  where not p.nascosto and p.uuid_utente is not null and (s.nominativo_anonimo or nullif(trim(s.nome_societa),'') is not null)
), locations as (
  select l.uuid_annuncio,jsonb_agg(jsonb_build_object('regione',region,'citta',city)) locations,
    array_agg(distinct region) regions,
    concat_ws(' ',(array_agg(concat_ws(', ',city,region) order by concat_ws(', ',city,region) collate private.directory_italian_v1))[1],
      case when count(*)>1 then '+'||(count(*)-1)::text end,string_agg(concat_ws(' ',region,city),' ')) place_text
  from (select uuid_annuncio,left(trim(regexp_replace(regione,'[[:space:]]+',' ','g')),80) region,
    left(nullif(trim(regexp_replace(citta,'[[:space:]]+',' ','g')),''),120) city from public.localita_annuncio) l
  where region<>'' group by uuid_annuncio
), prepared as (
  select c.*,l.locations,coalesce(l.regions,'{}') regions,coalesce(l.place_text,'Località non specificata') place_text,
    case c.tipologia_annuncio when 'annuncio_staff_sportivo' then c.detail || jsonb_build_object(
      'lista_esperienze',private.directory_history_v1(c.detail->'lista_esperienze','titolo',(select names from teams)),
      'qualifiche_licenze',private.directory_history_v1(c.detail->'qualifiche_licenze','ente',(select names from teams)))
    when 'annuncio_arbitro' then c.detail || jsonb_build_object(
      'qualifiche_licenze',private.directory_history_v1(c.detail->'qualifiche_licenze','ente',(select names from teams)))
    else c.detail end safe_detail
  from candidates c left join locations l on l.uuid_annuncio=c.uuid
  where not (p_filters ?| array['genere','annoDa']) or (c.tipologia_annuncio='annuncio_giocatore' and exists(
    select from public.profilo p join public.profilo_giocatore g on g.uuid_profilo=p.uuid and not g.nascosto
    cross join lateral (select left(nullif(trim(regexp_replace(g.anno_nascita,'[[:space:]]+',' ','g')),''),4) y) b
    where p.uuid=c.autore_annuncio and not p.nascosto
      and (not (p_filters ? 'genere') or private.directory_fold_v1(left(trim(regexp_replace(g.genere,'[[:space:]]+',' ','g')),20))=p_filters->>'genere')
      and (not (p_filters ? 'annoDa') or (y is not null and case when y ~* '^0(x[[:xdigit:]]+|b[01]+|o[0-7]+)$' then false
        when y ~* '^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)(e[+-]?[0-9]+)?$'
        then y::numeric between (p_filters->>'annoDa')::int and (p_filters->>'annoA')::int else true end))))
), search_inputs as materialized (
  select p.*, custom_title is null include_title, array(
    select t from unnest(p_tokens) t where strpos(common_text,t)=0
  ) remaining
  from prepared p
  cross join lateral (select private.directory_clean_v1(titolo_annuncio,50) custom_title) c
  cross join lateral (select private.directory_fold_v1(concat_ws(' ',custom_title,p_labels->>tipologia_annuncio,
    place_text,private.directory_clean_v1(safe_detail->>'descrizione_aggiuntiva'))) common_text) t
), detail_keys as materialized (
  -- Regional siblings and repeated selections often have the same card content.
  -- Evaluate its formatted search text once per distinct remaining question.
  select distinct tipologia_annuncio,coalesce(safe_detail,'{}') detail,include_title,remaining from search_inputs
  where cardinality(remaining)>0 or p_filters - array['genere','annoDa','annoA'] <> '{}'
), accepted as materialized (
  select * from detail_keys where private.directory_matches_v1(tipologia_annuncio,detail,include_title,
    remaining,p_filters,p_last_year)
), matched as materialized (
  select s.* from search_inputs s where cardinality(remaining)=0 and p_filters - array['genere','annoDa','annoA']='{}'
  union all
  select s.* from search_inputs s join accepted a on a.tipologia_annuncio=s.tipologia_annuncio
    and a.detail=coalesce(s.safe_detail,'{}') and a.include_title=s.include_title and a.remaining=s.remaining
), facets as (
  select coalesce(jsonb_object_agg(region,n),'{}') counts from
    (select region,count(*) n from matched cross join lateral unnest(regions) region group by region) f
), filtered as materialized (
  select * from matched where cardinality(p_regions)=0 or exists
    (select from unnest(regions) region where private.directory_fold_v1(region)=any(p_regions))
), pagination as (
  select count(*) total,greatest(1,least(p_page,(count(*)+11)/12)) page from filtered
), page_rows as (
  select uuid,gruppo_pubblicazione,regione_pubblicazione,titolo_annuncio,autore_annuncio,tipologia_annuncio,creato_il,
    livello_annuncio,priorita_attiva,priorita_fine_il,stato_annuncio,nascosto,privato,
    coalesce(locations,'[]') localita_annuncio,safe_detail
  from filtered order by priorita_attiva desc,creato_il desc nulls last,uuid desc
  limit 12 offset (select (page-1)*12 from pagination)
)
select jsonb_build_object('total',total,'currentPage',page,'regionCounts',counts,'rows',coalesce(
  (select jsonb_agg((to_jsonb(r)-'safe_detail')||jsonb_build_object(tipologia_annuncio,safe_detail)
    order by priorita_attiva desc,creato_il desc nulls last,uuid desc) from page_rows r),'[]'))
from pagination cross join facets
$$;

revoke all on function public.announcement_directory_v1(text[],text[],jsonb,text[],bigint,integer,jsonb) from public,anon,authenticated;
grant execute on function public.announcement_directory_v1(text[],text[],jsonb,text[],bigint,integer,jsonb) to service_role;

do $acl$
declare helper regprocedure;
begin
  for helper in select oid::regprocedure from pg_proc where pronamespace='private'::regnamespace
    and proname in ('directory_fold_v1','directory_clean_v1','directory_array_v1','directory_categories_v1',
      'directory_field_v1','directory_history_v1','directory_history_text_v1','directory_matches_v1') loop
    execute format('revoke all on function %s from public,anon,authenticated',helper);
    execute format('grant execute on function %s to service_role',helper);
  end loop;
end $acl$;


commit;
