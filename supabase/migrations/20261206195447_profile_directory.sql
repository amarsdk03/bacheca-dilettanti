begin;

-- Catalog snapshots used in both ranking and public search. The differential
-- fixture checks these against the TypeScript catalog at this schema version.
create table private.profile_directory_labels_v1 (
  kind text not null, source text not null, label text not null, primary key (kind,source)
);
alter table private.profile_directory_labels_v1 enable row level security;
revoke all on private.profile_directory_labels_v1 from public, anon, authenticated, service_role;
grant select on private.profile_directory_labels_v1 to service_role;


insert into private.profile_directory_labels_v1 values
  ('country', 'AF', 'Afghanistan'),
  ('country', 'AL', 'Albania'),
  ('country', 'DZ', 'Algeria'),
  ('country', 'AD', 'Andorra'),
  ('country', 'AO', 'Angola'),
  ('country', 'AI', 'Anguilla'),
  ('country', 'AQ', 'Antartide'),
  ('country', 'AG', 'Antigua e Barbuda'),
  ('country', 'SA', 'Arabia Saudita'),
  ('country', 'AR', 'Argentina'),
  ('country', 'AM', 'Armenia'),
  ('country', 'AW', 'Aruba'),
  ('country', 'AU', 'Australia'),
  ('country', 'AT', 'Austria'),
  ('country', 'AZ', 'Azerbaigian'),
  ('country', 'BS', 'Bahamas'),
  ('country', 'BH', 'Bahrein'),
  ('country', 'BD', 'Bangladesh'),
  ('country', 'BB', 'Barbados'),
  ('country', 'BE', 'Belgio'),
  ('country', 'BZ', 'Belize'),
  ('country', 'BJ', 'Benin'),
  ('country', 'BM', 'Bermuda'),
  ('country', 'BT', 'Bhutan'),
  ('country', 'BY', 'Bielorussia'),
  ('country', 'BO', 'Bolivia'),
  ('country', 'BA', 'Bosnia ed Erzegovina'),
  ('country', 'BW', 'Botswana'),
  ('country', 'BR', 'Brasile'),
  ('country', 'BN', 'Brunei'),
  ('country', 'BG', 'Bulgaria'),
  ('country', 'BF', 'Burkina Faso'),
  ('country', 'BI', 'Burundi'),
  ('country', 'KH', 'Cambogia'),
  ('country', 'CM', 'Camerun'),
  ('country', 'CA', 'Canada'),
  ('country', 'CV', 'Capo Verde'),
  ('country', 'BQ', 'Caraibi Olandesi'),
  ('country', 'CZ', 'Cechia'),
  ('country', 'TD', 'Ciad'),
  ('country', 'CL', 'Cile'),
  ('country', 'CN', 'Cina'),
  ('country', 'CY', 'Cipro'),
  ('country', 'VA', 'Città del Vaticano'),
  ('country', 'CO', 'Colombia'),
  ('country', 'KM', 'Comore'),
  ('country', 'CD', 'Congo - Kinshasa'),
  ('country', 'CG', 'Congo-Brazzaville'),
  ('country', 'KP', 'Corea del Nord'),
  ('country', 'KR', 'Corea del Sud'),
  ('country', 'CI', 'Costa d’Avorio'),
  ('country', 'CR', 'Costa Rica'),
  ('country', 'HR', 'Croazia'),
  ('country', 'CU', 'Cuba'),
  ('country', 'CW', 'Curaçao'),
  ('country', 'DK', 'Danimarca'),
  ('country', 'DM', 'Dominica'),
  ('country', 'EC', 'Ecuador'),
  ('country', 'EG', 'Egitto'),
  ('country', 'SV', 'El Salvador'),
  ('country', 'AE', 'Emirati Arabi Uniti'),
  ('country', 'ER', 'Eritrea'),
  ('country', 'EE', 'Estonia'),
  ('country', 'SZ', 'Eswatini'),
  ('country', 'ET', 'Etiopia'),
  ('country', 'FJ', 'Figi'),
  ('country', 'PH', 'Filippine'),
  ('country', 'FI', 'Finlandia'),
  ('country', 'FR', 'Francia'),
  ('country', 'GA', 'Gabon'),
  ('country', 'GM', 'Gambia'),
  ('country', 'GE', 'Georgia'),
  ('country', 'GS', 'Georgia del Sud e Sandwich Australi'),
  ('country', 'DE', 'Germania'),
  ('country', 'GH', 'Ghana'),
  ('country', 'JM', 'Giamaica'),
  ('country', 'JP', 'Giappone'),
  ('country', 'GI', 'Gibilterra'),
  ('country', 'DJ', 'Gibuti'),
  ('country', 'JO', 'Giordania'),
  ('country', 'GR', 'Grecia'),
  ('country', 'GD', 'Grenada'),
  ('country', 'GL', 'Groenlandia'),
  ('country', 'GP', 'Guadalupa'),
  ('country', 'GU', 'Guam'),
  ('country', 'GT', 'Guatemala'),
  ('country', 'GG', 'Guernsey'),
  ('country', 'GN', 'Guinea'),
  ('country', 'GQ', 'Guinea Equatoriale'),
  ('country', 'GW', 'Guinea-Bissau'),
  ('country', 'GY', 'Guyana'),
  ('country', 'GF', 'Guyana Francese'),
  ('country', 'HT', 'Haiti'),
  ('country', 'HN', 'Honduras'),
  ('country', 'IN', 'India'),
  ('country', 'ID', 'Indonesia'),
  ('country', 'IR', 'Iran'),
  ('country', 'IQ', 'Iraq'),
  ('country', 'IE', 'Irlanda'),
  ('country', 'IS', 'Islanda'),
  ('country', 'BV', 'Isola Bouvet'),
  ('country', 'CX', 'Isola Christmas'),
  ('country', 'IM', 'Isola di Man'),
  ('country', 'NF', 'Isola Norfolk'),
  ('country', 'AX', 'Isole Åland'),
  ('country', 'KY', 'Isole Cayman'),
  ('country', 'CC', 'Isole Cocos (Keeling)'),
  ('country', 'CK', 'Isole Cook'),
  ('country', 'FO', 'Isole Fær Øer'),
  ('country', 'FK', 'Isole Falkland'),
  ('country', 'HM', 'Isole Heard e McDonald'),
  ('country', 'MP', 'Isole Marianne Settentrionali'),
  ('country', 'MH', 'Isole Marshall'),
  ('country', 'UM', 'Isole Minori Esterne degli Stati Uniti'),
  ('country', 'PN', 'Isole Pitcairn'),
  ('country', 'SB', 'Isole Salomone'),
  ('country', 'TC', 'Isole Turks e Caicos'),
  ('country', 'VI', 'Isole Vergini Americane'),
  ('country', 'VG', 'Isole Vergini Britanniche'),
  ('country', 'IL', 'Israele'),
  ('country', 'IT', 'Italia'),
  ('country', 'JE', 'Jersey'),
  ('country', 'KZ', 'Kazakistan'),
  ('country', 'KE', 'Kenya'),
  ('country', 'KG', 'Kirghizistan'),
  ('country', 'KI', 'Kiribati'),
  ('country', 'XK', 'Kosovo'),
  ('country', 'KW', 'Kuwait'),
  ('country', 'LA', 'Laos'),
  ('country', 'LS', 'Lesotho'),
  ('country', 'LV', 'Lettonia'),
  ('country', 'LB', 'Libano'),
  ('country', 'LR', 'Liberia'),
  ('country', 'LY', 'Libia'),
  ('country', 'LI', 'Liechtenstein'),
  ('country', 'LT', 'Lituania'),
  ('country', 'LU', 'Lussemburgo'),
  ('country', 'MK', 'Macedonia del Nord'),
  ('country', 'MG', 'Madagascar'),
  ('country', 'MW', 'Malawi'),
  ('country', 'MY', 'Malaysia'),
  ('country', 'MV', 'Maldive'),
  ('country', 'ML', 'Mali'),
  ('country', 'MT', 'Malta'),
  ('country', 'MA', 'Marocco'),
  ('country', 'MQ', 'Martinica'),
  ('country', 'MR', 'Mauritania'),
  ('country', 'MU', 'Mauritius'),
  ('country', 'YT', 'Mayotte'),
  ('country', 'MX', 'Messico'),
  ('country', 'FM', 'Micronesia'),
  ('country', 'MD', 'Moldavia'),
  ('country', 'MC', 'Monaco'),
  ('country', 'MN', 'Mongolia'),
  ('country', 'ME', 'Montenegro'),
  ('country', 'MS', 'Montserrat'),
  ('country', 'MZ', 'Mozambico'),
  ('country', 'MM', 'Myanmar (Birmania)'),
  ('country', 'NA', 'Namibia'),
  ('country', 'NR', 'Nauru'),
  ('country', 'NP', 'Nepal'),
  ('country', 'NI', 'Nicaragua'),
  ('country', 'NE', 'Niger'),
  ('country', 'NG', 'Nigeria'),
  ('country', 'NU', 'Niue'),
  ('country', 'NO', 'Norvegia'),
  ('country', 'NC', 'Nuova Caledonia'),
  ('country', 'NZ', 'Nuova Zelanda'),
  ('country', 'OM', 'Oman'),
  ('country', 'NL', 'Paesi Bassi'),
  ('country', 'PK', 'Pakistan'),
  ('country', 'PW', 'Palau'),
  ('country', 'PA', 'Panama'),
  ('country', 'PG', 'Papua Nuova Guinea'),
  ('country', 'PY', 'Paraguay'),
  ('country', 'PE', 'Perù'),
  ('country', 'PF', 'Polinesia Francese'),
  ('country', 'PL', 'Polonia'),
  ('country', 'PT', 'Portogallo'),
  ('country', 'PR', 'Portorico'),
  ('country', 'QA', 'Qatar'),
  ('country', 'HK', 'RAS di Hong Kong'),
  ('country', 'MO', 'RAS di Macao'),
  ('country', 'GB', 'Regno Unito'),
  ('country', 'CF', 'Repubblica Centrafricana'),
  ('country', 'DO', 'Repubblica Dominicana'),
  ('country', 'RE', 'Riunione'),
  ('country', 'RO', 'Romania'),
  ('country', 'RW', 'Ruanda'),
  ('country', 'RU', 'Russia'),
  ('country', 'EH', 'Sahara Occidentale'),
  ('country', 'KN', 'Saint Kitts e Nevis'),
  ('country', 'LC', 'Saint Lucia'),
  ('country', 'MF', 'Saint Martin'),
  ('country', 'VC', 'Saint Vincent e Grenadine'),
  ('country', 'BL', 'Saint-Barthélemy'),
  ('country', 'PM', 'Saint-Pierre e Miquelon'),
  ('country', 'WS', 'Samoa'),
  ('country', 'AS', 'Samoa Americane'),
  ('country', 'SM', 'San Marino'),
  ('country', 'SH', 'Sant’Elena'),
  ('country', 'ST', 'São Tomé e Príncipe'),
  ('country', 'SN', 'Senegal'),
  ('country', 'RS', 'Serbia'),
  ('country', 'SC', 'Seychelles'),
  ('country', 'SL', 'Sierra Leone'),
  ('country', 'SG', 'Singapore'),
  ('country', 'SX', 'Sint Maarten'),
  ('country', 'SY', 'Siria'),
  ('country', 'SK', 'Slovacchia'),
  ('country', 'SI', 'Slovenia'),
  ('country', 'SO', 'Somalia'),
  ('country', 'ES', 'Spagna'),
  ('country', 'LK', 'Sri Lanka'),
  ('country', 'US', 'Stati Uniti'),
  ('country', 'SS', 'Sud Sudan'),
  ('country', 'ZA', 'Sudafrica'),
  ('country', 'SD', 'Sudan'),
  ('country', 'SR', 'Suriname'),
  ('country', 'SJ', 'Svalbard e Jan Mayen'),
  ('country', 'SE', 'Svezia'),
  ('country', 'CH', 'Svizzera'),
  ('country', 'TJ', 'Tagikistan'),
  ('country', 'TW', 'Taiwan'),
  ('country', 'TZ', 'Tanzania'),
  ('country', 'TF', 'Terre Australi Francesi'),
  ('country', 'PS', 'Territori Palestinesi'),
  ('country', 'IO', 'Territorio Britannico dell’Oceano Indiano'),
  ('country', 'TH', 'Thailandia'),
  ('country', 'TL', 'Timor Est'),
  ('country', 'TG', 'Togo'),
  ('country', 'TK', 'Tokelau'),
  ('country', 'TO', 'Tonga'),
  ('country', 'TT', 'Trinidad e Tobago'),
  ('country', 'TN', 'Tunisia'),
  ('country', 'TR', 'Turchia'),
  ('country', 'TM', 'Turkmenistan'),
  ('country', 'TV', 'Tuvalu'),
  ('country', 'UA', 'Ucraina'),
  ('country', 'UG', 'Uganda'),
  ('country', 'HU', 'Ungheria'),
  ('country', 'UY', 'Uruguay'),
  ('country', 'UZ', 'Uzbekistan'),
  ('country', 'VU', 'Vanuatu'),
  ('country', 'VE', 'Venezuela'),
  ('country', 'VN', 'Vietnam'),
  ('country', 'WF', 'Wallis e Futuna'),
  ('country', 'YE', 'Yemen'),
  ('country', 'ZM', 'Zambia'),
  ('country', 'ZW', 'Zimbabwe'),
  ('team', 'Calcio a 11 maschile::FIGC — Serie A', 'Calcio a 11 maschile — FIGC — Serie A'),
  ('team', 'Calcio a 11 maschile::FIGC — Serie B', 'Calcio a 11 maschile — FIGC — Serie B'),
  ('team', 'Calcio a 11 maschile::FIGC — Serie C', 'Calcio a 11 maschile — FIGC — Serie C'),
  ('team', 'Calcio a 11 maschile::FIGC-LND — Serie D', 'Calcio a 11 maschile — FIGC-LND — Serie D'),
  ('team', 'Calcio a 11 maschile::FIGC-LND — Eccellenza', 'Calcio a 11 maschile — FIGC-LND — Eccellenza'),
  ('team', 'Calcio a 11 maschile::FIGC-LND — Promozione', 'Calcio a 11 maschile — FIGC-LND — Promozione'),
  ('team', 'Calcio a 11 maschile::FIGC-LND — Prima Categoria', 'Calcio a 11 maschile — FIGC-LND — Prima Categoria'),
  ('team', 'Calcio a 11 maschile::FIGC-LND — Seconda Categoria', 'Calcio a 11 maschile — FIGC-LND — Seconda Categoria'),
  ('team', 'Calcio a 11 maschile::FIGC-LND — Terza Categoria', 'Calcio a 11 maschile — FIGC-LND — Terza Categoria'),
  ('team', 'Calcio a 11 maschile::FIGC-LND — Amatori', 'Calcio a 11 maschile — FIGC-LND — Amatori'),
  ('team', 'Calcio a 11 maschile::CSI — Open Eccellenza', 'Calcio a 11 maschile — CSI — Open Eccellenza'),
  ('team', 'Calcio a 11 maschile::CSI — Open A', 'Calcio a 11 maschile — CSI — Open A'),
  ('team', 'Calcio a 11 maschile::CSI — Open B', 'Calcio a 11 maschile — CSI — Open B'),
  ('team', 'Calcio a 11 maschile::CSI — Master', 'Calcio a 11 maschile — CSI — Master'),
  ('team', 'Calcio a 11 maschile::UISP — Serie A1', 'Calcio a 11 maschile — UISP — Serie A1'),
  ('team', 'Calcio a 11 maschile::UISP — Serie A2', 'Calcio a 11 maschile — UISP — Serie A2'),
  ('team', 'Calcio a 11 maschile::Tornei', 'Calcio a 11 maschile — Tornei'),
  ('team', 'Calcio a 11 maschile::Altra categoria', 'Calcio a 11 maschile — Altra categoria'),
  ('team', 'Calcio a 8 maschile::Lega Calcio a 8 — Serie A', 'Calcio a 8 maschile — Lega Calcio a 8 — Serie A'),
  ('team', 'Calcio a 8 maschile::Lega Calcio a 8 — Serie A2', 'Calcio a 8 maschile — Lega Calcio a 8 — Serie A2'),
  ('team', 'Calcio a 8 maschile::Lega Calcio a 8 — Serie B', 'Calcio a 8 maschile — Lega Calcio a 8 — Serie B'),
  ('team', 'Calcio a 8 maschile::UISP', 'Calcio a 8 maschile — UISP'),
  ('team', 'Calcio a 8 maschile::AICS', 'Calcio a 8 maschile — AICS'),
  ('team', 'Calcio a 8 maschile::ASI', 'Calcio a 8 maschile — ASI'),
  ('team', 'Calcio a 8 maschile::Tornei', 'Calcio a 8 maschile — Tornei'),
  ('team', 'Calcio a 8 maschile::Altra categoria', 'Calcio a 8 maschile — Altra categoria'),
  ('team', 'Calcio a 7 maschile::FIGC-LND — Amatori', 'Calcio a 7 maschile — FIGC-LND — Amatori'),
  ('team', 'Calcio a 7 maschile::CSI — Open / Amatori', 'Calcio a 7 maschile — CSI — Open / Amatori'),
  ('team', 'Calcio a 7 maschile::CSI — Open Eccellenza', 'Calcio a 7 maschile — CSI — Open Eccellenza'),
  ('team', 'Calcio a 7 maschile::CSI — Open A', 'Calcio a 7 maschile — CSI — Open A'),
  ('team', 'Calcio a 7 maschile::CSI — Open B', 'Calcio a 7 maschile — CSI — Open B'),
  ('team', 'Calcio a 7 maschile::CSI — Open C', 'Calcio a 7 maschile — CSI — Open C'),
  ('team', 'Calcio a 7 maschile::CSI — Open Serie A', 'Calcio a 7 maschile — CSI — Open Serie A'),
  ('team', 'Calcio a 7 maschile::CSI — Open Serie B', 'Calcio a 7 maschile — CSI — Open Serie B'),
  ('team', 'Calcio a 7 maschile::CSI — Open Serie C', 'Calcio a 7 maschile — CSI — Open Serie C'),
  ('team', 'Calcio a 7 maschile::CSI — Open Golden League', 'Calcio a 7 maschile — CSI — Open Golden League'),
  ('team', 'Calcio a 7 maschile::CSI — Open Silver League', 'Calcio a 7 maschile — CSI — Open Silver League'),
  ('team', 'Calcio a 7 maschile::CSI — Open Bronze League', 'Calcio a 7 maschile — CSI — Open Bronze League'),
  ('team', 'Calcio a 7 maschile::CSI — Master Senior', 'Calcio a 7 maschile — CSI — Master Senior'),
  ('team', 'Calcio a 7 maschile::Tornei', 'Calcio a 7 maschile — Tornei'),
  ('team', 'Calcio a 7 maschile::Altra categoria', 'Calcio a 7 maschile — Altra categoria'),
  ('team', 'Calcio a 5 maschile::FIGC-LND — Serie A', 'Calcio a 5 maschile — FIGC-LND — Serie A'),
  ('team', 'Calcio a 5 maschile::FIGC-LND — Serie A2 Élite', 'Calcio a 5 maschile — FIGC-LND — Serie A2 Élite'),
  ('team', 'Calcio a 5 maschile::FIGC-LND — Serie A2', 'Calcio a 5 maschile — FIGC-LND — Serie A2'),
  ('team', 'Calcio a 5 maschile::FIGC-LND — Serie B', 'Calcio a 5 maschile — FIGC-LND — Serie B'),
  ('team', 'Calcio a 5 maschile::FIGC-LND — Serie C1', 'Calcio a 5 maschile — FIGC-LND — Serie C1'),
  ('team', 'Calcio a 5 maschile::FIGC-LND — Serie C2', 'Calcio a 5 maschile — FIGC-LND — Serie C2'),
  ('team', 'Calcio a 5 maschile::FIGC-LND — Serie C regionale', 'Calcio a 5 maschile — FIGC-LND — Serie C regionale'),
  ('team', 'Calcio a 5 maschile::FIGC-LND — Serie D', 'Calcio a 5 maschile — FIGC-LND — Serie D'),
  ('team', 'Calcio a 5 maschile::CSI — Open', 'Calcio a 5 maschile — CSI — Open'),
  ('team', 'Calcio a 5 maschile::Tornei', 'Calcio a 5 maschile — Tornei'),
  ('team', 'Calcio a 5 maschile::Altra categoria', 'Calcio a 5 maschile — Altra categoria'),
  ('team', 'Calcio a 11 femminile::FIGC — Serie A Women', 'Calcio a 11 femminile — FIGC — Serie A Women'),
  ('team', 'Calcio a 11 femminile::FIGC — Serie B', 'Calcio a 11 femminile — FIGC — Serie B'),
  ('team', 'Calcio a 11 femminile::FIGC-LND — Serie C', 'Calcio a 11 femminile — FIGC-LND — Serie C'),
  ('team', 'Calcio a 11 femminile::FIGC-LND — Eccellenza', 'Calcio a 11 femminile — FIGC-LND — Eccellenza'),
  ('team', 'Calcio a 11 femminile::FIGC-LND — Promozione', 'Calcio a 11 femminile — FIGC-LND — Promozione'),
  ('team', 'Calcio a 11 femminile::Tornei', 'Calcio a 11 femminile — Tornei'),
  ('team', 'Calcio a 11 femminile::Altra categoria', 'Calcio a 11 femminile — Altra categoria'),
  ('team', 'Calcio a 8 femminile::UISP — Top League', 'Calcio a 8 femminile — UISP — Top League'),
  ('team', 'Calcio a 8 femminile::UISP — Fun League', 'Calcio a 8 femminile — UISP — Fun League'),
  ('team', 'Calcio a 8 femminile::UISP', 'Calcio a 8 femminile — UISP'),
  ('team', 'Calcio a 8 femminile::Tornei', 'Calcio a 8 femminile — Tornei'),
  ('team', 'Calcio a 8 femminile::Altra categoria', 'Calcio a 8 femminile — Altra categoria'),
  ('team', 'Calcio a 7 femminile::CSI — Open', 'Calcio a 7 femminile — CSI — Open'),
  ('team', 'Calcio a 7 femminile::CSI — Open Eccellenza', 'Calcio a 7 femminile — CSI — Open Eccellenza'),
  ('team', 'Calcio a 7 femminile::CSI — Open A', 'Calcio a 7 femminile — CSI — Open A'),
  ('team', 'Calcio a 7 femminile::CSI — Open B', 'Calcio a 7 femminile — CSI — Open B'),
  ('team', 'Calcio a 7 femminile::Tornei', 'Calcio a 7 femminile — Tornei'),
  ('team', 'Calcio a 7 femminile::Altra categoria', 'Calcio a 7 femminile — Altra categoria'),
  ('team', 'Calcio a 5 femminile::FIGC-LND — Serie A', 'Calcio a 5 femminile — FIGC-LND — Serie A'),
  ('team', 'Calcio a 5 femminile::FIGC-LND — Serie B', 'Calcio a 5 femminile — FIGC-LND — Serie B'),
  ('team', 'Calcio a 5 femminile::FIGC-LND — Serie C / Campionato regionale', 'Calcio a 5 femminile — FIGC-LND — Serie C / Campionato regionale'),
  ('team', 'Calcio a 5 femminile::FIGC-LND — Serie D', 'Calcio a 5 femminile — FIGC-LND — Serie D'),
  ('team', 'Calcio a 5 femminile::Tornei', 'Calcio a 5 femminile — Tornei'),
  ('team', 'Calcio a 5 femminile::Altra categoria', 'Calcio a 5 femminile — Altra categoria'),
  ('category', 'Calcio a 11 maschile::FIGC — Serie A', 'Calcio a 11 maschile — FIGC — Serie A'),
  ('category', 'Calcio a 11 maschile::FIGC — Serie B', 'Calcio a 11 maschile — FIGC — Serie B'),
  ('category', 'Calcio a 11 maschile::FIGC — Serie C', 'Calcio a 11 maschile — FIGC — Serie C'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Serie D', 'Calcio a 11 maschile — FIGC-LND — Serie D'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Eccellenza', 'Calcio a 11 maschile — FIGC-LND — Eccellenza'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Promozione', 'Calcio a 11 maschile — FIGC-LND — Promozione'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Prima Categoria', 'Calcio a 11 maschile — FIGC-LND — Prima Categoria'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Seconda Categoria', 'Calcio a 11 maschile — FIGC-LND — Seconda Categoria'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Terza Categoria', 'Calcio a 11 maschile — FIGC-LND — Terza Categoria'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Amatori', 'Calcio a 11 maschile — FIGC-LND — Amatori'),
  ('category', 'Calcio a 11 maschile::CSI — Open Eccellenza', 'Calcio a 11 maschile — CSI — Open Eccellenza'),
  ('category', 'Calcio a 11 maschile::CSI — Open A', 'Calcio a 11 maschile — CSI — Open A'),
  ('category', 'Calcio a 11 maschile::CSI — Open B', 'Calcio a 11 maschile — CSI — Open B'),
  ('category', 'Calcio a 11 maschile::CSI — Master', 'Calcio a 11 maschile — CSI — Master'),
  ('category', 'Calcio a 11 maschile::UISP — Serie A1', 'Calcio a 11 maschile — UISP — Serie A1'),
  ('category', 'Calcio a 11 maschile::UISP — Serie A2', 'Calcio a 11 maschile — UISP — Serie A2'),
  ('category', 'Calcio a 11 maschile::Tornei', 'Calcio a 11 maschile — Tornei'),
  ('category', 'Calcio a 11 maschile::Altra categoria', 'Calcio a 11 maschile — Altra categoria'),
  ('category', 'Calcio a 8 maschile::Lega Calcio a 8 — Serie A', 'Calcio a 8 maschile — Lega Calcio a 8 — Serie A'),
  ('category', 'Calcio a 8 maschile::Lega Calcio a 8 — Serie A2', 'Calcio a 8 maschile — Lega Calcio a 8 — Serie A2'),
  ('category', 'Calcio a 8 maschile::Lega Calcio a 8 — Serie B', 'Calcio a 8 maschile — Lega Calcio a 8 — Serie B'),
  ('category', 'Calcio a 8 maschile::UISP', 'Calcio a 8 maschile — UISP'),
  ('category', 'Calcio a 8 maschile::AICS', 'Calcio a 8 maschile — AICS'),
  ('category', 'Calcio a 8 maschile::ASI', 'Calcio a 8 maschile — ASI'),
  ('category', 'Calcio a 8 maschile::Tornei', 'Calcio a 8 maschile — Tornei'),
  ('category', 'Calcio a 8 maschile::Altra categoria', 'Calcio a 8 maschile — Altra categoria'),
  ('category', 'Calcio a 7 maschile::FIGC-LND — Amatori', 'Calcio a 7 maschile — FIGC-LND — Amatori'),
  ('category', 'Calcio a 7 maschile::CSI — Open / Amatori', 'Calcio a 7 maschile — CSI — Open / Amatori'),
  ('category', 'Calcio a 7 maschile::CSI — Open Eccellenza', 'Calcio a 7 maschile — CSI — Open Eccellenza'),
  ('category', 'Calcio a 7 maschile::CSI — Open A', 'Calcio a 7 maschile — CSI — Open A'),
  ('category', 'Calcio a 7 maschile::CSI — Open B', 'Calcio a 7 maschile — CSI — Open B'),
  ('category', 'Calcio a 7 maschile::CSI — Open C', 'Calcio a 7 maschile — CSI — Open C'),
  ('category', 'Calcio a 7 maschile::CSI — Open Serie A', 'Calcio a 7 maschile — CSI — Open Serie A'),
  ('category', 'Calcio a 7 maschile::CSI — Open Serie B', 'Calcio a 7 maschile — CSI — Open Serie B'),
  ('category', 'Calcio a 7 maschile::CSI — Open Serie C', 'Calcio a 7 maschile — CSI — Open Serie C'),
  ('category', 'Calcio a 7 maschile::CSI — Open Golden League', 'Calcio a 7 maschile — CSI — Open Golden League'),
  ('category', 'Calcio a 7 maschile::CSI — Open Silver League', 'Calcio a 7 maschile — CSI — Open Silver League'),
  ('category', 'Calcio a 7 maschile::CSI — Open Bronze League', 'Calcio a 7 maschile — CSI — Open Bronze League'),
  ('category', 'Calcio a 7 maschile::CSI — Master Senior', 'Calcio a 7 maschile — CSI — Master Senior'),
  ('category', 'Calcio a 7 maschile::Tornei', 'Calcio a 7 maschile — Tornei'),
  ('category', 'Calcio a 7 maschile::Altra categoria', 'Calcio a 7 maschile — Altra categoria'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Serie A', 'Calcio a 5 maschile — FIGC-LND — Serie A'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Serie A2 Élite', 'Calcio a 5 maschile — FIGC-LND — Serie A2 Élite'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Serie A2', 'Calcio a 5 maschile — FIGC-LND — Serie A2'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Serie B', 'Calcio a 5 maschile — FIGC-LND — Serie B'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Serie C1', 'Calcio a 5 maschile — FIGC-LND — Serie C1'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Serie C2', 'Calcio a 5 maschile — FIGC-LND — Serie C2'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Serie C regionale', 'Calcio a 5 maschile — FIGC-LND — Serie C regionale'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Serie D', 'Calcio a 5 maschile — FIGC-LND — Serie D'),
  ('category', 'Calcio a 5 maschile::CSI — Open', 'Calcio a 5 maschile — CSI — Open'),
  ('category', 'Calcio a 5 maschile::Tornei', 'Calcio a 5 maschile — Tornei'),
  ('category', 'Calcio a 5 maschile::Altra categoria', 'Calcio a 5 maschile — Altra categoria'),
  ('category', 'Calcio a 11 femminile::FIGC — Serie A Women', 'Calcio a 11 femminile — FIGC — Serie A Women'),
  ('category', 'Calcio a 11 femminile::FIGC — Serie B', 'Calcio a 11 femminile — FIGC — Serie B'),
  ('category', 'Calcio a 11 femminile::FIGC-LND — Serie C', 'Calcio a 11 femminile — FIGC-LND — Serie C'),
  ('category', 'Calcio a 11 femminile::FIGC-LND — Eccellenza', 'Calcio a 11 femminile — FIGC-LND — Eccellenza'),
  ('category', 'Calcio a 11 femminile::FIGC-LND — Promozione', 'Calcio a 11 femminile — FIGC-LND — Promozione'),
  ('category', 'Calcio a 11 femminile::Tornei', 'Calcio a 11 femminile — Tornei'),
  ('category', 'Calcio a 11 femminile::Altra categoria', 'Calcio a 11 femminile — Altra categoria'),
  ('category', 'Calcio a 8 femminile::UISP — Top League', 'Calcio a 8 femminile — UISP — Top League'),
  ('category', 'Calcio a 8 femminile::UISP — Fun League', 'Calcio a 8 femminile — UISP — Fun League'),
  ('category', 'Calcio a 8 femminile::UISP', 'Calcio a 8 femminile — UISP'),
  ('category', 'Calcio a 8 femminile::Tornei', 'Calcio a 8 femminile — Tornei'),
  ('category', 'Calcio a 8 femminile::Altra categoria', 'Calcio a 8 femminile — Altra categoria'),
  ('category', 'Calcio a 7 femminile::CSI — Open', 'Calcio a 7 femminile — CSI — Open'),
  ('category', 'Calcio a 7 femminile::CSI — Open Eccellenza', 'Calcio a 7 femminile — CSI — Open Eccellenza'),
  ('category', 'Calcio a 7 femminile::CSI — Open A', 'Calcio a 7 femminile — CSI — Open A'),
  ('category', 'Calcio a 7 femminile::CSI — Open B', 'Calcio a 7 femminile — CSI — Open B'),
  ('category', 'Calcio a 7 femminile::Tornei', 'Calcio a 7 femminile — Tornei'),
  ('category', 'Calcio a 7 femminile::Altra categoria', 'Calcio a 7 femminile — Altra categoria'),
  ('category', 'Calcio a 5 femminile::FIGC-LND — Serie A', 'Calcio a 5 femminile — FIGC-LND — Serie A'),
  ('category', 'Calcio a 5 femminile::FIGC-LND — Serie B', 'Calcio a 5 femminile — FIGC-LND — Serie B'),
  ('category', 'Calcio a 5 femminile::FIGC-LND — Serie C / Campionato regionale', 'Calcio a 5 femminile — FIGC-LND — Serie C / Campionato regionale'),
  ('category', 'Calcio a 5 femminile::FIGC-LND — Serie D', 'Calcio a 5 femminile — FIGC-LND — Serie D'),
  ('category', 'Calcio a 5 femminile::Tornei', 'Calcio a 5 femminile — Tornei'),
  ('category', 'Calcio a 5 femminile::Altra categoria', 'Calcio a 5 femminile — Altra categoria'),
  ('category', 'Serie C', 'Calcio a 11 maschile — FIGC — Serie C'),
  ('category', 'Calcio 11 (Maschile)::Serie C', 'Calcio a 11 maschile — FIGC — Serie C'),
  ('category', 'Serie D', 'Calcio a 11 maschile — FIGC-LND — Serie D'),
  ('category', 'Calcio 11 (Maschile)::Serie D', 'Calcio a 11 maschile — FIGC-LND — Serie D'),
  ('category', 'Eccellenza', 'Calcio a 11 maschile — FIGC-LND — Eccellenza'),
  ('category', 'Calcio 11 (Maschile)::Eccellenza', 'Calcio a 11 maschile — FIGC-LND — Eccellenza'),
  ('category', 'Promozione', 'Calcio a 11 maschile — FIGC-LND — Promozione'),
  ('category', 'Calcio 11 (Maschile)::Promozione', 'Calcio a 11 maschile — FIGC-LND — Promozione'),
  ('category', 'Prima Categoria', 'Calcio a 11 maschile — FIGC-LND — Prima Categoria'),
  ('category', 'Calcio 11 (Maschile)::Prima Categoria', 'Calcio a 11 maschile — FIGC-LND — Prima Categoria'),
  ('category', 'Seconda Categoria', 'Calcio a 11 maschile — FIGC-LND — Seconda Categoria'),
  ('category', 'Calcio 11 (Maschile)::Seconda Categoria', 'Calcio a 11 maschile — FIGC-LND — Seconda Categoria'),
  ('category', 'Terza Categoria', 'Calcio a 11 maschile — FIGC-LND — Terza Categoria'),
  ('category', 'Calcio 11 (Maschile)::Terza Categoria', 'Calcio a 11 maschile — FIGC-LND — Terza Categoria'),
  ('category', 'Primavera 1', 'Calcio 11 (Maschile) · Primavera 1'),
  ('category', 'Calcio 11 (Maschile)::Primavera 1', 'Calcio 11 (Maschile) · Primavera 1'),
  ('category', 'Primavera 2', 'Calcio 11 (Maschile) · Primavera 2'),
  ('category', 'Calcio 11 (Maschile)::Primavera 2', 'Calcio 11 (Maschile) · Primavera 2'),
  ('category', 'Primavera 3', 'Calcio 11 (Maschile) · Primavera 3'),
  ('category', 'Calcio 11 (Maschile)::Primavera 3', 'Calcio 11 (Maschile) · Primavera 3'),
  ('category', 'Primavera 4', 'Calcio 11 (Maschile) · Primavera 4'),
  ('category', 'Calcio 11 (Maschile)::Primavera 4', 'Calcio 11 (Maschile) · Primavera 4'),
  ('category', 'Juniores Nazionali', 'Calcio 11 (Maschile) · Juniores Nazionali'),
  ('category', 'Calcio 11 (Maschile)::Juniores Nazionali', 'Calcio 11 (Maschile) · Juniores Nazionali'),
  ('category', 'Juniores Regionali', 'Calcio 11 (Maschile) · Juniores Regionali'),
  ('category', 'Calcio 11 (Maschile)::Juniores Regionali', 'Calcio 11 (Maschile) · Juniores Regionali'),
  ('category', 'Juniores Provinciali', 'Calcio 11 (Maschile) · Juniores Provinciali'),
  ('category', 'Calcio 11 (Maschile)::Juniores Provinciali', 'Calcio 11 (Maschile) · Juniores Provinciali'),
  ('category', 'Under 18 Nazionale', 'Calcio 11 (Maschile) · Under 18 Nazionale'),
  ('category', 'Calcio 11 (Maschile)::Under 18 Nazionale', 'Calcio 11 (Maschile) · Under 18 Nazionale'),
  ('category', 'Under 17 Nazionali', 'Calcio 11 (Maschile) · Under 17 Nazionali'),
  ('category', 'Calcio 11 (Maschile)::Under 17 Nazionali', 'Calcio 11 (Maschile) · Under 17 Nazionali'),
  ('category', 'Under 17 Regionali', 'Calcio 11 (Maschile) · Under 17 Regionali'),
  ('category', 'Calcio 11 (Maschile)::Under 17 Regionali', 'Calcio 11 (Maschile) · Under 17 Regionali'),
  ('category', 'Under 17 Provinciali', 'Calcio 11 (Maschile) · Under 17 Provinciali'),
  ('category', 'Calcio 11 (Maschile)::Under 17 Provinciali', 'Calcio 11 (Maschile) · Under 17 Provinciali'),
  ('category', 'Under 16 Nazionali', 'Calcio 11 (Maschile) · Under 16 Nazionali'),
  ('category', 'Calcio 11 (Maschile)::Under 16 Nazionali', 'Calcio 11 (Maschile) · Under 16 Nazionali'),
  ('category', 'Under 16 Regionali', 'Calcio 11 (Maschile) · Under 16 Regionali'),
  ('category', 'Calcio 11 (Maschile)::Under 16 Regionali', 'Calcio 11 (Maschile) · Under 16 Regionali'),
  ('category', 'Under 16 Provinciali', 'Calcio 11 (Maschile) · Under 16 Provinciali'),
  ('category', 'Calcio 11 (Maschile)::Under 16 Provinciali', 'Calcio 11 (Maschile) · Under 16 Provinciali'),
  ('category', 'Under 15 Nazionali', 'Calcio 11 (Maschile) · Under 15 Nazionali'),
  ('category', 'Calcio 11 (Maschile)::Under 15 Nazionali', 'Calcio 11 (Maschile) · Under 15 Nazionali'),
  ('category', 'Under 15 Regionali', 'Calcio 11 (Maschile) · Under 15 Regionali'),
  ('category', 'Calcio 11 (Maschile)::Under 15 Regionali', 'Calcio 11 (Maschile) · Under 15 Regionali'),
  ('category', 'Under 15 Provinciali', 'Calcio 11 (Maschile) · Under 15 Provinciali'),
  ('category', 'Calcio 11 (Maschile)::Under 15 Provinciali', 'Calcio 11 (Maschile) · Under 15 Provinciali'),
  ('category', 'Calcio 7 (Maschile)::Open Eccellenza', 'Calcio a 7 maschile — CSI — Open Eccellenza'),
  ('category', 'Calcio 7 (Maschile)::Open Serie A', 'Calcio a 7 maschile — CSI — Open Serie A'),
  ('category', 'Calcio 7 (Maschile)::Open Serie B', 'Calcio a 7 maschile — CSI — Open Serie B'),
  ('category', 'Open Serie C1', 'Calcio 7 (Maschile) · Open Serie C1'),
  ('category', 'Calcio 7 (Maschile)::Open Serie C1', 'Calcio 7 (Maschile) · Open Serie C1'),
  ('category', 'Open Serie C2', 'Calcio 7 (Maschile) · Open Serie C2'),
  ('category', 'Calcio 7 (Maschile)::Open Serie C2', 'Calcio 7 (Maschile) · Open Serie C2'),
  ('category', 'Open A', 'Calcio a 7 maschile — CSI — Open A'),
  ('category', 'Calcio 7 (Maschile)::Open A', 'Calcio a 7 maschile — CSI — Open A'),
  ('category', 'Open B', 'Calcio a 7 maschile — CSI — Open B'),
  ('category', 'Calcio 7 (Maschile)::Open B', 'Calcio a 7 maschile — CSI — Open B'),
  ('category', 'Open C', 'Calcio a 7 maschile — CSI — Open C'),
  ('category', 'Calcio 7 (Maschile)::Open C', 'Calcio a 7 maschile — CSI — Open C'),
  ('category', 'Open Divisione Unica', 'Calcio 7 (Maschile) · Open Divisione Unica'),
  ('category', 'Calcio 7 (Maschile)::Open Divisione Unica', 'Calcio 7 (Maschile) · Open Divisione Unica'),
  ('category', 'Top Junior', 'Calcio 7 (Maschile) · Top Junior'),
  ('category', 'Calcio 7 (Maschile)::Top Junior', 'Calcio 7 (Maschile) · Top Junior'),
  ('category', 'Calcio 7 (Maschile)::Under 19', 'Calcio 7 (Maschile) · Under 19'),
  ('category', 'Juniores', 'Calcio 7 (Maschile) · Juniores'),
  ('category', 'Calcio 7 (Maschile)::Juniores', 'Calcio 7 (Maschile) · Juniores'),
  ('category', 'Calcio 7 (Maschile)::Under 17', 'Calcio 7 (Maschile) · Under 17'),
  ('category', 'Under 16', 'Calcio 7 (Maschile) · Under 16'),
  ('category', 'Calcio 7 (Maschile)::Under 16', 'Calcio 7 (Maschile) · Under 16'),
  ('category', 'Allievi', 'Calcio 7 (Maschile) · Allievi'),
  ('category', 'Calcio 7 (Maschile)::Allievi', 'Calcio 7 (Maschile) · Allievi'),
  ('category', 'Calcio 7 (Maschile)::Under 15', 'Calcio 7 (Maschile) · Under 15'),
  ('category', 'Calcio 5 (Maschile)::Serie A', 'Calcio a 5 maschile — FIGC-LND — Serie A'),
  ('category', 'Serie A2 Élite', 'Calcio a 5 maschile — FIGC-LND — Serie A2 Élite'),
  ('category', 'Calcio 5 (Maschile)::Serie A2 Élite', 'Calcio a 5 maschile — FIGC-LND — Serie A2 Élite'),
  ('category', 'Serie A2', 'Calcio a 5 maschile — FIGC-LND — Serie A2'),
  ('category', 'Calcio 5 (Maschile)::Serie A2', 'Calcio a 5 maschile — FIGC-LND — Serie A2'),
  ('category', 'Calcio 5 (Maschile)::Serie B', 'Calcio a 5 maschile — FIGC-LND — Serie B'),
  ('category', 'Serie C1', 'Calcio a 5 maschile — FIGC-LND — Serie C1'),
  ('category', 'Calcio 5 (Maschile)::Serie C1', 'Calcio a 5 maschile — FIGC-LND — Serie C1'),
  ('category', 'Serie C2', 'Calcio a 5 maschile — FIGC-LND — Serie C2'),
  ('category', 'Calcio 5 (Maschile)::Serie C2', 'Calcio a 5 maschile — FIGC-LND — Serie C2'),
  ('category', 'Calcio 5 (Maschile)::Serie D', 'Calcio a 5 maschile — FIGC-LND — Serie D'),
  ('category', 'Under 21', 'Calcio 5 (Maschile) · Under 21'),
  ('category', 'Calcio 5 (Maschile)::Under 21', 'Calcio 5 (Maschile) · Under 21'),
  ('category', 'Under 19 Nazionali', 'Calcio 5 (Maschile) · Under 19 Nazionali'),
  ('category', 'Calcio 5 (Maschile)::Under 19 Nazionali', 'Calcio 5 (Maschile) · Under 19 Nazionali'),
  ('category', 'Under 19 Regionali', 'Calcio 5 (Maschile) · Under 19 Regionali'),
  ('category', 'Calcio 5 (Maschile)::Under 19 Regionali', 'Calcio 5 (Maschile) · Under 19 Regionali'),
  ('category', 'Calcio 5 (Maschile)::Under 17', 'Calcio 5 (Maschile) · Under 17'),
  ('category', 'Calcio 5 (Maschile)::Under 15', 'Calcio 5 (Maschile) · Under 15'),
  ('category', 'Serie A Femminile', 'Calcio a 11 femminile — FIGC — Serie A Women'),
  ('category', 'Calcio 11 (Femminile)::Serie A Femminile', 'Calcio a 11 femminile — FIGC — Serie A Women'),
  ('category', 'Serie B Femminile', 'Calcio a 11 femminile — FIGC — Serie B'),
  ('category', 'Calcio 11 (Femminile)::Serie B Femminile', 'Calcio a 11 femminile — FIGC — Serie B'),
  ('category', 'Serie C Femminile', 'Calcio a 11 femminile — FIGC-LND — Serie C'),
  ('category', 'Calcio 11 (Femminile)::Serie C Femminile', 'Calcio a 11 femminile — FIGC-LND — Serie C'),
  ('category', 'Eccellenza Femminile', 'Calcio a 11 femminile — FIGC-LND — Eccellenza'),
  ('category', 'Calcio 11 (Femminile)::Eccellenza Femminile', 'Calcio a 11 femminile — FIGC-LND — Eccellenza'),
  ('category', 'Campionato Primavera 1', 'Calcio 11 (Femminile) · Campionato Primavera 1'),
  ('category', 'Calcio 11 (Femminile)::Campionato Primavera 1', 'Calcio 11 (Femminile) · Campionato Primavera 1'),
  ('category', 'Campionato Primavera 2', 'Calcio 11 (Femminile) · Campionato Primavera 2'),
  ('category', 'Calcio 11 (Femminile)::Campionato Primavera 2', 'Calcio 11 (Femminile) · Campionato Primavera 2'),
  ('category', 'Under 17 Femminile', 'Calcio 11 (Femminile) · Under 17 Femminile'),
  ('category', 'Calcio 11 (Femminile)::Under 17 Femminile', 'Calcio 11 (Femminile) · Under 17 Femminile'),
  ('category', 'Under 15 Femminile', 'Calcio 11 (Femminile) · Under 15 Femminile'),
  ('category', 'Calcio 11 (Femminile)::Under 15 Femminile', 'Calcio 11 (Femminile) · Under 15 Femminile'),
  ('category', 'Calcio 7 (Femminile)::Open Eccellenza', 'Calcio a 7 femminile — CSI — Open Eccellenza'),
  ('category', 'Calcio 7 (Femminile)::Open Serie A', 'Calcio 7 (Femminile) · Open Serie A'),
  ('category', 'Calcio 7 (Femminile)::Open Serie B', 'Calcio 7 (Femminile) · Open Serie B'),
  ('category', 'Calcio 7 (Femminile)::Under 19', 'Calcio 7 (Femminile) · Under 19'),
  ('category', 'Calcio 7 (Femminile)::Under 17', 'Calcio 7 (Femminile) · Under 17'),
  ('category', 'Calcio 7 (Femminile)::Under 15', 'Calcio 7 (Femminile) · Under 15'),
  ('category', 'Calcio 5 (Femminile)::Serie A', 'Calcio a 5 femminile — FIGC-LND — Serie A'),
  ('category', 'Calcio 5 (Femminile)::Serie B', 'Calcio a 5 femminile — FIGC-LND — Serie B'),
  ('category', 'Calcio 5 (Femminile)::Serie C', 'Calcio a 5 femminile — FIGC-LND — Serie C / Campionato regionale'),
  ('category', 'Calcio 5 (Femminile)::Serie D', 'Calcio a 5 femminile — FIGC-LND — Serie D'),
  ('category', 'Calcio 5 (Femminile)::Under 19', 'Calcio 5 (Femminile) · Under 19'),
  ('category', 'Calcio 5 (Femminile)::Under 17', 'Calcio 5 (Femminile) · Under 17'),
  ('category', 'Calcio 5 (Femminile)::Under 15', 'Calcio 5 (Femminile) · Under 15'),
  ('category', 'Calcio a 11 maschile::Qualsiasi', 'Calcio a 11 maschile — Qualsiasi'),
  ('category', 'FIGC — Under 15 nazionale Serie A e B', 'Calcio a 11 maschile — FIGC — Under 15 nazionale Serie A e B'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 15 nazionale Serie A e B', 'Calcio a 11 maschile — FIGC — Under 15 nazionale Serie A e B'),
  ('category', 'FIGC — Under 15 nazionale Serie C', 'Calcio a 11 maschile — FIGC — Under 15 nazionale Serie C'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 15 nazionale Serie C', 'Calcio a 11 maschile — FIGC — Under 15 nazionale Serie C'),
  ('category', 'FIGC — Under 15 regionale Élite', 'Calcio a 11 maschile — FIGC — Under 15 regionale Élite'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 15 regionale Élite', 'Calcio a 11 maschile — FIGC — Under 15 regionale Élite'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 15 regionale', 'Calcio a 11 maschile — FIGC — Under 15 regionale'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 15 provinciale / interprovinciale', 'Calcio a 11 maschile — FIGC — Under 15 provinciale / interprovinciale'),
  ('category', 'FIGC — Under 16 nazionale Serie A e B', 'Calcio a 11 maschile — FIGC — Under 16 nazionale Serie A e B'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 16 nazionale Serie A e B', 'Calcio a 11 maschile — FIGC — Under 16 nazionale Serie A e B'),
  ('category', 'FIGC — Under 16 nazionale Serie C', 'Calcio a 11 maschile — FIGC — Under 16 nazionale Serie C'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 16 nazionale Serie C', 'Calcio a 11 maschile — FIGC — Under 16 nazionale Serie C'),
  ('category', 'FIGC — Under 16 regionale', 'Calcio a 11 maschile — FIGC — Under 16 regionale'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 16 regionale', 'Calcio a 11 maschile — FIGC — Under 16 regionale'),
  ('category', 'FIGC — Under 16 provinciale / interprovinciale', 'Calcio a 11 maschile — FIGC — Under 16 provinciale / interprovinciale'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 16 provinciale / interprovinciale', 'Calcio a 11 maschile — FIGC — Under 16 provinciale / interprovinciale'),
  ('category', 'FIGC — Under 17 nazionale Serie A e B', 'Calcio a 11 maschile — FIGC — Under 17 nazionale Serie A e B'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 17 nazionale Serie A e B', 'Calcio a 11 maschile — FIGC — Under 17 nazionale Serie A e B'),
  ('category', 'FIGC — Under 17 nazionale Serie C', 'Calcio a 11 maschile — FIGC — Under 17 nazionale Serie C'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 17 nazionale Serie C', 'Calcio a 11 maschile — FIGC — Under 17 nazionale Serie C'),
  ('category', 'FIGC — Under 17 regionale Élite', 'Calcio a 11 maschile — FIGC — Under 17 regionale Élite'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 17 regionale Élite', 'Calcio a 11 maschile — FIGC — Under 17 regionale Élite'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 17 regionale', 'Calcio a 11 maschile — FIGC — Under 17 regionale'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 17 provinciale / interprovinciale', 'Calcio a 11 maschile — FIGC — Under 17 provinciale / interprovinciale'),
  ('category', 'FIGC — Under 18 nazionale professionisti', 'Calcio a 11 maschile — FIGC — Under 18 nazionale professionisti'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 18 nazionale professionisti', 'Calcio a 11 maschile — FIGC — Under 18 nazionale professionisti'),
  ('category', 'FIGC — Under 18 regionale', 'Calcio a 11 maschile — FIGC — Under 18 regionale'),
  ('category', 'Calcio a 11 maschile::FIGC — Under 18 regionale', 'Calcio a 11 maschile — FIGC — Under 18 regionale'),
  ('category', 'FIGC-LND — Juniores Under 19 nazionale', 'Calcio a 11 maschile — FIGC-LND — Juniores Under 19 nazionale'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Juniores Under 19 nazionale', 'Calcio a 11 maschile — FIGC-LND — Juniores Under 19 nazionale'),
  ('category', 'FIGC-LND — Juniores Under 19 regionale Élite', 'Calcio a 11 maschile — FIGC-LND — Juniores Under 19 regionale Élite'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Juniores Under 19 regionale Élite', 'Calcio a 11 maschile — FIGC-LND — Juniores Under 19 regionale Élite'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Juniores Under 19 regionale', 'Calcio a 11 maschile — FIGC-LND — Juniores Under 19 regionale'),
  ('category', 'FIGC-LND — Juniores Under 19 provinciale / interprovinciale', 'Calcio a 11 maschile — FIGC-LND — Juniores Under 19 provinciale / interprovinciale'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Juniores Under 19 provinciale / interprovinciale', 'Calcio a 11 maschile — FIGC-LND — Juniores Under 19 provinciale / interprovinciale'),
  ('category', 'FIGC — Primavera 1', 'Calcio a 11 maschile — FIGC — Primavera 1'),
  ('category', 'Calcio a 11 maschile::FIGC — Primavera 1', 'Calcio a 11 maschile — FIGC — Primavera 1'),
  ('category', 'FIGC — Primavera 2', 'Calcio a 11 maschile — FIGC — Primavera 2'),
  ('category', 'Calcio a 11 maschile::FIGC — Primavera 2', 'Calcio a 11 maschile — FIGC — Primavera 2'),
  ('category', 'FIGC — Primavera 3', 'Calcio a 11 maschile — FIGC — Primavera 3'),
  ('category', 'Calcio a 11 maschile::FIGC — Primavera 3', 'Calcio a 11 maschile — FIGC — Primavera 3'),
  ('category', 'FIGC — Primavera 4', 'Calcio a 11 maschile — FIGC — Primavera 4'),
  ('category', 'Calcio a 11 maschile::FIGC — Primavera 4', 'Calcio a 11 maschile — FIGC — Primavera 4'),
  ('category', 'Calcio a 11 maschile::CSI — Under 15', 'Calcio a 11 maschile — CSI — Under 15'),
  ('category', 'Calcio a 11 maschile::CSI — Under 16', 'Calcio a 11 maschile — CSI — Under 16'),
  ('category', 'Calcio a 11 maschile::CSI — Under 17', 'Calcio a 11 maschile — CSI — Under 17'),
  ('category', 'Calcio a 11 maschile::CSI — Under 18', 'Calcio a 11 maschile — CSI — Under 18'),
  ('category', 'Calcio a 11 maschile::CSI — Under 20', 'Calcio a 11 maschile — CSI — Under 20'),
  ('category', 'Calcio a 11 maschile::CSI — Under 22', 'Calcio a 11 maschile — CSI — Under 22'),
  ('category', 'FIGC — Serie C — Nazionale', 'Calcio a 11 maschile — FIGC — Serie C'),
  ('category', 'Calcio a 11 maschile::FIGC — Serie C — Nazionale', 'Calcio a 11 maschile — FIGC — Serie C'),
  ('category', 'FIGC-LND — Serie D — Nazionale', 'Calcio a 11 maschile — FIGC-LND — Serie D'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Serie D — Nazionale', 'Calcio a 11 maschile — FIGC-LND — Serie D'),
  ('category', 'FIGC-LND — Eccellenza — Regionale', 'FIGC-LND — Eccellenza'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Eccellenza — Regionale', 'Calcio a 11 maschile — FIGC-LND — Eccellenza'),
  ('category', 'FIGC-LND — Promozione — Regionale', 'FIGC-LND — Promozione'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Promozione — Regionale', 'Calcio a 11 maschile — FIGC-LND — Promozione'),
  ('category', 'FIGC-LND — Prima Categoria — Regionale', 'Calcio a 11 maschile — FIGC-LND — Prima Categoria'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Prima Categoria — Regionale', 'Calcio a 11 maschile — FIGC-LND — Prima Categoria'),
  ('category', 'FIGC-LND — Seconda Categoria — Territoriale', 'Calcio a 11 maschile — FIGC-LND — Seconda Categoria'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Seconda Categoria — Territoriale', 'Calcio a 11 maschile — FIGC-LND — Seconda Categoria'),
  ('category', 'FIGC-LND — Terza Categoria — Territoriale', 'Calcio a 11 maschile — FIGC-LND — Terza Categoria'),
  ('category', 'Calcio a 11 maschile::FIGC-LND — Terza Categoria — Territoriale', 'Calcio a 11 maschile — FIGC-LND — Terza Categoria'),
  ('category', 'CSI — Master', 'Calcio a 11 maschile — CSI — Master'),
  ('category', 'UISP — Serie A1', 'Calcio a 11 maschile — UISP — Serie A1'),
  ('category', 'UISP — Serie A2', 'Calcio a 11 maschile — UISP — Serie A2'),
  ('category', 'Calcio a 8 maschile::Qualsiasi', 'Calcio a 8 maschile — Qualsiasi'),
  ('category', 'Calcio a 8 maschile::AiCS — Pro League Youth Under 15', 'Calcio a 8 maschile — AiCS — Pro League Youth Under 15'),
  ('category', 'Calcio a 8 maschile::AiCS — Pro League Youth Under 17', 'Calcio a 8 maschile — AiCS — Pro League Youth Under 17'),
  ('category', 'AiCS — Pro League Youth Under 19', 'Calcio a 8 maschile — AiCS — Pro League Youth Under 19'),
  ('category', 'Calcio a 8 maschile::AiCS — Pro League Youth Under 19', 'Calcio a 8 maschile — AiCS — Pro League Youth Under 19'),
  ('category', 'AiCS — Pro League Youth Under 21', 'Calcio a 8 maschile — AiCS — Pro League Youth Under 21'),
  ('category', 'Calcio a 8 maschile::AiCS — Pro League Youth Under 21', 'Calcio a 8 maschile — AiCS — Pro League Youth Under 21'),
  ('category', 'Lega Calcio a 8 — Serie A', 'Calcio a 8 maschile — Lega Calcio a 8 — Serie A'),
  ('category', 'Lega Calcio a 8 — Serie A2', 'Calcio a 8 maschile — Lega Calcio a 8 — Serie A2'),
  ('category', 'Lega Calcio a 8 — Serie B', 'Calcio a 8 maschile — Lega Calcio a 8 — Serie B'),
  ('category', 'Lega Calcio a 8 — Over 35', 'Calcio a 8 maschile — Lega Calcio a 8 — Over 35'),
  ('category', 'Calcio a 8 maschile::Lega Calcio a 8 — Over 35', 'Calcio a 8 maschile — Lega Calcio a 8 — Over 35'),
  ('category', 'Pro League UP — Open', 'Calcio a 8 maschile — Pro League UP — Open'),
  ('category', 'Calcio a 8 maschile::Pro League UP — Open', 'Calcio a 8 maschile — Pro League UP — Open'),
  ('category', 'Calcio a 8 maschile::FIGC-LND — Amatori', 'Calcio a 8 maschile — FIGC-LND — Amatori'),
  ('category', 'AiCS', 'Calcio a 8 maschile — AiCS'),
  ('category', 'Calcio a 8 maschile::AiCS', 'Calcio a 8 maschile — AiCS'),
  ('category', 'ASI', 'Calcio a 8 maschile — ASI'),
  ('category', 'Calcio a 7 maschile::Qualsiasi', 'Calcio a 7 maschile — Qualsiasi'),
  ('category', 'Calcio a 7 maschile::CSI — Under 15', 'Calcio a 7 maschile — CSI — Under 15'),
  ('category', 'Calcio a 7 maschile::CSI — Under 16', 'Calcio a 7 maschile — CSI — Under 16'),
  ('category', 'Calcio a 7 maschile::CSI — Under 17', 'Calcio a 7 maschile — CSI — Under 17'),
  ('category', 'Calcio a 7 maschile::CSI — Under 18', 'Calcio a 7 maschile — CSI — Under 18'),
  ('category', 'Calcio a 7 maschile::CSI — Under 20', 'Calcio a 7 maschile — CSI — Under 20'),
  ('category', 'Calcio a 7 maschile::CSI — Under 22', 'Calcio a 7 maschile — CSI — Under 22'),
  ('category', 'CSI — Allievi', 'Calcio a 7 maschile — CSI — Allievi'),
  ('category', 'Calcio a 7 maschile::CSI — Allievi', 'Calcio a 7 maschile — CSI — Allievi'),
  ('category', 'Calcio a 7 maschile::CSI — Juniores', 'Calcio a 7 maschile — CSI — Juniores'),
  ('category', 'CSI — Top Junior', 'Calcio a 7 maschile — CSI — Top Junior'),
  ('category', 'Calcio a 7 maschile::CSI — Top Junior', 'Calcio a 7 maschile — CSI — Top Junior'),
  ('category', 'CSI — Open / Amatori', 'Calcio a 7 maschile — CSI — Open / Amatori'),
  ('category', 'CSI — Open C', 'Calcio a 7 maschile — CSI — Open C'),
  ('category', 'CSI — Open Serie A', 'Calcio a 7 maschile — CSI — Open Serie A'),
  ('category', 'CSI — Open Serie B', 'Calcio a 7 maschile — CSI — Open Serie B'),
  ('category', 'CSI — Open Serie C', 'Calcio a 7 maschile — CSI — Open Serie C'),
  ('category', 'CSI — Open Golden League', 'Calcio a 7 maschile — CSI — Open Golden League'),
  ('category', 'CSI — Open Silver League', 'Calcio a 7 maschile — CSI — Open Silver League'),
  ('category', 'CSI — Open Bronze League', 'Calcio a 7 maschile — CSI — Open Bronze League'),
  ('category', 'CSI — Master Senior', 'Calcio a 7 maschile — CSI — Master Senior'),
  ('category', 'Calcio a 5 maschile::Qualsiasi', 'Calcio a 5 maschile — Qualsiasi'),
  ('category', 'Calcio a 5 maschile::FIGC — Under 15 regionale', 'Calcio a 5 maschile — FIGC — Under 15 regionale'),
  ('category', 'Calcio a 5 maschile::FIGC — Under 15 provinciale / interprovinciale', 'Calcio a 5 maschile — FIGC — Under 15 provinciale / interprovinciale'),
  ('category', 'Calcio a 5 maschile::FIGC — Under 17 regionale', 'Calcio a 5 maschile — FIGC — Under 17 regionale'),
  ('category', 'Calcio a 5 maschile::FIGC — Under 17 provinciale / interprovinciale', 'Calcio a 5 maschile — FIGC — Under 17 provinciale / interprovinciale'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Under 19 nazionale', 'Calcio a 5 maschile — FIGC-LND — Under 19 nazionale'),
  ('category', 'FIGC-LND — Under 19 regionale', 'Calcio a 5 maschile — FIGC-LND — Under 19 regionale'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Under 19 regionale', 'Calcio a 5 maschile — FIGC-LND — Under 19 regionale'),
  ('category', 'FIGC-LND — Under 21 regionale', 'Calcio a 5 maschile — FIGC-LND — Under 21 regionale'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Under 21 regionale', 'Calcio a 5 maschile — FIGC-LND — Under 21 regionale'),
  ('category', 'Calcio a 5 maschile::AiCS — Pro League Youth Under 15', 'Calcio a 5 maschile — AiCS — Pro League Youth Under 15'),
  ('category', 'AiCS — Pro League Youth Under 16', 'Calcio a 5 maschile — AiCS — Pro League Youth Under 16'),
  ('category', 'Calcio a 5 maschile::AiCS — Pro League Youth Under 16', 'Calcio a 5 maschile — AiCS — Pro League Youth Under 16'),
  ('category', 'Calcio a 5 maschile::AiCS — Pro League Youth Under 17', 'Calcio a 5 maschile — AiCS — Pro League Youth Under 17'),
  ('category', 'FIGC-LND — Serie A — Nazionale', 'FIGC-LND — Serie A'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Serie A — Nazionale', 'Calcio a 5 maschile — FIGC-LND — Serie A'),
  ('category', 'FIGC-LND — Serie A2 Élite — Nazionale', 'Calcio a 5 maschile — FIGC-LND — Serie A2 Élite'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Serie A2 Élite — Nazionale', 'Calcio a 5 maschile — FIGC-LND — Serie A2 Élite'),
  ('category', 'FIGC-LND — Serie A2 — Nazionale', 'Calcio a 5 maschile — FIGC-LND — Serie A2'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Serie A2 — Nazionale', 'Calcio a 5 maschile — FIGC-LND — Serie A2'),
  ('category', 'FIGC-LND — Serie B — Nazionale', 'FIGC-LND — Serie B'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Serie B — Nazionale', 'Calcio a 5 maschile — FIGC-LND — Serie B'),
  ('category', 'FIGC-LND — Serie C1 — Regionale', 'Calcio a 5 maschile — FIGC-LND — Serie C1'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Serie C1 — Regionale', 'Calcio a 5 maschile — FIGC-LND — Serie C1'),
  ('category', 'FIGC-LND — Serie C2 — Regionale', 'Calcio a 5 maschile — FIGC-LND — Serie C2'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Serie C2 — Regionale', 'Calcio a 5 maschile — FIGC-LND — Serie C2'),
  ('category', 'FIGC-LND — Serie C — Regionale', 'Calcio a 5 maschile — FIGC-LND — Serie C'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Serie C — Regionale', 'Calcio a 5 maschile — FIGC-LND — Serie C'),
  ('category', 'FIGC-LND — Serie D — Territoriale', 'FIGC-LND — Serie D'),
  ('category', 'Calcio a 5 maschile::FIGC-LND — Serie D — Territoriale', 'Calcio a 5 maschile — FIGC-LND — Serie D'),
  ('category', 'Calcio a 11 femminile::Qualsiasi', 'Calcio a 11 femminile — Qualsiasi'),
  ('category', 'FIGC — Under 15 fase regionale a 9', 'Calcio femminile — FIGC — Under 15 fase regionale a 9'),
  ('category', 'Calcio a 11 femminile::FIGC — Under 15 fase regionale a 9', 'Calcio femminile — FIGC — Under 15 fase regionale a 9'),
  ('category', 'FIGC — Under 15 Girone Unico Nazionale', 'Calcio a 11 femminile — FIGC — Under 15 Girone Unico Nazionale'),
  ('category', 'Calcio a 11 femminile::FIGC — Under 15 Girone Unico Nazionale', 'Calcio a 11 femminile — FIGC — Under 15 Girone Unico Nazionale'),
  ('category', 'FIGC — Under 15 fase interregionale / nazionale', 'Calcio a 11 femminile — FIGC — Under 15 fase interregionale / nazionale'),
  ('category', 'Calcio a 11 femminile::FIGC — Under 15 fase interregionale / nazionale', 'Calcio a 11 femminile — FIGC — Under 15 fase interregionale / nazionale'),
  ('category', 'FIGC — Under 17 fase regionale', 'Calcio a 11 femminile — FIGC — Under 17 fase regionale'),
  ('category', 'Calcio a 11 femminile::FIGC — Under 17 fase regionale', 'Calcio a 11 femminile — FIGC — Under 17 fase regionale'),
  ('category', 'FIGC — Under 17 Girone Unico Nazionale', 'Calcio a 11 femminile — FIGC — Under 17 Girone Unico Nazionale'),
  ('category', 'Calcio a 11 femminile::FIGC — Under 17 Girone Unico Nazionale', 'Calcio a 11 femminile — FIGC — Under 17 Girone Unico Nazionale'),
  ('category', 'FIGC — Under 17 fase interregionale / nazionale', 'Calcio a 11 femminile — FIGC — Under 17 fase interregionale / nazionale'),
  ('category', 'Calcio a 11 femminile::FIGC — Under 17 fase interregionale / nazionale', 'Calcio a 11 femminile — FIGC — Under 17 fase interregionale / nazionale'),
  ('category', 'Calcio a 11 femminile::FIGC-LND — Juniores Under 19 regionale', 'Calcio a 11 femminile — FIGC-LND — Juniores Under 19 regionale'),
  ('category', 'FIGC — Primavera 1 — Nazionale', 'Calcio a 11 femminile — FIGC — Primavera 1'),
  ('category', 'Calcio a 11 femminile::FIGC — Primavera 1 — Nazionale', 'Calcio a 11 femminile — FIGC — Primavera 1'),
  ('category', 'FIGC — Primavera 2 — Nazionale', 'Calcio a 11 femminile — FIGC — Primavera 2'),
  ('category', 'Calcio a 11 femminile::FIGC — Primavera 2 — Nazionale', 'Calcio a 11 femminile — FIGC — Primavera 2'),
  ('category', 'FIGC — Serie A Women — Nazionale', 'Calcio a 11 femminile — FIGC — Serie A Women'),
  ('category', 'Calcio a 11 femminile::FIGC — Serie A Women — Nazionale', 'Calcio a 11 femminile — FIGC — Serie A Women'),
  ('category', 'FIGC — Serie B — Nazionale', 'Calcio a 11 femminile — FIGC — Serie B'),
  ('category', 'Calcio a 11 femminile::FIGC — Serie B — Nazionale', 'Calcio a 11 femminile — FIGC — Serie B'),
  ('category', 'FIGC-LND — Serie C — Nazionale', 'Calcio a 11 femminile — FIGC-LND — Serie C'),
  ('category', 'Calcio a 11 femminile::FIGC-LND — Serie C — Nazionale', 'Calcio a 11 femminile — FIGC-LND — Serie C'),
  ('category', 'Calcio a 11 femminile::FIGC-LND — Eccellenza — Regionale', 'Calcio a 11 femminile — FIGC-LND — Eccellenza'),
  ('category', 'Calcio a 11 femminile::FIGC-LND — Promozione — Regionale', 'Calcio a 11 femminile — FIGC-LND — Promozione'),
  ('category', 'Calcio a 8 femminile::Qualsiasi', 'Calcio a 8 femminile — Qualsiasi'),
  ('category', 'UISP — Top League', 'Calcio a 8 femminile — UISP — Top League'),
  ('category', 'UISP — Fun League', 'Calcio a 8 femminile — UISP — Fun League'),
  ('category', 'Calcio a 7 femminile::Qualsiasi', 'Calcio a 7 femminile — Qualsiasi'),
  ('category', 'Calcio a 7 femminile::CSI — Under 15', 'Calcio a 7 femminile — CSI — Under 15'),
  ('category', 'Calcio a 7 femminile::CSI — Under 16', 'Calcio a 7 femminile — CSI — Under 16'),
  ('category', 'Calcio a 7 femminile::CSI — Under 18', 'Calcio a 7 femminile — CSI — Under 18'),
  ('category', 'CSI — Allieve', 'Calcio a 7 femminile — CSI — Allieve'),
  ('category', 'Calcio a 7 femminile::CSI — Allieve', 'Calcio a 7 femminile — CSI — Allieve'),
  ('category', 'Calcio a 7 femminile::CSI — Juniores', 'Calcio a 7 femminile — CSI — Juniores'),
  ('category', 'Calcio a 5 femminile::Qualsiasi', 'Calcio a 5 femminile — Qualsiasi'),
  ('category', 'FIGC — Under 15 territoriale', 'Calcio a 5 femminile — FIGC — Under 15 territoriale'),
  ('category', 'Calcio a 5 femminile::FIGC — Under 15 territoriale', 'Calcio a 5 femminile — FIGC — Under 15 territoriale'),
  ('category', 'Calcio a 5 femminile::AiCS — Pro League Youth Under 15', 'Calcio a 5 femminile — AiCS — Pro League Youth Under 15'),
  ('category', 'Calcio a 5 femminile::FIGC-LND — Under 19 nazionale', 'Calcio a 5 femminile — FIGC-LND — Under 19 nazionale'),
  ('category', 'Calcio a 5 femminile::FIGC-LND — Serie A — Nazionale', 'Calcio a 5 femminile — FIGC-LND — Serie A'),
  ('category', 'Calcio a 5 femminile::FIGC-LND — Serie B — Nazionale', 'Calcio a 5 femminile — FIGC-LND — Serie B'),
  ('category', 'FIGC-LND — Serie C / Campionato regionale', 'Calcio a 5 femminile — FIGC-LND — Serie C / Campionato regionale'),
  ('category', 'Calcio a 5 femminile::FIGC-LND — Serie D — Territoriale', 'Calcio a 5 femminile — FIGC-LND — Serie D');

create function private.pdir_trim_v1(s text) returns text language sql immutable strict parallel safe as $$
  select nullif(btrim(s,U&'\0009\000a\000b\000c\000d\0020\00a0\1680\2000\2001\2002\2003\2004\2005\2006\2007\2008\2009\200a\2028\2029\202f\205f\3000\feff'),'')
$$;

-- The Web passes the unsigned FNV-1a state after processing the seed's UTF-16
-- code units. The suffix contains only the ASCII UUID, colon and profile type.
create function private.pdir_hash_v1(seed bigint, id uuid, kind text) returns bigint
language plpgsql immutable strict parallel safe as $$
declare suffix bytea := convert_to(':'||id::text||':'||kind,'UTF8'); h bigint := seed;
begin
  for i in 0..length(suffix)-1 loop h := ((h # get_byte(suffix,i)) * 16777619) & 4294967295; end loop;
  return h;
end $$;

create function private.pdir_redact_v1(s text) returns text language plpgsql immutable strict as $$
declare
  identifier constant text := '\m[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}\M|\m[0-9]{4}-[0-9]{2}-[0-9]{2}(?=\M|T)';
  contact constant text := '(https?://)?(wa\.me/|(api|web|www)\.whatsapp\.com/send\M)[^\s<>]*|(whatsapp|sms|tel):[+0-9(). -]*[0-9]|whatsapp://send\?[^\s<>]+|(mailto:)?[[:alnum:]_.%+-]+@[[:alnum:]_.-]+\.[[:alpha:]]{2,}|(?<![a-z0-9_-])(\+[0-9]{1,3}[ ().-]*)?(0|3)[0-9]{1,3}([ ().-]*[0-9]){5,16}(?![a-z0-9_-])|(?<![a-z0-9_-])[0-9]{8,20}(?![a-z0-9_-])|(?<![a-z0-9_])\(?[0-9]{3}\)?[ .-][0-9]{3}[ .-][0-9]{4}(?![a-z0-9_])|\+[0-9]([ ().-]*[0-9]){5,19}(?![a-z0-9_])';
  pos integer := 1; hit integer; en integer; token text; output text := '';
begin
  if strpos(s,'@')=0 and s !~ '[0-9][0-9 ().+-]{4,}[0-9]' and s !~* '(wa\.me|whatsapp|tel:|sms:)' then return s; end if;
  loop
    hit := regexp_instr(s collate private.directory_italian_v1,identifier||'|'||contact,pos,1,0,'i');
    exit when hit=0;
    token := substring(substr(s,hit) collate private.directory_italian_v1 from '(?i)^('||identifier||')');
    output := output || substr(s,pos,hit-pos);
    if token is not null then
      output := output || token; pos := hit+length(token);
    else
      en := regexp_instr(s collate private.directory_italian_v1,contact,hit,1,1,'i');
      output := output || '[recapito privato]'; pos := en;
    end if;
  end loop;
  return output||substr(s,pos);
end $$;

create function private.pdir_url_v1(url text) returns text language plpgsql immutable strict as $$
declare decoded text := url; bytes bytea; i integer;
begin
  for depth in 1..3 loop
    if private.pdir_redact_v1(decoded) <> decoded then return ''; end if;
    if decoded !~* '%[0-9a-f]{2}' then return url; end if;
    bytes := ''::bytea; i := 1;
    while i <= length(decoded) loop
      if substr(decoded,i,1)='%' then
        if substr(decoded,i+1,2) !~* '^[0-9a-f]{2}$' then return ''; end if;
        bytes := bytes || decode(substr(decoded,i+1,2),'hex'); i := i+3;
      else
        bytes := bytes || convert_to(substr(decoded,i,1),'UTF8'); i := i+1;
      end if;
    end loop;
    decoded := convert_from(bytes,'UTF8');
  end loop;
  return '';
exception when character_not_in_repertoire or untranslatable_character then return '';
end $$;

create function private.pdir_public_text_v1(s text) returns text language plpgsql immutable strict as $$
declare pos integer := 1; hit integer; url text; safe text := '';
begin
  if s ~* '^(https?://|mailto:|tel:|sms:|whatsapp:|/)\S+$' then return private.pdir_url_v1(s); end if;
  if s !~* 'https?://' then return private.pdir_redact_v1(s); end if;
  loop
    hit := regexp_instr(s,'https?://[^\s<>]+',pos,1,0,'i'); exit when hit=0;
    url := regexp_substr(s,'https?://[^\s<>]+',hit,1,'i');
    safe := safe||substr(s,pos,hit-pos)||coalesce(nullif(private.pdir_url_v1(url),''),'[recapito privato]');
    pos := hit+length(url);
  end loop;
  return private.pdir_redact_v1(safe||substr(s,pos));
end $$;

create function private.pdir_public_json_v1(j jsonb) returns jsonb language plpgsql immutable strict as $$
begin
  case jsonb_typeof(j)
    when 'string' then return to_jsonb(private.pdir_public_text_v1(j#>>'{}'));
    when 'object' then return coalesce((select jsonb_object_agg(k,private.pdir_public_json_v1(v)) from jsonb_each(j) x(k,v)),'{}');
    when 'array' then return coalesce((select jsonb_agg(private.pdir_public_json_v1(v) order by n) from jsonb_array_elements(j) with ordinality x(v,n)),'[]');
    else return j;
  end case;
end $$;

create function private.pdir_age_v1(d jsonb, today date) returns integer language plpgsql immutable as $$
declare y text:=private.pdir_trim_v1(d->>'anno_nascita'); day_text text:=private.pdir_trim_v1(d->>'giorno_nascita');
  m integer:=array_position(array['Gennaio','Febbraio','Marzo','Aprile','Maggio','Giugno','Luglio','Agosto','Settembre','Ottobre','Novembre','Dicembre'],private.pdir_trim_v1(d->>'mese_nascita'));
  birthday date; years integer;
begin
  if y is null or y !~ '^[0-9]{4}$' or day_text is null or day_text !~ '^[0-9]{1,2}$' or m is null then return null; end if;
  if y::int < 1900 then return null; end if;
  birthday := make_date(y::int,m,day_text::int);
  years := extract(year from age(today,birthday));
  return case when years>=14 then years end;
exception when datetime_field_overflow then return null;
end $$;

create function private.pdir_history_v1(j jsonb) returns boolean language sql immutable as $$
  select case when j is null or j='[]' or jsonb_typeof(j)<>'array' then false else exists (select from jsonb_array_elements(j) e
    where jsonb_typeof(e)='object' and (e->>'stato' in ('in-corso','conseguito') or exists
      (select from unnest(array['titolo','ente','periodoDa','periodoA','descrizione']) k
       where jsonb_typeof(e->k)='string' and private.pdir_trim_v1(e->>k) is not null))) end
$$;

create function private.pdir_strings_v1(j jsonb, kind text default '') returns text[]
language sql immutable as $$
  with entries as (
    select private.pdir_trim_v1(v#>>'{}') val,n from jsonb_array_elements(
      case when jsonb_typeof(j)='array' then j else '[]' end) with ordinality x(v,n) where jsonb_typeof(v)='string'
  ), mapped as (
    select case kind
      when 'sports' then regexp_replace(val,'^Calcio a (5|7|8|11)$','Calcio \1')
      when 'figures' then case val when 'Commerciale/Business' then 'Commerciale / Business'
        when 'Fisioterapia/Medicina sportiva' then 'Fisioterapia / Medicina sportiva' else val end
      when 'primary' then case when val in ('Portiere','Difensore','Centrocampista','Attaccante') then val end
      when 'specific' then case val when 'Libero' then 'Difensore centrale'
        when 'Esterno sinistro a tutta fascia' then 'Esterno sinistro' when 'Centrocampista sinistro' then 'Esterno sinistro'
        when 'Centrale' then 'Centrocampista Centrale' when 'Centrocampista centrale' then 'Centrocampista Centrale'
        when 'Centrocampista destro' then 'Esterno destro' when 'Esterno destro a tutta fascia' then 'Esterno destro'
        when 'Attaccante sinistro / Seconda punta sinistra' then 'Ala sinistra'
        when 'Attaccante destro / Seconda punta destra' then 'Ala destra' when 'Centravanti' then 'Punta centrale'
        when 'Seconda punta' then 'Seconda Punta' else case when val in ('Terzino destro','Difensore centrale','Terzino sinistro',
          'Mediano','Esterno sinistro','Centrocampista Centrale','Esterno destro','Trequartista','Ala sinistra','Seconda Punta','Ala destra','Punta centrale') then val end end
      else val end value,n from entries
  )
  select coalesce(array_agg(value order by case when kind='sports' then array_position(array['Calcio 11','Calcio 8','Calcio 7','Calcio 5'],value) end nulls last,n),'{}')
  from (select value,min(n) n from mapped where value is not null group by value) unique_values
$$;


-- Plain HTTP(S) hosts have the same validity in PostgreSQL and WHATWG.
-- NULL delegates unusual hosts (IDNA, IP literals, escapes) to the Web reader.
-- The RPC returns only the compatibility signal, never the source URL.
create function private.pdir_highlight_v1(link text) returns boolean language plpgsql immutable as $$
declare
  s text := private.pdir_trim_v1(link);
  authority text;
  parts text[];
begin
  if s is null or length(s)+length(regexp_replace(s,U&'[^\+010000-\+10FFFF]','','g'))>2048 then
    return false;
  end if;
  s := translate(regexp_replace(s collate "C",'^[\x01-\x20]+|[\x01-\x20]+$','','g'),E'\t\r\n','');
  if s !~* '^https?:' then return false; end if;
  authority := split_part(regexp_replace(replace(s,chr(92),'/'),'^https?:/*','','i'), '/',1);
  authority := regexp_replace(split_part(split_part(authority,'?',1),'#',1),'^.*@','');
  if authority collate "C" ~ '[^a-zA-Z0-9._:-]' then return null; end if;
  parts := regexp_match(authority collate "C",'^([a-zA-Z0-9._-]+)(?::([0-9]*))?$');
  if parts is null or coalesce(nullif(parts[2],''),'0')::numeric>65535 then return false; end if;
  if parts[1] collate "C" ~* '(^|\.)(xn--|([0-9]+|0x[0-9a-f]*)\.?$)' then return null; end if;
  return true;
end $$;

create function private.pdir_items_v1(j jsonb) returns boolean language sql immutable as $$
  select case when jsonb_typeof(j)='array' then case jsonb_array_length(j)
    when 0 then false when 1 then jsonb_typeof(j->0)='string' and private.pdir_trim_v1(j->>0) is not null
    else exists(select from jsonb_array_elements(j) v where jsonb_typeof(v)='string' and private.pdir_trim_v1(v#>>'{}') is not null)
    end else false end
$$;

create function private.pdir_score_v1(kind text,d jsonb,located boolean,video text,today date,catalog_value boolean) returns integer
language sql stable as $$
  select round(100.0*(located::int+case kind
    when 'giocatore' then num_nonnulls(private.pdir_trim_v1(d->>'nome'),private.pdir_trim_v1(d->>'cognome'),
      private.pdir_trim_v1(d->>'anno_nascita'),private.pdir_trim_v1(d->>'genere'),private.pdir_trim_v1(d->>'altezza'),
      private.pdir_trim_v1(d->>'peso'),private.pdir_trim_v1(d->>'piede_principale'),private.pdir_trim_v1(d->>'presentazione'),
      nullif(private.pdir_trim_v1(d->>'disponibilita') is not null and d->>'disponibilita'<>'non-specificare',false),
      case when coalesce(d->>'disponibilita','') not in ('svincolato','disponibile-subito') then private.pdir_trim_v1(d->>'categoria_attuale') end)
      +private.pdir_items_v1(d->'tipologie_sport')::int+private.pdir_items_v1(d#>'{ruoli_sport,principali}')::int
      +private.pdir_items_v1(d#>'{ruoli_sport,specifici}')::int+private.pdir_history_v1(d->'storico_carriera')::int
      +catalog_value::int
      +private.pdir_highlight_v1(video)::int
    when 'squadra' then num_nonnulls(private.pdir_trim_v1(d->>'nome_societa'),private.pdir_trim_v1(d->>'presentazione'),
      nullif(jsonb_array_length(nullif(d->'tipologie_sport','null'))=1,false))
      +catalog_value::int
    when 'torneo-evento' then num_nonnulls(private.pdir_trim_v1(d->>'nome_organizzazione'),private.pdir_trim_v1(d->>'presentazione'))
      +private.pdir_items_v1(d->'tipologie_sport')::int
    else num_nonnulls(private.pdir_trim_v1(d->>'nome'),private.pdir_trim_v1(d->>'cognome'),private.pdir_trim_v1(d->>'presentazione'),
      nullif(private.pdir_trim_v1(d->>'disponibilita') is not null and d->>'disponibilita'<>'non-specificare',false),private.pdir_age_v1(d,today))
      +private.pdir_history_v1(d->'lista_esperienze')::int+private.pdir_history_v1(d->'qualifiche_licenze')::int
      +case when kind='staff-sportivo' then private.pdir_items_v1(d->'figure_professionali')::int else 0 end end)
    /case kind when 'giocatore' then 17 when 'squadra' then 5 when 'torneo-evento' then 4 when 'arbitro' then 8 else 9 end)::int
$$;

-- Inputs mirror the Web select list. Names for anonymous accounts and other
-- private score inputs are consumed inside SQL, before constructing the card.
create function private.pdir_title_v1(kind text,d jsonb,label text) returns text language sql immutable as $$
  select coalesce(case when (d->>'nominativo_anonimo')::boolean then label when kind='squadra' then private.pdir_trim_v1(d->>'nome_societa')
    when kind='torneo-evento' then private.pdir_trim_v1(d->>'nome_organizzazione')
    else nullif(concat_ws(' ',private.pdir_trim_v1(d->>'nome'),private.pdir_trim_v1(d->>'cognome')),'') end,'Profilo '||lower(label))
$$;

create function private.pdir_content_v1(kind text,d jsonb,places jsonb,today date,search_only boolean default false) returns jsonb
language plpgsql stable as $$
declare
  label text; title text; presentation text:=private.pdir_trim_v1(d->>'presentazione');
  sports text[]:='{}'; roles text[]:='{}'; figures text[]:='{}'; extras text[]:='{}';
  locations text[]; region_list text[]; first_place text; location text; place_count int:=jsonb_array_length(places);
  availability text:=private.pdir_trim_v1(d->>'disponibilita'); availability_label text;
  sport text; highlight text; category text; category_name text; country text; age_years integer;
  anonymous boolean:=coalesce((d->>'nominativo_anonimo')::boolean,false);
  search_text text; search_values text[]; old_category text[]; old_name text;
begin
  label:=case kind when 'giocatore' then 'Giocatore' when 'squadra' then 'Squadra'
    when 'arbitro' then 'Arbitro' when 'staff-sportivo' then 'Staff sportivo' else 'Torneo / Evento' end;
  title:=private.pdir_title_v1(kind,d,label);
  if kind in ('giocatore','squadra','torneo-evento') then sports:=private.pdir_strings_v1(d->'tipologie_sport','sports'); end if;
  sport:=coalesce(private.pdir_trim_v1(d->>'sport_principale'),sports[1],'Calcio');
  availability_label:=case availability when 'svincolato' then 'Svincolato' when 'disponibile-subito' then 'Disponibile subito'
    when 'sotto-contratto' then 'Tesserato' when 'in-presenza' then 'In presenza' when 'online' then 'Online'
    when 'entrambe' then 'In presenza e online' end;
  if kind in ('giocatore','squadra') then
    category:=case when kind='giocatore' then private.pdir_trim_v1(d->>'categoria_attuale') else d->>'categoria_attuale' end;
    category_name:=case when right(category,8)='::Tornei' then private.pdir_trim_v1(coalesce(d->>'squadra_attuale_torneo',d->>'torneo_attuale_nome')) end;
    category_name:=coalesce(category_name,(select l.label from private.profile_directory_labels_v1 l where l.kind='category' and l.source=category));
    if category_name is null and category is not null then
      old_category:=regexp_match(category,'^Calcio (11|7|5) \((Maschile|Femminile)\)::(.+)$');
      if old_category is not null then
        old_name:=regexp_replace(old_category[3],' Femminile$','');
        old_name:=case old_category[1] when '11' then case
          when old_name='Serie A' and old_category[2]='Femminile' then 'FIGC — Serie A Women'
          when old_name in ('Serie A','Serie B') or (old_name='Serie C' and old_category[2]='Maschile') then 'FIGC — '||old_name
          else 'FIGC-LND — '||old_name end when '7' then 'CSI — '||old_name
          else 'FIGC-LND — '||case when old_name='Serie C' and old_category[2]='Femminile' then 'Serie C / Campionato regionale' else old_name end end;
        select l.label into category_name from private.profile_directory_labels_v1 l where l.kind='team'
          and l.source='Calcio a '||old_category[1]||' '||lower(old_category[2])||'::'||old_name;
      end if;
      category_name:=coalesce(category_name,nullif(regexp_replace(category,'\s+—\s+(Nazionale|Regionale|Territoriale)$','','i'),''));
    end if;
  end if;
  if kind='giocatore' then
    roles:=private.pdir_strings_v1(d#>'{ruoli_sport,principali}','primary');
    select l.label into country from private.profile_directory_labels_v1 l where l.kind='country' and l.source=d->>'nazionalita';
    if not search_only then age_years:=private.pdir_age_v1(d,today); end if;
    extras:=private.pdir_strings_v1(d#>'{ruoli_sport,specifici}','specific')||array[category_name,d->>'genere',country];
    highlight:=coalesce(roles[1],sports[1]);
  elsif kind='squadra' then highlight:=category_name; extras:=array[category_name]||sports;
  elsif kind='staff-sportivo' then figures:=private.pdir_strings_v1(d->'figure_professionali','figures'); highlight:=figures[1];
  elsif kind='arbitro' then highlight:=coalesce(availability_label,'Attività arbitrale');
  end if;
  select array(select value from jsonb_array_elements(places) with ordinality x(p,n)
    cross join lateral unnest(array[p->>'regione',p->>'citta']) with ordinality v(value,ord) order by n,ord),
    array(select p->>'regione' from jsonb_array_elements(places) with ordinality x(p,n) group by p->>'regione' order by min(n))
    into locations,region_list;
  first_place:=concat_ws(', ',places->0->>'citta',nullif(places->0->>'regione',''));
  location:=case when place_count=0 then 'Località non specificata' when place_count=1 then first_place else first_place||' +'||(place_count-1) end;
  highlight:=private.pdir_trim_v1(highlight);
  search_values:=array[sport,location,coalesce(highlight,label),availability_label]||locations||extras||sports||roles||figures;
  search_text:=array_to_string(array_remove(search_values,''),' ');
  if search_only then
    return jsonb_build_object('label',label,'suffix',search_text,'tipologie',sports,'ruoli',roles,'figure',figures,'disponibilita',availability);
  end if;
  search_text:=private.directory_fold_v1(concat_ws(' ',title,presentation,search_text));
  return jsonb_build_object('type',kind,'title',title,'presentation',presentation,'sport',sport,
    'anonymousName',anonymous,'location',location,'highlight',coalesce(highlight,label),'availabilityLabel',availability_label,
    'factValues',case kind when 'giocatore' then jsonb_build_object('age',coalesce(age_years||' anni','Non specificato'),
      'category',coalesce(private.pdir_trim_v1(category_name),'Non specificato'),'gender',coalesce(private.pdir_trim_v1(d->>'genere'),'Non specificato'))
      when 'squadra' then jsonb_build_object('category',coalesce(highlight,'Non specificato')) else '{}'::jsonb end
      || case when kind in ('squadra','torneo-evento') then jsonb_build_object('types',case cardinality(sports) when 0 then 'Non specificato'
        when 1 then sports[1] else cardinality(sports)||' selezionate' end) else '{}'::jsonb end
      || case when kind='staff-sportivo' then jsonb_build_object('figures',case cardinality(figures) when 0 then 'Non specificato'
        when 1 then figures[1] else cardinality(figures)||' selezionate' end) else '{}'::jsonb end
      || case when kind<>'giocatore' then jsonb_build_object('location',case when place_count>1 then place_count||' selezionate'
        else coalesce(private.pdir_trim_v1(first_place),'Non specificato') end) else '{}'::jsonb end
      || case when kind in ('giocatore','staff-sportivo','arbitro') then jsonb_build_object('availability',coalesce(availability_label,'Non specificato')) else '{}'::jsonb end,
    'searchText',search_text,'filterData',jsonb_build_object('regions',region_list,'tipologie',sports,'ruoli',roles,'figure',figures,
    'disponibilita',availability,'costo',null,'automunito',null))
    || case when kind='giocatore' then jsonb_build_object('nationalityCode',case when country is not null then d->>'nazionalita' end) else '{}'::jsonb end;
end $$;


create view private.pdir_children_v1 with (security_invoker=true) as
  select uuid_profilo profile_id,id child_id,'giocatore'::text kind,jsonb_build_object(
    'nome',nome,
    'cognome',cognome,
    'nominativo_anonimo',nominativo_anonimo,
    'presentazione',presentazione,
    'sport_principale',sport_principale,
    'tipologie_sport',tipologie_sport,
    'categoria_attuale',categoria_attuale,
    'squadra_attuale_torneo',squadra_attuale_torneo,
    'genere',genere,
    'nazionalita',nazionalita,
    'giorno_nascita',giorno_nascita,
    'mese_nascita',mese_nascita,
    'anno_nascita',anno_nascita,
    'disponibilita',disponibilita,
    'altezza',altezza,
    'peso',peso,
    'piede_principale',piede_principale,
    'storico_carriera',storico_carriera,
    'ruoli_sport',ruoli_sport) detail
  from public.profilo_giocatore where nascosto=false
  union all
  select uuid_profilo profile_id,id child_id,'squadra'::text kind,jsonb_build_object(
    'nome_societa',nome_societa,
    'nominativo_anonimo',nominativo_anonimo,
    'presentazione',presentazione,
    'sport_principale',sport_principale,
    'tipologie_sport',tipologie_sport,
    'categoria_attuale',categoria_attuale,
    'torneo_attuale_nome',torneo_attuale_nome) detail
  from public.profilo_squadra where nascosto=false
  union all
  select uuid_profilo profile_id,id child_id,'staff-sportivo'::text kind,jsonb_build_object(
    'nome',nome,
    'cognome',cognome,
    'nominativo_anonimo',nominativo_anonimo,
    'giorno_nascita',giorno_nascita,
    'mese_nascita',mese_nascita,
    'anno_nascita',anno_nascita,
    'disponibilita',disponibilita,
    'figure_professionali',figure_professionali,
    'presentazione',presentazione,
    'sport_principale',sport_principale,
    'lista_esperienze',lista_esperienze,
    'qualifiche_licenze',qualifiche_licenze) detail
  from public.profilo_staff_sportivo where nascosto=false
  union all
  select uuid_profilo profile_id,id child_id,'arbitro'::text kind,jsonb_build_object(
    'nome',nome,
    'cognome',cognome,
    'nominativo_anonimo',nominativo_anonimo,
    'giorno_nascita',giorno_nascita,
    'mese_nascita',mese_nascita,
    'anno_nascita',anno_nascita,
    'disponibilita',disponibilita,
    'presentazione',presentazione,
    'sport_principale',sport_principale,
    'lista_esperienze',lista_esperienze,
    'qualifiche_licenze',qualifiche_licenze) detail
  from public.profilo_arbitro where nascosto=false
  union all
  select uuid_profilo profile_id,id child_id,'torneo-evento'::text kind,jsonb_build_object(
    'nome_organizzazione',nome_organizzazione,
    'presentazione',presentazione,
    'sport_principale',sport_principale,
    'tipologie_sport',tipologie_sport) detail
  from public.profilo_torneo_evento where nascosto=false;
revoke all on private.pdir_children_v1 from public,anon,authenticated,service_role;
grant select on private.pdir_children_v1 to service_role;


create function public.profile_directory_v1(
  p_types text[], p_tokens text[], p_filters jsonb, p_regions text[], p_page integer, p_seed bigint, p_today date
) returns jsonb language sql stable security invoker set search_path='' as $$
with candidates as (
  select c.*,p.link_foto_profilo,p.confermato_il is not null confirmed,p.ultima_modifica_il,
    st.verified_at is not null verified,coalesce(l.places,'[]') places,coalesce(l.regions,'{}') regions
  from private.pdir_children_v1 c join public.profilo p on p.uuid=c.profile_id and not p.nascosto and p.uuid_utente is not null
  join public.profile_type_state st on st.profile_id=c.profile_id and st.profile_type=c.kind and not st.admin_hidden
  left join lateral (
    select jsonb_agg(jsonb_build_object('regione',regione,'citta',private.pdir_trim_v1(citta)) order by id) places,
      array_agg(distinct private.pdir_public_text_v1(regione)) regions
    from public.localita_profilo where uuid_profilo=c.profile_id and sottoprofilo=c.kind
      and (id_sottoprofilo is null or id_sottoprofilo=c.child_id)
  ) l on true where c.kind=any(p_types)
), keyed as materialized (
  select c.*,case when cardinality(p_tokens)>0 or p_filters<>'{}' then
    detail - array['nome','cognome','nome_societa','nome_organizzazione','nominativo_anonimo','presentazione','giorno_nascita',
      'mese_nascita','anno_nascita','altezza','peso','piede_principale','storico_carriera','lista_esperienze','qualifiche_licenze']
  end search_detail from candidates c
), distinct_details as materialized (
  select distinct kind,search_detail,places from keyed where search_detail is not null
), descriptions as materialized (
  select k.*,private.pdir_content_v1(kind,search_detail,places,p_today,true) content from distinct_details k
), matching_details as materialized (
  select * from descriptions where
    (not (p_filters ? 'disponibilita') or private.pdir_public_text_v1(content->>'disponibilita')=p_filters->>'disponibilita')
    and not exists(select from (values ('tipologia','tipologie'),('ruolo','ruoli'),('figura','figure')) f(key,property)
      where p_filters ? key and not exists(select from jsonb_array_elements_text(content->property) x
        where private.directory_fold_v1(private.pdir_public_text_v1(x))=p_filters->>key))
    and not (p_filters ?| array['automunito','costoMax'])
), matched as materialized (
  select * from keyed where search_detail is null
  union all
  select s.* from keyed s join matching_details m using(kind,search_detail,places)
  cross join lateral (select private.pdir_public_text_v1(private.directory_fold_v1(concat_ws(' ',
    private.pdir_title_v1(s.kind,s.detail,m.content->>'label'),private.pdir_trim_v1(s.detail->>'presentazione'),m.content->>'suffix'))) searchable) t
  where not exists(select from unnest(p_tokens) token where strpos(t.searchable,token)=0)
), facets as (
  select coalesce(jsonb_object_agg(region,n),'{}') counts from
    (select region,count(*) n from matched cross join lateral unnest(regions) region group by region) f
), filtered as materialized (
  select * from matched where cardinality(p_regions)=0 or exists
    (select from unnest(regions) region where private.directory_fold_v1(region)=any(p_regions))
), pagination as (
  select count(*) total,greatest(1,least(p_page,(count(*)+11)/12)) page from filtered
), scored as materialized (
  select f.profile_id,f.kind,private.pdir_score_v1(f.kind,detail,
    exists(select from jsonb_array_elements(places) p where private.pdir_trim_v1(p->>'regione') is not null),
    v.link_media,p_today,cat.source is not null) score,
    case when isfinite(coalesce(a.last_activity,ultima_modifica_il)) then date_trunc('milliseconds',coalesce(a.last_activity,ultima_modifica_il))
      else timestamptz 'epoch' end activity
  from filtered f left join private.profile_directory_labels_v1 cat on
    cat.kind=case f.kind when 'giocatore' then 'country' when 'squadra' then 'team' end
    and cat.source=case f.kind when 'giocatore' then detail->>'nazionalita' when 'squadra' then detail->>'categoria_attuale' end
  left join private.profile_activity a on a.profile_id=f.profile_id and a.profile_type=f.kind
  left join lateral (select m.link_media from public.media_profilo m where f.kind='giocatore'
    and m.uuid_profilo=f.profile_id and m.formato_media='video_highlights' order by m.id desc limit 1) v on true
), positions as (
  select *,rank() over (order by score desc,activity desc)-1 skipped,
    count(*) over (partition by score,activity) peers from scored
), page_ties as materialized (
  -- Hash only ties intersecting the requested page. The two higher-priority
  -- keys already completely determine the position of all other groups.
  select pos.*,private.pdir_hash_v1(p_seed,profile_id,kind) tie
  from positions pos cross join pagination where skipped < page*12 and skipped+peers > (page-1)*12
), page_ids as (
  select * from page_ties order by score desc, activity desc,tie,profile_id,kind collate "C"
  limit 12 offset (select (page-1)*12-coalesce((select min(skipped) from page_ties),0) from pagination)
), page_rows as (
  select f.*,i.score,i.activity,i.tie from page_ids i join filtered f using(profile_id,kind)
), cards as (
  select r.*,private.pdir_public_json_v1(private.pdir_content_v1(kind,detail,places,p_today)
    ||jsonb_build_object('id',profile_id,'emailConfirmed',confirmed,'officialVerified',verified,'updatedAt',ultima_modifica_il,
      'imageUrl',case when starts_with(img.url,'/api/profili/immagine?') or strpos(img.url,'/storage/v1/object/public/immagini_profili/')>0
        then '/api/profili/immagine?id='||profile_id||'&type='||kind||
          coalesce('&v='||nullif(revision.value,''),'') else nullif(img.url,'') end)) card
  from page_rows r left join lateral (select m.link_media from public.media_profilo m where m.uuid_profilo=r.profile_id
    and m.formato_media='foto_profilo' and m.sottoprofilo=r.kind order by m.id desc limit 1) photo on true
  cross join lateral (select case when photo.link_media is null then private.pdir_trim_v1(link_foto_profilo)
    else private.pdir_trim_v1(photo.link_media) end url) img
  left join lateral (select case when strpos(param,'=')>0 then substr(param,strpos(param,'=')+1) end value
    from unnest(string_to_array(split_part(img.url,'?',2),'&')) with ordinality x(param,ord)
    where starts_with(img.url,'/api/profili/immagine?') and split_part(param,'=',1) in ('v','%76')
    order by ord limit 1) revision on true
)
select case when exists(select from scored where score is null) then jsonb_build_object('useLegacy',true)
  else jsonb_build_object('rows',coalesce((select jsonb_agg(card order by score desc,activity desc,tie,profile_id,kind collate "C") from cards),'[]'),
  'currentPage',page,'total',total,'regionCounts',counts) end from pagination cross join facets
$$;

revoke all on function public.profile_directory_v1(text[],text[],jsonb,text[],integer,bigint,date) from public,anon,authenticated;
grant execute on function public.profile_directory_v1(text[],text[],jsonb,text[],integer,bigint,date) to service_role;
do $acl$
declare helper regprocedure;
begin
  for helper in select oid::regprocedure from pg_proc where pronamespace='private'::regnamespace
    and proname in ('pdir_trim_v1','pdir_hash_v1','pdir_redact_v1','pdir_url_v1','pdir_public_text_v1','pdir_public_json_v1',
      'pdir_age_v1','pdir_history_v1','pdir_items_v1','pdir_strings_v1','pdir_highlight_v1','pdir_title_v1','pdir_score_v1','pdir_content_v1') loop
    execute format('revoke all on function %s from public,anon,authenticated',helper);
    execute format('grant execute on function %s to service_role',helper);
  end loop;
end $acl$;
commit;
