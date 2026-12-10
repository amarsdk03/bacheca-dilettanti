// Generato da scripts/ci/http-contracts.mjs.

export interface paths {
    "/api/profili/squadre": {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        /**
         * Squadre
         * @description Proiezione pubblica. Fino a 10 risultati per nome.
         */
        get: operations["webSquadre"];
        put?: never;
        post?: never;
        delete?: never;
        options?: never;
        head?: never;
        patch?: never;
        trace?: never;
    };
    "/api/profili/tornei": {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        /**
         * Tornei
         * @description Proiezione pubblica. Fino a 10 risultati per nome.
         */
        get: operations["webTornei"];
        put?: never;
        post?: never;
        delete?: never;
        options?: never;
        head?: never;
        patch?: never;
        trace?: never;
    };
    "/api/profili/immagine": {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        /**
         * Foto profilo
         * @description Visibilità pubblica o accesso del proprietario. WebP.
         */
        get: operations["webProfileImage"];
        put?: never;
        post?: never;
        delete?: never;
        options?: never;
        head?: never;
        patch?: never;
        trace?: never;
    };
    "/api/profili/sponsor": {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        /**
         * Sponsor squadra
         * @description Stream di un'immagine nello snapshot autorizzato per profilo e visitatore.
         */
        get: operations["webSponsorImage"];
        put?: never;
        post?: never;
        delete?: never;
        options?: never;
        head?: never;
        patch?: never;
        trace?: never;
    };
    "/api/metadata/annuncio-immagine": {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        /**
         * Immagine annuncio
         * @description owner=1 usa il client di sessione con RLS. L'altro ramo filtra eliminazione, oscuramento Admin e categorie consentite.
         */
        get: operations["webAnnouncementImage"];
        put?: never;
        post?: never;
        delete?: never;
        options?: never;
        head?: never;
        patch?: never;
        trace?: never;
    };
    "/api/notifiche": {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        /**
         * Notifiche
         * @description Account registrato richiesto. Il cursore usa insieme date e id.
         */
        get: operations["webNotifications"];
        put?: never;
        post?: never;
        delete?: never;
        options?: never;
        head?: never;
        patch?: never;
        trace?: never;
    };
    "/api/create-checkout-session": {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        get?: never;
        put?: never;
        /**
         * Avvio checkout
         * @description Accesso alla bozza prioritaria. Il redirect può rimandare alla pagina di pagamento, alla conferma o a Checkout Stripe.
         */
        post: operations["webCreateCheckout"];
        delete?: never;
        options?: never;
        head?: never;
        patch?: never;
        trace?: never;
    };
    "/api/complete-checkout-session": {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        get?: never;
        put?: never;
        /**
         * Verifica checkout
         * @description Verifica proprietario, corrispondenza della sessione Stripe e disponibilità dell'annuncio. payment_failed è assente per la ricevuta già saldata.
         */
        post: operations["webCompleteCheckout"];
        delete?: never;
        options?: never;
        head?: never;
        patch?: never;
        trace?: never;
    };
    "/api/stripe/webhook": {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        get?: never;
        put?: never;
        /**
         * Webhook Stripe
         * @description Verifica Stripe-Signature sul testo originale con il segreto del webhook prima di elaborare checkout e rimborsi. L'esempio mostra la struttura del corpo firmato.
         */
        post: operations["webStripeWebhook"];
        delete?: never;
        options?: never;
        head?: never;
        patch?: never;
        trace?: never;
    };
}
export type webhooks = Record<string, never>;
export interface components {
    schemas: {
        PublicTeam: {
            /**
             * Format: uuid
             * @example f0000000-0000-4000-8000-000000000001
             */
            profileId: string;
            name: string;
            anonymousName: boolean;
            imageUrl: string | null;
            location: string | null;
            subprofileId?: number;
            currentCategory?: string | null;
            tournamentName?: string | null;
        };
        Error: {
            error: string;
        };
    };
    responses: never;
    parameters: never;
    requestBodies: never;
    headers: never;
    pathItems: never;
}
export type $defs = Record<string, never>;
export interface operations {
    webSquadre: {
        parameters: {
            query?: {
                /** @description Nome normalizzato, senza wildcard e controlli, troncato a 100 unità UTF-16. Sotto due unità restituisce una lista vuota. */
                q?: string;
                /** @description UUID separati da virgola. Si ignorano ID non validi e duplicati. Fino a 20 UUID validi prevalgono su q e mantengono l'ordine. */
                ids?: string;
            };
            header?: never;
            path?: never;
            cookie?: never;
        };
        requestBody?: never;
        responses: {
            /** @description Risposta JSON */
            200: {
                headers: {
                    "Cache-Control": "no-store";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "items": []
                     *     }
                     */
                    "application/json": {
                        items: components["schemas"]["PublicTeam"][];
                    };
                };
            };
            /** @description Lookup indisponibile */
            500: {
                headers: {
                    "Cache-Control": "no-store";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "items": []
                     *     }
                     */
                    "application/json": {
                        items: components["schemas"]["PublicTeam"][];
                    };
                };
            };
        };
    };
    webTornei: {
        parameters: {
            query?: {
                /** @description Nome normalizzato, senza wildcard e controlli, troncato a 100 unità UTF-16. Sotto due unità restituisce una lista vuota. */
                q?: string;
            };
            header?: never;
            path?: never;
            cookie?: never;
        };
        requestBody?: never;
        responses: {
            /** @description Risposta JSON */
            200: {
                headers: {
                    "Cache-Control": "no-store";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "items": []
                     *     }
                     */
                    "application/json": {
                        items: components["schemas"]["PublicTeam"][];
                    };
                };
            };
            /** @description Lookup indisponibile */
            503: {
                headers: {
                    "Cache-Control": "no-store";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "items": []
                     *     }
                     */
                    "application/json": {
                        items: components["schemas"]["PublicTeam"][];
                    };
                };
            };
        };
    };
    webProfileImage: {
        parameters: {
            query: {
                id: string;
                type: "main" | "giocatore" | "squadra" | "staff-sportivo" | "arbitro" | "torneo-evento" | "campi-impianti-sportivi" | "servizi-consulenze" | "creators";
                /** @description Revisione del link. Il gestore risolve il percorso corrente. */
                v?: string;
            };
            header?: never;
            path?: never;
            cookie?: never;
        };
        requestBody?: never;
        responses: {
            /** @description Contenuto immagine */
            200: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    "X-Content-Type-Options": "nosniff";
                    [name: string]: unknown;
                };
                content: {
                    /** @example Byte sintetici */
                    "image/webp": string;
                };
            };
            /** @description Immagine assente o non accessibile, risposta vuota */
            404: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    "X-Content-Type-Options": "nosniff";
                    [name: string]: unknown;
                };
                content?: never;
            };
        };
    };
    webSponsorImage: {
        parameters: {
            query: {
                id: string;
                image: string;
            };
            header?: never;
            path?: never;
            cookie?: never;
        };
        requestBody?: never;
        responses: {
            /** @description Contenuto immagine */
            200: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    "X-Content-Type-Options": "nosniff";
                    [name: string]: unknown;
                };
                content: {
                    /** @example Byte sintetici */
                    "image/png": string;
                    /** @example Byte sintetici */
                    "image/jpeg": string;
                    /** @example Byte sintetici */
                    "image/webp": string;
                };
            };
            /** @description Immagine assente o non accessibile, risposta vuota */
            404: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    "X-Content-Type-Options": "nosniff";
                    [name: string]: unknown;
                };
                content?: never;
            };
        };
    };
    webAnnouncementImage: {
        parameters: {
            query: {
                id: string;
                /** @description 1 per il ramo del proprietario */
                owner?: string;
            };
            header?: never;
            path?: never;
            cookie?: never;
        };
        requestBody?: never;
        responses: {
            /** @description Contenuto immagine */
            200: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    "X-Content-Type-Options": "nosniff";
                    [name: string]: unknown;
                };
                content: {
                    /** @example Byte sintetici */
                    "image/jpeg": string;
                    /** @example Byte sintetici */
                    "image/png": string;
                    /** @example Byte sintetici */
                    "image/webp": string;
                };
            };
            /** @description Immagine assente o non accessibile, risposta vuota */
            404: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    [name: string]: unknown;
                };
                content?: never;
            };
        };
    };
    webNotifications: {
        parameters: {
            query?: {
                limit?: 0 | 3 | 20;
                date?: string;
                id?: string;
                type?: "interesse" | "follower" | "annuncio_seguito" | "stato_annuncio" | "segnalazione" | "profilo_speciale" | "novita";
            };
            header?: never;
            path?: never;
            cookie?: never;
        };
        requestBody?: never;
        responses: {
            /** @description Risposta JSON */
            200: {
                headers: {
                    "Cache-Control": "private, no-store";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "items": [],
                     *       "nextCursor": null,
                     *       "unreadCount": 0
                     *     }
                     */
                    "application/json": {
                        items: {
                            /** @example 1 */
                            id: string;
                            /** @enum {string} */
                            type: "interesse" | "follower" | "annuncio_seguito" | "stato_annuncio" | "segnalazione" | "profilo_speciale" | "novita";
                            /** @example 2026-12-01T10:00:00Z */
                            createdAt: string;
                            readAt: string | null;
                            actor: null | {
                                label: string;
                                href: string | null;
                            };
                            target: null | {
                                label: string;
                                href: string | null;
                            };
                            targetKind: null | ("annuncio" | "profilo");
                            state: string | null;
                            info: string | null;
                            email: string | null;
                            phone: string | null;
                        }[];
                        nextCursor: null | {
                            /** @example 2026-12-01T10:00:00Z */
                            date: string;
                            /** @example 1 */
                            id: string;
                        };
                        unreadCount: number;
                    };
                };
            };
            /** @description Filtri o cursore invalidi */
            400: {
                headers: {
                    "Cache-Control": "private, no-store";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "error": "Fixture"
                     *     }
                     */
                    "application/json": components["schemas"]["Error"];
                };
            };
            /** @description Account registrato richiesto */
            401: {
                headers: {
                    "Cache-Control": "private, no-store";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "error": "Fixture"
                     *     }
                     */
                    "application/json": components["schemas"]["Error"];
                };
            };
            /** @description Lettura indisponibile */
            503: {
                headers: {
                    "Cache-Control": "private, no-store";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "error": "Fixture"
                     *     }
                     */
                    "application/json": components["schemas"]["Error"];
                };
            };
        };
    };
    webCreateCheckout: {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        requestBody: {
            content: {
                /**
                 * @example {
                 *       "announcementId": "f0000000-0000-4000-8000-000000000001"
                 *     }
                 */
                "application/x-www-form-urlencoded": {
                    /**
                     * Format: uuid
                     * @example f0000000-0000-4000-8000-000000000001
                     */
                    announcementId: string;
                    /** @constant */
                    retry?: "1";
                };
                /**
                 * @example {
                 *       "announcementId": "f0000000-0000-4000-8000-000000000001"
                 *     }
                 */
                "multipart/form-data": {
                    /**
                     * Format: uuid
                     * @example f0000000-0000-4000-8000-000000000001
                     */
                    announcementId: string;
                    /** @constant */
                    retry?: "1";
                };
            };
        };
        responses: {
            /** @description Redirect senza corpo */
            303: {
                headers: {
                    "Cache-Control": "no-store";
                    Location: string;
                    [name: string]: unknown;
                };
                content?: never;
            };
        };
    };
    webCompleteCheckout: {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        requestBody: {
            content: {
                /**
                 * @example {
                 *       "announcementId": "f0000000-0000-4000-8000-000000000001",
                 *       "sessionId": "cs_test_Fixture"
                 *     }
                 */
                "application/json": {
                    /**
                     * Format: uuid
                     * @example f0000000-0000-4000-8000-000000000001
                     */
                    announcementId: string;
                    /** @example cs_test_Fixture */
                    sessionId: string;
                };
            };
        };
        responses: {
            /** @description Risposta JSON */
            200: {
                headers: {
                    "Cache-Control": "no-store";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "completed": false,
                     *       "announcement_id": "f0000000-0000-4000-8000-000000000001"
                     *     }
                     */
                    "application/json": {
                        completed: boolean;
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        announcement_id: string;
                        payment_failed?: boolean;
                    };
                };
            };
            /** @description Corpo invalido */
            400: {
                headers: {
                    "Cache-Control": "no-store";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "error": "Fixture"
                     *     }
                     */
                    "application/json": components["schemas"]["Error"];
                };
            };
            /** @description Bozza non accessibile */
            404: {
                headers: {
                    "Cache-Control": "no-store";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "error": "Fixture"
                     *     }
                     */
                    "application/json": components["schemas"]["Error"];
                };
            };
            /** @description Sessione differente */
            409: {
                headers: {
                    "Cache-Control": "no-store";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "error": "Fixture"
                     *     }
                     */
                    "application/json": components["schemas"]["Error"];
                };
            };
            /** @description Errore di verifica */
            500: {
                headers: {
                    "Cache-Control": "no-store";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "error": "Fixture"
                     *     }
                     */
                    "application/json": components["schemas"]["Error"];
                };
            };
            /** @description Configurazione o persistenza indisponibile */
            503: {
                headers: {
                    "Cache-Control": "no-store";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "error": "Fixture"
                     *     }
                     */
                    "application/json": components["schemas"]["Error"];
                };
            };
        };
    };
    webStripeWebhook: {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        requestBody: {
            content: {
                /**
                 * @example {
                 *       "id": "evt_fixture",
                 *       "type": "checkout.session.completed",
                 *       "data": {
                 *         "object": {}
                 *       }
                 *     }
                 */
                "application/json": {
                    /** @example evt_fixture */
                    id: string;
                    /** @example checkout.session.completed */
                    type: string;
                    data: {
                        object: {
                            [key: string]: unknown;
                        };
                    };
                };
            };
        };
        responses: {
            /** @description Risposta JSON */
            200: {
                headers: {
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "received": true
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        received: true;
                    };
                };
            };
            /** @description Firma o evento non valido */
            400: {
                headers: {
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "error": "Fixture"
                     *     }
                     */
                    "application/json": components["schemas"]["Error"];
                };
            };
            /** @description Elaborazione fallita */
            500: {
                headers: {
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "error": "Fixture"
                     *     }
                     */
                    "application/json": components["schemas"]["Error"];
                };
            };
            /** @description Firma assente o configurazione indisponibile */
            503: {
                headers: {
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "error": "Fixture"
                     *     }
                     */
                    "application/json": components["schemas"]["Error"];
                };
            };
        };
    };
}
