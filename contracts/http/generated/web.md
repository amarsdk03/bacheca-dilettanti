# Contratto HTTP interno web

[Specifica OpenAPI](../web.yaml)

| Metodo | URL | Consumer | Stati |
|---|---|---|---|
| GET | `/api/profili/squadre` | TeamProfileComboboxField e TeamProfileLinks | 200, 500 |
| GET | `/api/profili/tornei` | TeamProfileComboboxField | 200, 503 |
| GET | `/api/profili/immagine` | profileImageUrl e avatar Web | 200, 404 |
| GET | `/api/profili/sponsor` | teamSponsorImageUrl | 200, 404 |
| GET | `/api/metadata/annuncio-immagine` | Metadata annuncio e conferma pubblicazione | 200, 404 |
| GET | `/api/notifiche` | fetchNotifications | 200, 400, 401, 503 |
| POST | `/api/create-checkout-session` | PriorityCheckoutRedirect, form nativo | 303 |
| POST | `/api/complete-checkout-session` | PriorityCheckoutRedirect | 200, 400, 404, 409, 500, 503 |
| POST | `/api/stripe/webhook` | Stripe | 200, 400, 500, 503 |

## `GET /api/profili/squadre`

Proiezione pubblica. Fino a 10 risultati per nome.

Autenticazione **Pubblica**.

- `q` (query, facoltativo). Nome normalizzato, senza wildcard e controlli, troncato a 100 unità UTF-16. Sotto due unità restituisce una lista vuota.
- `ids` (query, facoltativo). UUID separati da virgola. Si ignorano ID non validi e duplicati. Fino a 20 UUID validi prevalgono su q e mantengono l'ordine.

- `200` Risposta JSON · application/json
- `500` Lookup indisponibile · application/json

## `GET /api/profili/tornei`

Proiezione pubblica. Fino a 10 risultati per nome.

Autenticazione **Pubblica**.

- `q` (query, facoltativo). Nome normalizzato, senza wildcard e controlli, troncato a 100 unità UTF-16. Sotto due unità restituisce una lista vuota.

- `200` Risposta JSON · application/json
- `503` Lookup indisponibile · application/json

## `GET /api/profili/immagine`

Visibilità pubblica o accesso del proprietario. WebP.

Autenticazione **SessionCookie (facoltativa)**.

- `id` (query, obbligatorio)
- `type` (query, obbligatorio)
- `v` (query, facoltativo). Revisione del link. Il gestore risolve il percorso corrente.

- `200` Contenuto immagine · image/webp
- `404` Immagine assente o non accessibile, risposta vuota

## `GET /api/profili/sponsor`

Stream di un'immagine nello snapshot autorizzato per profilo e visitatore.

Autenticazione **SessionCookie (facoltativa)**.

- `id` (query, obbligatorio)
- `image` (query, obbligatorio)

- `200` Contenuto immagine · image/png, image/jpeg, image/webp
- `404` Immagine assente o non accessibile, risposta vuota

## `GET /api/metadata/annuncio-immagine`

owner=1 usa il client di sessione con RLS. L'altro ramo filtra eliminazione, oscuramento Admin e categorie consentite.

Autenticazione **SessionCookie (facoltativa)**.

- `id` (query, obbligatorio)
- `owner` (query, facoltativo). 1 per il ramo del proprietario

- `200` Contenuto immagine · image/jpeg, image/png, image/webp
- `404` Immagine assente o non accessibile, risposta vuota

## `GET /api/notifiche`

Account registrato richiesto. Il cursore usa insieme date e id.

Autenticazione **SessionCookie**.

- `limit` (query, facoltativo)
- `date` (query, facoltativo)
- `id` (query, facoltativo)
- `type` (query, facoltativo)

- `200` Risposta JSON · application/json
- `400` Filtri o cursore invalidi · application/json
- `401` Account registrato richiesto · application/json
- `503` Lettura indisponibile · application/json

## `POST /api/create-checkout-session`

Accesso alla bozza prioritaria. Il redirect può rimandare alla pagina di pagamento, alla conferma o a Checkout Stripe.

Autenticazione **SessionCookie**.

- Corpo application/x-www-form-urlencoded, multipart/form-data

- `303` Redirect senza corpo

## `POST /api/complete-checkout-session`

Verifica proprietario, corrispondenza della sessione Stripe e disponibilità dell'annuncio. payment_failed è assente per la ricevuta già saldata.

Autenticazione **SessionCookie**.

- Corpo application/json

- `200` Risposta JSON · application/json
- `400` Corpo invalido · application/json
- `404` Bozza non accessibile · application/json
- `409` Sessione differente · application/json
- `500` Errore di verifica · application/json
- `503` Configurazione o persistenza indisponibile · application/json

## `POST /api/stripe/webhook`

Verifica Stripe-Signature sul testo originale con il segreto del webhook prima di elaborare checkout e rimborsi. L'esempio mostra la struttura del corpo firmato.

Autenticazione **StripeSignature**.

- Corpo application/json

- `200` Risposta JSON · application/json
- `400` Firma o evento non valido · application/json
- `500` Elaborazione fallita · application/json
- `503` Firma assente o configurazione indisponibile · application/json

