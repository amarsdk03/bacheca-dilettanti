# Contratto HTTP interno admin

[Specifica OpenAPI](../admin.yaml)

| Metodo | URL | Consumer | Stati |
|---|---|---|---|
| GET | `/api/profili/squadre` | TeamProfileComboboxField della pubblicazione condivisa | 200, 403, 503 |
| GET | `/api/profili/tornei` | TeamProfileComboboxField della pubblicazione condivisa | 200, 403, 503 |
| GET | `/api/profili/immagine` | ProfilesWorkspace e avatar Admin | 200, 404 |
| GET | `/api/registro-attivita` | read-transport del registro | 200, 400, 403, 503 |
| GET | `/api/registro-attivita/{id}` | read-transport del registro | 200, 400, 403, 404, 503 |
| GET | `/api/home/summary` | transport Home | 200, 400, 403, 503 |
| GET | `/api/home/activity` | transport Home | 200, 400, 403, 503 |
| GET | `/api/home/charts` | chart-transport Home | 200, 400, 403, 503 |
| GET | `/api/annunci` | transport Annunci | 200, 400, 403, 503 |
| GET | `/api/annunci/{id}` | transport Annunci | 200, 400, 403, 404, 503 |
| POST | `/api/annunci/export` | export-transport Annunci | 200, 400, 403, 409, 503 |
| GET | `/api/utenti` | PeopleControls | 200, 400, 403, 409, 503 |
| GET | `/api/utenti/{id}` | PeopleControls | 200, 400, 403, 404, 409, 503 |
| GET | `/api/profili` | PeopleControls | 200, 400, 403, 409, 503 |
| GET | `/api/profili/{id}` | PeopleControls | 200, 400, 403, 404, 409, 503 |
| GET | `/api/segnalazioni` | CommunityControls | 200, 400, 403, 503 |
| GET | `/api/segnalazioni/{id}` | CommunityControls | 200, 400, 403, 404, 503 |
| GET | `/api/codici-invito` | CommunityControls | 200, 400, 403, 503 |
| GET | `/api/codici-invito/{id}` | CommunityControls | 200, 400, 403, 404, 503 |
| GET | `/api/distribuzione` | DistributionWorkspace | 200, 400, 403, 404, 503 |
| GET | `/api/distribuzione/{id}` | DistributionWorkspace | 200, 400, 403, 404, 503 |

## `GET /api/profili/squadre`

Sessione Admin verificata prima della ricerca pubblica. Fino a 10 risultati.

Autenticazione **SessionCookie**.

- `q` (query, facoltativo). Nome normalizzato, senza wildcard e controlli, troncato a 100 unità UTF-16. Sotto due unità restituisce una lista vuota.

- `200` Risposta JSON · application/json
- `403` Accesso negato · application/json
- `503` Lookup indisponibile · application/json

## `GET /api/profili/tornei`

Sessione Admin verificata prima della ricerca pubblica. Fino a 10 risultati.

Autenticazione **SessionCookie**.

- `q` (query, facoltativo). Nome normalizzato, senza wildcard e controlli, troncato a 100 unità UTF-16. Sotto due unità restituisce una lista vuota.

- `200` Risposta JSON · application/json
- `403` Accesso negato · application/json
- `503` Lookup indisponibile · application/json

## `GET /api/profili/immagine`

Verifica della sessione Admin prima della lettura. Accesso negato rappresentato da 404.

Autenticazione **SessionCookie**.

- `id` (query, obbligatorio)
- `type` (query, obbligatorio)
- `v` (query, facoltativo). Revisione del link. Il gestore risolve il percorso corrente.

- `200` Contenuto immagine · image/webp
- `404` Immagine assente o non accessibile, risposta vuota

## `GET /api/registro-attivita`

Sessione Admin richiesta. Fino a 30 record. Cursore legato ai filtri.

Autenticazione **SessionCookie**.

- `from` (query, facoltativo)
- `to` (query, facoltativo)
- `operator` (query, facoltativo)
- `action` (query, facoltativo)
- `outcome` (query, facoltativo)
- `cursor` (query, facoltativo)

- `200` Risposta JSON · application/json
- `400` Risposta JSON · application/json
- `403` Risposta JSON · application/json
- `503` Risposta JSON · application/json

## `GET /api/registro-attivita/{id}`

Sessione Admin richiesta.

Autenticazione **SessionCookie**.

- `id` (path, obbligatorio)

- `200` Risposta JSON · application/json
- `400` Risposta JSON · application/json
- `403` Risposta JSON · application/json
- `404` Risposta JSON · application/json
- `503` Risposta JSON · application/json

## `GET /api/home/summary`

Sessione Admin richiesta. Query string vuota.

Autenticazione **SessionCookie**.

- `200` Risposta JSON · application/json
- `400` Risposta JSON · application/json
- `403` Risposta JSON · application/json
- `503` Risposta JSON · application/json

## `GET /api/home/activity`

Sessione Admin richiesta. Query string vuota. Fino a 5 eventi.

Autenticazione **SessionCookie**.

- `200` Risposta JSON · application/json
- `400` Risposta JSON · application/json
- `403` Risposta JSON · application/json
- `503` Risposta JSON · application/json

## `GET /api/home/charts`

Sessione Admin richiesta.

Autenticazione **SessionCookie**.

- `metric` (query, obbligatorio)

- `200` Risposta JSON · application/json
- `400` Risposta JSON · application/json
- `403` Risposta JSON · application/json
- `503` Risposta JSON · application/json

## `GET /api/annunci`

Sessione Admin richiesta. Fino a 30 record per pagina.

Autenticazione **SessionCookie**.

- `search` (query, facoltativo). Fino a 200 caratteri dopo il trim.
- `status` (query, facoltativo)
- `type` (query, facoltativo)
- `visibility` (query, facoltativo)
- `trash` (query, facoltativo)
- `cursor` (query, facoltativo)

- `200` Risposta JSON · application/json
- `400` Risposta JSON · application/json
- `403` Risposta JSON · application/json
- `503` Risposta JSON · application/json

## `GET /api/annunci/{id}`

Sessione Admin richiesta.

Autenticazione **SessionCookie**.

- `id` (path, obbligatorio)

- `200` Risposta JSON · application/json
- `400` Risposta JSON · application/json
- `403` Risposta JSON · application/json
- `404` Risposta JSON · application/json
- `503` Risposta JSON · application/json

## `POST /api/annunci/export`

Sessione Admin e Origin pari all'origine del sito. JSON UTF-8 fino a 1 MiB, da 1 a 30 ID distinti e fingerprint coerente. Consegna un allegato CSV.

Autenticazione **SessionCookie**.

- `Origin` (header, obbligatorio)
- Corpo application/json

- `200` CSV UTF-8 · text/csv
- `400` Risposta JSON · application/json
- `403` Risposta JSON · application/json
- `409` Risposta JSON · application/json
- `503` Risposta JSON · application/json

## `GET /api/utenti`

Sessione Admin richiesta. Fino a 30 record per pagina.

Autenticazione **SessionCookie**.

- `search` (query, facoltativo)
- `offset` (query, facoltativo)
- `registration` (query, facoltativo)
- `confirmation` (query, facoltativo)
- `from` (query, facoltativo)
- `to` (query, facoltativo)
- `excludedDomains` (query, facoltativo)

- `200` Risposta JSON · application/json
- `400` Risposta JSON · application/json
- `403` Risposta JSON · application/json
- `409` Contesa temporanea · application/json
- `503` Risposta JSON · application/json

## `GET /api/utenti/{id}`

Sessione Admin richiesta.

Autenticazione **SessionCookie**.

- `id` (path, obbligatorio)

- `200` Risposta JSON · application/json
- `400` Risposta JSON · application/json
- `403` Risposta JSON · application/json
- `404` Risposta JSON · application/json
- `409` Contesa temporanea · application/json
- `503` Risposta JSON · application/json

## `GET /api/profili`

Sessione Admin richiesta. Fino a 30 record per pagina.

Autenticazione **SessionCookie**.

- `search` (query, facoltativo)
- `offset` (query, facoltativo)
- `type` (query, facoltativo)
- `region` (query, facoltativo)
- `verification` (query, facoltativo)
- `visibility` (query, facoltativo)
- `ownership` (query, facoltativo)
- `user` (query, facoltativo)
- `sort` (query, facoltativo)

- `200` Risposta JSON · application/json
- `400` Risposta JSON · application/json
- `403` Risposta JSON · application/json
- `409` Contesa temporanea · application/json
- `503` Risposta JSON · application/json

## `GET /api/profili/{id}`

Sessione Admin richiesta.

Autenticazione **SessionCookie**.

- `id` (path, obbligatorio)
- `type` (query, obbligatorio)

- `200` Risposta JSON · application/json
- `400` Risposta JSON · application/json
- `403` Risposta JSON · application/json
- `404` Risposta JSON · application/json
- `409` Contesa temporanea · application/json
- `503` Risposta JSON · application/json

## `GET /api/segnalazioni`

Sessione Admin richiesta.

Autenticazione **SessionCookie**.

- `search` (query, facoltativo)
- `offset` (query, facoltativo)
- `status` (query, facoltativo)
- `target` (query, facoltativo)
- `from` (query, facoltativo)
- `to` (query, facoltativo)

- `200` Risposta JSON · application/json
- `400` Risposta JSON · application/json
- `403` Risposta JSON · application/json
- `503` Risposta JSON · application/json

## `GET /api/segnalazioni/{id}`

Sessione Admin richiesta.

Autenticazione **SessionCookie**.

- `id` (path, obbligatorio)
- `search` (query, facoltativo)
- `offset` (query, facoltativo)
- `status` (query, facoltativo)
- `target` (query, facoltativo)
- `from` (query, facoltativo)
- `to` (query, facoltativo)

- `200` Risposta JSON · application/json
- `400` Risposta JSON · application/json
- `403` Risposta JSON · application/json
- `404` Risposta JSON · application/json
- `503` Risposta JSON · application/json

## `GET /api/codici-invito`

Sessione Admin richiesta.

Autenticazione **SessionCookie**.

- `search` (query, facoltativo)
- `offset` (query, facoltativo)
- `pending` (query, facoltativo)

- `200` Risposta JSON · application/json
- `400` Risposta JSON · application/json
- `403` Risposta JSON · application/json
- `503` Risposta JSON · application/json

## `GET /api/codici-invito/{id}`

Sessione Admin richiesta.

Autenticazione **SessionCookie**.

- `id` (path, obbligatorio)
- `offset` (query, facoltativo)
- `pending` (query, facoltativo)
- `search` (query, facoltativo)

- `200` Risposta JSON · application/json
- `400` Risposta JSON · application/json
- `403` Risposta JSON · application/json
- `404` Risposta JSON · application/json
- `503` Risposta JSON · application/json

## `GET /api/distribuzione`

Sessione Admin richiesta. La vista seleziona coda, pubblicazioni o canali. Fino a 30 record.

Autenticazione **SessionCookie**.

- `view` (query, facoltativo)
- `search` (query, facoltativo)
- `channel` (query, facoltativo)
- `region` (query, facoltativo)
- `type` (query, facoltativo)
- `state` (query, facoltativo)
- `from` (query, facoltativo)
- `to` (query, facoltativo)
- `offset` (query, facoltativo)

- `200` Risposta JSON · application/json
- `400` Risposta JSON · application/json
- `403` Risposta JSON · application/json
- `404` Risposta JSON · application/json
- `503` Risposta JSON · application/json

## `GET /api/distribuzione/{id}`

Sessione Admin richiesta.

Autenticazione **SessionCookie**.

- `id` (path, obbligatorio)
- `channelId` (query, facoltativo)
- `recordId` (query, facoltativo)

- `200` Risposta JSON · application/json
- `400` Risposta JSON · application/json
- `403` Risposta JSON · application/json
- `404` Risposta JSON · application/json
- `503` Risposta JSON · application/json

