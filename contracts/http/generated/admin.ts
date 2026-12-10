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
         * @description Sessione Admin verificata prima della ricerca pubblica. Fino a 10 risultati.
         */
        get: operations["adminSquadre"];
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
         * @description Sessione Admin verificata prima della ricerca pubblica. Fino a 10 risultati.
         */
        get: operations["adminTornei"];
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
         * Foto profilo Admin
         * @description Verifica della sessione Admin prima della lettura. Accesso negato rappresentato da 404.
         */
        get: operations["adminProfileImage"];
        put?: never;
        post?: never;
        delete?: never;
        options?: never;
        head?: never;
        patch?: never;
        trace?: never;
    };
    "/api/registro-attivita": {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        /**
         * Registro attività
         * @description Sessione Admin richiesta. Fino a 30 record. Cursore legato ai filtri.
         */
        get: operations["adminAuditList"];
        put?: never;
        post?: never;
        delete?: never;
        options?: never;
        head?: never;
        patch?: never;
        trace?: never;
    };
    "/api/registro-attivita/{id}": {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        /**
         * Dettaglio evento
         * @description Sessione Admin richiesta.
         */
        get: operations["adminAuditDetail"];
        put?: never;
        post?: never;
        delete?: never;
        options?: never;
        head?: never;
        patch?: never;
        trace?: never;
    };
    "/api/home/summary": {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        /**
         * Riepilogo dashboard
         * @description Sessione Admin richiesta. Query string vuota.
         */
        get: operations["adminHomeSummary"];
        put?: never;
        post?: never;
        delete?: never;
        options?: never;
        head?: never;
        patch?: never;
        trace?: never;
    };
    "/api/home/activity": {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        /**
         * Attività recente
         * @description Sessione Admin richiesta. Query string vuota. Fino a 5 eventi.
         */
        get: operations["adminHomeActivity"];
        put?: never;
        post?: never;
        delete?: never;
        options?: never;
        head?: never;
        patch?: never;
        trace?: never;
    };
    "/api/home/charts": {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        /**
         * Grafici dashboard
         * @description Sessione Admin richiesta.
         */
        get: operations["adminHomeCharts"];
        put?: never;
        post?: never;
        delete?: never;
        options?: never;
        head?: never;
        patch?: never;
        trace?: never;
    };
    "/api/annunci": {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        /**
         * Elenco annunci
         * @description Sessione Admin richiesta. Fino a 30 record per pagina.
         */
        get: operations["adminAnnouncementList"];
        put?: never;
        post?: never;
        delete?: never;
        options?: never;
        head?: never;
        patch?: never;
        trace?: never;
    };
    "/api/annunci/{id}": {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        /**
         * Dettaglio annuncio
         * @description Sessione Admin richiesta.
         */
        get: operations["adminAnnouncementDetail"];
        put?: never;
        post?: never;
        delete?: never;
        options?: never;
        head?: never;
        patch?: never;
        trace?: never;
    };
    "/api/annunci/export": {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        get?: never;
        put?: never;
        /**
         * Esportazione annunci
         * @description Sessione Admin e Origin pari all'origine del sito. JSON UTF-8 fino a 1 MiB, da 1 a 30 ID distinti e fingerprint coerente. Consegna un allegato CSV.
         */
        post: operations["adminExportAnnouncements"];
        delete?: never;
        options?: never;
        head?: never;
        patch?: never;
        trace?: never;
    };
    "/api/utenti": {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        /**
         * Elenco utenti
         * @description Sessione Admin richiesta. Fino a 30 record per pagina.
         */
        get: operations["adminUsers"];
        put?: never;
        post?: never;
        delete?: never;
        options?: never;
        head?: never;
        patch?: never;
        trace?: never;
    };
    "/api/utenti/{id}": {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        /**
         * Dettaglio utente
         * @description Sessione Admin richiesta.
         */
        get: operations["adminUser"];
        put?: never;
        post?: never;
        delete?: never;
        options?: never;
        head?: never;
        patch?: never;
        trace?: never;
    };
    "/api/profili": {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        /**
         * Elenco profili
         * @description Sessione Admin richiesta. Fino a 30 record per pagina.
         */
        get: operations["adminProfiles"];
        put?: never;
        post?: never;
        delete?: never;
        options?: never;
        head?: never;
        patch?: never;
        trace?: never;
    };
    "/api/profili/{id}": {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        /**
         * Dettaglio profilo
         * @description Sessione Admin richiesta.
         */
        get: operations["adminProfile"];
        put?: never;
        post?: never;
        delete?: never;
        options?: never;
        head?: never;
        patch?: never;
        trace?: never;
    };
    "/api/segnalazioni": {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        /**
         * Elenco segnalazioni
         * @description Sessione Admin richiesta.
         */
        get: operations["adminReports"];
        put?: never;
        post?: never;
        delete?: never;
        options?: never;
        head?: never;
        patch?: never;
        trace?: never;
    };
    "/api/segnalazioni/{id}": {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        /**
         * Dettaglio segnalazione
         * @description Sessione Admin richiesta.
         */
        get: operations["adminReport"];
        put?: never;
        post?: never;
        delete?: never;
        options?: never;
        head?: never;
        patch?: never;
        trace?: never;
    };
    "/api/codici-invito": {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        /**
         * Codici invito
         * @description Sessione Admin richiesta.
         */
        get: operations["adminInvitationCodes"];
        put?: never;
        post?: never;
        delete?: never;
        options?: never;
        head?: never;
        patch?: never;
        trace?: never;
    };
    "/api/codici-invito/{id}": {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        /**
         * Dettaglio codice invito
         * @description Sessione Admin richiesta.
         */
        get: operations["adminInvitationCode"];
        put?: never;
        post?: never;
        delete?: never;
        options?: never;
        head?: never;
        patch?: never;
        trace?: never;
    };
    "/api/distribuzione": {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        /**
         * Elenco distribuzione
         * @description Sessione Admin richiesta. La vista seleziona coda, pubblicazioni o canali. Fino a 30 record.
         */
        get: operations["adminDistribution"];
        put?: never;
        post?: never;
        delete?: never;
        options?: never;
        head?: never;
        patch?: never;
        trace?: never;
    };
    "/api/distribuzione/{id}": {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        /**
         * Dettaglio distribuzione
         * @description Sessione Admin richiesta.
         */
        get: operations["adminDistributionDetail"];
        put?: never;
        post?: never;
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
        AuditSummary: {
            /**
             * Format: uuid
             * @example f0000000-0000-4000-8000-000000000001
             */
            id: string;
            /** @example 2026-12-01T10:00:00Z */
            occurredAt: string;
            actor: {
                authId: string | null;
                userId: string | null;
                email: string | null;
            };
            action: string;
            /** @enum {string} */
            outcome: "success" | "failure";
        };
        AuditPage: {
            items: components["schemas"]["AuditSummary"][];
            hasMore: boolean;
            nextCursor: string | null;
        };
        AnnouncementRow: {
            /**
             * Format: uuid
             * @example f0000000-0000-4000-8000-000000000001
             */
            id: string;
            title: string | null;
            type: string;
            status: string | null;
            hidden: boolean | null;
            private: boolean | null;
            creatorId: string | null;
            createdAt: string | null;
            updatedAt: string | null;
            /** @example aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa */
            rowFingerprint: string;
            author: {
                profileId: string | null;
                userId: string | null;
                displayName: string;
                anonymous: boolean | null;
                available: boolean;
            };
            displayTitle?: string;
            fromWhatsApp?: boolean | null;
            /** @enum {string} */
            whatsappStatus?: "website" | "imported" | "exported" | "unknown";
            whatsappAvailable?: boolean;
            trashed?: boolean;
        };
        AnnouncementDetail: {
            summary: components["schemas"]["AnnouncementRow"];
            metadata: {
                moderationInfo: string | null;
                level: string | null;
                priorityActive: boolean;
                priorityStartsAt: string | null;
                priorityEndsAt: string | null;
                updatedById: string | null;
            };
            content: {
                type: string;
                fields: {
                    [key: string]: unknown;
                };
            };
            locations: {
                id: string;
                region: string;
                city: string | null;
            }[];
            contacts: {
                id: string;
                /** @enum {string} */
                kind: "email" | "phone" | "unknown";
                value: string;
                referent: string | null;
                valid: boolean;
            }[];
            links: {
                id: string;
                platform: string | null;
                value: string;
                url: string | null;
            }[];
            media: {
                id: string;
                mimeType: string | null;
                value: string;
                url: string | null;
                /** @enum {string} */
                destination: "url" | "storage" | "invalid";
            }[];
            contentFingerprint: string;
            complete: boolean;
            issues: string[];
            moderation?: {
                adminHidden: boolean;
                capabilities: {
                    [key: string]: unknown;
                };
                profileHidden?: boolean;
            };
            trash?: {
                deletedAt: string | null;
                deletedBy: string | null;
            };
            origin?: null | {
                /** @enum {string} */
                kind: "manual" | "whatsapp";
                messageUrl: string | null;
                rawText: string | null;
            };
        };
        ProfileRow: {
            id: string;
            /**
             * Format: uuid
             * @example f0000000-0000-4000-8000-000000000001
             */
            profileId: string;
            /** @enum {string} */
            type: "giocatore" | "squadra" | "staff-sportivo" | "arbitro" | "torneo-evento" | "campi-impianti-sportivi" | "servizi-consulenze" | "creators";
            name: string;
            userId: string | null;
            email: string | null;
            verifiedAt: string | null;
            adminHidden: boolean;
            version: number;
            /** @enum {string} */
            visibility: "public" | "private" | "obscured";
            locations: {
                region: string;
                city: string | null;
            }[];
        };
        Report: {
            /**
             * Format: uuid
             * @example f0000000-0000-4000-8000-000000000001
             */
            id: string;
            /** @example 1 */
            number: string;
            /** @example 2026-12-01T10:00:00Z */
            createdAt: string;
            /** @enum {string} */
            targetKind: "annuncio" | "profilo";
            /**
             * Format: uuid
             * @example f0000000-0000-4000-8000-000000000001
             */
            targetId: string;
            title: string;
            reporterEmail: string | null;
            reason: string | null;
            /** @enum {string} */
            status: "open" | "working" | "resolved" | "archived";
            version: number;
            note: string;
            updatedAt: string | null;
            updatedBy: string | null;
            profileTypes: string[];
        };
        InvitationCode: {
            /**
             * Format: uuid
             * @example f0000000-0000-4000-8000-000000000001
             */
            id: string;
            email: string | null;
            code: string;
            total: number;
            pending: number;
        };
        DistributionPublication: {
            /**
             * Format: uuid
             * @example f0000000-0000-4000-8000-000000000001
             */
            id: string;
            announcementId: string | null;
            publicationKey: string;
            channelId: string | null;
            channelName: string | null;
            channelActive: boolean;
            title: string;
            text: string;
            url: string;
            templateVersion: string;
            sourceHash: string | null;
            confirmed: boolean;
            manual: boolean;
            superseded: boolean;
            version: number;
            postedAt: string | null;
            /** @example 2026-12-01T10:00:00Z */
            updatedAt: string;
            updatedBy: string | null;
            /** @enum {string} */
            state: "unprepared" | "draft" | "published" | "stale" | "source" | "unassigned" | "unavailable";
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
    adminSquadre: {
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
                    "Cache-Control": "private, no-store";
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
            /** @description Accesso negato */
            403: {
                headers: {
                    "Cache-Control": "private, no-store";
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
                    "Cache-Control": "private, no-store";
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
    adminTornei: {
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
                    "Cache-Control": "private, no-store";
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
            /** @description Accesso negato */
            403: {
                headers: {
                    "Cache-Control": "private, no-store";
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
                    "Cache-Control": "private, no-store";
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
    adminProfileImage: {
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
    adminAuditList: {
        parameters: {
            query?: {
                from?: string;
                to?: string;
                operator?: string;
                action?: string;
                outcome?: "" | "success" | "failure";
                cursor?: string;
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
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "ok",
                     *       "page": {
                     *         "items": [],
                     *         "hasMore": false,
                     *         "nextCursor": null
                     *       }
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "ok";
                        page: components["schemas"]["AuditPage"];
                    };
                };
            };
            /** @description Risposta JSON */
            400: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "invalid",
                     *       "code": "INVALID_QUERY"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "invalid";
                        /** @enum {string} */
                        code: "INVALID_QUERY";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            403: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "denied",
                     *       "code": "ACCESS_DENIED"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "denied";
                        /** @enum {string} */
                        code: "ACCESS_DENIED";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            503: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "unavailable",
                     *       "code": "AUDIT_UNAVAILABLE",
                     *       "correlationId": "f0000000-0000-4000-8000-000000000001"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "unavailable";
                        /** @enum {string} */
                        code: "AUDIT_UNAVAILABLE";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId: string;
                    };
                };
            };
        };
    };
    adminAuditDetail: {
        parameters: {
            query?: never;
            header?: never;
            path: {
                id: string;
            };
            cookie?: never;
        };
        requestBody?: never;
        responses: {
            /** @description Risposta JSON */
            200: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "ok",
                     *       "detail": {
                     *         "id": "f0000000-0000-4000-8000-000000000001",
                     *         "occurredAt": "2026-12-01T10:00:00Z",
                     *         "actor": {
                     *           "authId": "f0000000-0000-4000-8000-000000000001",
                     *           "userId": "f0000000-0000-4000-8000-000000000001",
                     *           "email": null
                     *         },
                     *         "action": "auth.login",
                     *         "outcome": "success",
                     *         "resourceType": "session",
                     *         "resourceId": null,
                     *         "correlationId": "f0000000-0000-4000-8000-000000000001",
                     *         "reason": null,
                     *         "failureCode": null,
                     *         "changes": {},
                     *         "export": null
                     *       }
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "ok";
                        detail: {
                            /**
                             * Format: uuid
                             * @example f0000000-0000-4000-8000-000000000001
                             */
                            id: string;
                            /** @example 2026-12-01T10:00:00Z */
                            occurredAt: string;
                            actor: {
                                authId: string | null;
                                userId: string | null;
                                email: string | null;
                            };
                            action: string;
                            /** @enum {string} */
                            outcome: "success" | "failure";
                            /** @enum {string} */
                            resourceType: "session" | "announcement" | "announcement_export" | "report" | "invitation" | "profile" | "distribution" | "distribution_channel";
                            resourceId: string | null;
                            /**
                             * Format: uuid
                             * @example f0000000-0000-4000-8000-000000000001
                             */
                            correlationId: string;
                            reason: string | null;
                            failureCode: string | null;
                            changes: {
                                [key: string]: {
                                    before: string | boolean | null;
                                    after: string | boolean;
                                };
                            };
                            export: null | {
                                rowCount: number;
                                columns: null | string[];
                                announcementIds: null | string[];
                            };
                            profileType?: string | null;
                            noteChanged?: boolean | null;
                        };
                    };
                };
            };
            /** @description Risposta JSON */
            400: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "invalid",
                     *       "code": "INVALID_EVENT_ID"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "invalid";
                        /** @enum {string} */
                        code: "INVALID_EVENT_ID";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            403: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "denied",
                     *       "code": "ACCESS_DENIED"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "denied";
                        /** @enum {string} */
                        code: "ACCESS_DENIED";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            404: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "not_found",
                     *       "code": "EVENT_NOT_FOUND"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "not_found";
                        /** @enum {string} */
                        code: "EVENT_NOT_FOUND";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            503: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "unavailable",
                     *       "code": "AUDIT_UNAVAILABLE",
                     *       "correlationId": "f0000000-0000-4000-8000-000000000001"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "unavailable";
                        /** @enum {string} */
                        code: "AUDIT_UNAVAILABLE";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId: string;
                    };
                };
            };
        };
    };
    adminHomeSummary: {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        requestBody?: never;
        responses: {
            /** @description Risposta JSON */
            200: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "ok",
                     *       "summary": {
                     *         "asOf": "2026-12-01T10:00:00Z",
                     *         "users": 0,
                     *         "announcements": 0,
                     *         "pending": 0,
                     *         "profits": {
                     *           "available": false
                     *         }
                     *       }
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "ok";
                        summary: {
                            /** @example 2026-12-01T10:00:00Z */
                            asOf: string;
                            users: number;
                            announcements: number;
                            pending: number;
                            profits: {
                                /** @constant */
                                available: false;
                            };
                        };
                    };
                };
            };
            /** @description Risposta JSON */
            400: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "invalid",
                     *       "code": "INVALID_QUERY"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "invalid";
                        /** @enum {string} */
                        code: "INVALID_QUERY";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            403: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "denied",
                     *       "code": "ACCESS_DENIED"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "denied";
                        /** @enum {string} */
                        code: "ACCESS_DENIED";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            503: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "unavailable",
                     *       "code": "HOME_UNAVAILABLE",
                     *       "correlationId": "f0000000-0000-4000-8000-000000000001"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "unavailable";
                        /** @enum {string} */
                        code: "HOME_UNAVAILABLE";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId: string;
                    };
                };
            };
        };
    };
    adminHomeActivity: {
        parameters: {
            query?: never;
            header?: never;
            path?: never;
            cookie?: never;
        };
        requestBody?: never;
        responses: {
            /** @description Risposta JSON */
            200: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "ok",
                     *       "page": {
                     *         "items": [],
                     *         "hasMore": false,
                     *         "nextCursor": null
                     *       }
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "ok";
                        page: components["schemas"]["AuditPage"] & {
                            items?: unknown;
                        };
                    };
                };
            };
            /** @description Risposta JSON */
            400: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "invalid",
                     *       "code": "INVALID_QUERY"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "invalid";
                        /** @enum {string} */
                        code: "INVALID_QUERY";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            403: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "denied",
                     *       "code": "ACCESS_DENIED"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "denied";
                        /** @enum {string} */
                        code: "ACCESS_DENIED";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            503: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "unavailable",
                     *       "code": "AUDIT_UNAVAILABLE",
                     *       "correlationId": "f0000000-0000-4000-8000-000000000001"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "unavailable";
                        /** @enum {string} */
                        code: "AUDIT_UNAVAILABLE";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId: string;
                    };
                };
            };
        };
    };
    adminHomeCharts: {
        parameters: {
            query: {
                metric: "users" | "announcements" | "pending" | "profits";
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
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "ok",
                     *       "chart": {
                     *         "asOf": "2026-12-01T10:00:00Z",
                     *         "timezone": "Europe/Rome",
                     *         "limitations": [],
                     *         "available": true,
                     *         "population": 0,
                     *         "excludedDates": {
                     *           "missingOrNonFinite": 0,
                     *           "future": 0
                     *         },
                     *         "distributionTotal": 0,
                     *         "distribution": [],
                     *         "series": [],
                     *         "period": {
                     *           "from": "Fixture",
                     *           "to": "Fixture"
                     *         },
                     *         "metric": "users",
                     *         "definition": "REGISTERED_USERS"
                     *       }
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "ok";
                        chart: {
                            /** @example 2026-12-01T10:00:00Z */
                            asOf: string;
                            /** @constant */
                            timezone: "Europe/Rome";
                            limitations: ("CURRENT_RECORDS_ONLY" | "LEGACY_REGISTRATION_DATES" | "PROFILES_NOT_USERS" | "CREATION_NOT_REVIEW_ENTRY")[];
                            /** @constant */
                            available: true;
                            population: number;
                            excludedDates: {
                                missingOrNonFinite: number;
                                future: number;
                            };
                            distributionTotal: number;
                            distribution: {
                                key: string;
                                count: number;
                            }[];
                            series: {
                                month: string;
                                count: number;
                            }[];
                            period: {
                                from: string;
                                to: string;
                            };
                            /** @constant */
                            metric: "users";
                            /** @constant */
                            definition: "REGISTERED_USERS";
                            breakdown?: {
                                key: string;
                                counts: {
                                    key: string;
                                    count: number;
                                }[];
                            }[];
                        } | {
                            /** @example 2026-12-01T10:00:00Z */
                            asOf: string;
                            /** @constant */
                            timezone: "Europe/Rome";
                            limitations: ("CURRENT_RECORDS_ONLY" | "LEGACY_REGISTRATION_DATES" | "PROFILES_NOT_USERS" | "CREATION_NOT_REVIEW_ENTRY")[];
                            /** @constant */
                            available: true;
                            population: number;
                            excludedDates: {
                                missingOrNonFinite: number;
                                future: number;
                            };
                            distributionTotal: number;
                            distribution: {
                                key: string;
                                count: number;
                            }[];
                            series: {
                                month: string;
                                count: number;
                            }[];
                            period: {
                                from: string;
                                to: string;
                            };
                            /** @constant */
                            metric: "announcements";
                            /** @constant */
                            definition: "NON_TRASHED_ANNOUNCEMENTS";
                            breakdown?: {
                                key: string;
                                counts: {
                                    key: string;
                                    count: number;
                                }[];
                            }[];
                        } | {
                            /** @example 2026-12-01T10:00:00Z */
                            asOf: string;
                            /** @constant */
                            timezone: "Europe/Rome";
                            limitations: ("CURRENT_RECORDS_ONLY" | "LEGACY_REGISTRATION_DATES" | "PROFILES_NOT_USERS" | "CREATION_NOT_REVIEW_ENTRY")[];
                            /** @constant */
                            available: true;
                            population: number;
                            excludedDates: {
                                missingOrNonFinite: number;
                                future: number;
                            };
                            distributionTotal: number;
                            distribution: {
                                key: string;
                                count: number;
                            }[];
                            /** @constant */
                            metric: "pending";
                            /** @constant */
                            definition: "PENDING_BY_CREATION_DATE";
                            age: {
                                key: string;
                                count: number;
                            }[];
                            breakdown?: {
                                key: string;
                                counts: {
                                    key: string;
                                    count: number;
                                }[];
                            }[];
                        } | {
                            /** @example 2026-12-01T10:00:00Z */
                            asOf: string;
                            /** @constant */
                            timezone: "Europe/Rome";
                            limitations: ("CURRENT_RECORDS_ONLY" | "LEGACY_REGISTRATION_DATES" | "PROFILES_NOT_USERS" | "CREATION_NOT_REVIEW_ENTRY")[];
                            /** @constant */
                            metric: "profits";
                            /** @constant */
                            available: false;
                            /** @constant */
                            reason: "FINANCIAL_SOURCE_NOT_CONFIGURED";
                        };
                    };
                };
            };
            /** @description Risposta JSON */
            400: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "invalid",
                     *       "code": "INVALID_QUERY"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "invalid";
                        /** @enum {string} */
                        code: "INVALID_QUERY" | "INVALID_METRIC";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            403: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "denied",
                     *       "code": "ACCESS_DENIED"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "denied";
                        /** @enum {string} */
                        code: "ACCESS_DENIED";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            503: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "unavailable",
                     *       "code": "HOME_UNAVAILABLE",
                     *       "correlationId": "f0000000-0000-4000-8000-000000000001"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "unavailable";
                        /** @enum {string} */
                        code: "HOME_UNAVAILABLE";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId: string;
                    };
                };
            };
        };
    };
    adminAnnouncementList: {
        parameters: {
            query?: {
                /** @description Fino a 200 caratteri dopo il trim. */
                search?: string;
                status?: "pubblicato" | "in_revisione" | "rifiutato" | "in_attesa_pagamento";
                type?: string;
                visibility?: "all" | "shown" | "hidden" | "unknown";
                trash?: "exclude" | "only" | "all";
                cursor?: string;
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
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "ok",
                     *       "page": {
                     *         "items": [],
                     *         "hasMore": false,
                     *         "nextCursor": null
                     *       }
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "ok";
                        page: {
                            items: components["schemas"]["AnnouncementRow"][];
                            hasMore: boolean;
                            nextCursor: string | null;
                        };
                    };
                };
            };
            /** @description Risposta JSON */
            400: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "invalid",
                     *       "code": "INVALID_QUERY"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "invalid";
                        /** @enum {string} */
                        code: "INVALID_QUERY";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            403: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "denied",
                     *       "code": "ACCESS_DENIED"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "denied";
                        /** @enum {string} */
                        code: "ACCESS_DENIED";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            503: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "unavailable",
                     *       "code": "ANNOUNCEMENTS_UNAVAILABLE",
                     *       "correlationId": "f0000000-0000-4000-8000-000000000001"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "unavailable";
                        /** @enum {string} */
                        code: "ANNOUNCEMENTS_UNAVAILABLE";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId: string;
                    };
                };
            };
        };
    };
    adminAnnouncementDetail: {
        parameters: {
            query?: never;
            header?: never;
            path: {
                id: string;
            };
            cookie?: never;
        };
        requestBody?: never;
        responses: {
            /** @description Risposta JSON */
            200: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "ok",
                     *       "detail": {
                     *         "summary": {
                     *           "id": "f0000000-0000-4000-8000-000000000001",
                     *           "title": null,
                     *           "type": "Fixture",
                     *           "status": null,
                     *           "hidden": null,
                     *           "private": null,
                     *           "creatorId": null,
                     *           "createdAt": null,
                     *           "updatedAt": null,
                     *           "rowFingerprint": "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
                     *           "author": {
                     *             "profileId": null,
                     *             "userId": null,
                     *             "displayName": "Fixture",
                     *             "anonymous": null,
                     *             "available": false
                     *           }
                     *         },
                     *         "metadata": {
                     *           "moderationInfo": null,
                     *           "level": null,
                     *           "priorityActive": false,
                     *           "priorityStartsAt": null,
                     *           "priorityEndsAt": null,
                     *           "updatedById": null
                     *         },
                     *         "content": {
                     *           "type": "Fixture",
                     *           "fields": {}
                     *         },
                     *         "locations": [],
                     *         "contacts": [],
                     *         "links": [],
                     *         "media": [],
                     *         "contentFingerprint": "Fixture",
                     *         "complete": false,
                     *         "issues": []
                     *       }
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "ok";
                        detail: components["schemas"]["AnnouncementDetail"];
                    };
                };
            };
            /** @description Risposta JSON */
            400: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "invalid",
                     *       "code": "INVALID_ANNOUNCEMENT_ID"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "invalid";
                        /** @enum {string} */
                        code: "INVALID_ANNOUNCEMENT_ID";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            403: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "denied",
                     *       "code": "ACCESS_DENIED"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "denied";
                        /** @enum {string} */
                        code: "ACCESS_DENIED";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            404: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "not_found",
                     *       "code": "ANNOUNCEMENT_NOT_FOUND"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "not_found";
                        /** @enum {string} */
                        code: "ANNOUNCEMENT_NOT_FOUND";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            503: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "unavailable",
                     *       "code": "ANNOUNCEMENTS_UNAVAILABLE",
                     *       "correlationId": "f0000000-0000-4000-8000-000000000001"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "unavailable";
                        /** @enum {string} */
                        code: "ANNOUNCEMENTS_UNAVAILABLE";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId: string;
                    };
                };
            };
        };
    };
    adminExportAnnouncements: {
        parameters: {
            query?: never;
            header: {
                Origin: string;
            };
            path?: never;
            cookie?: never;
        };
        requestBody: {
            content: {
                /**
                 * @example {
                 *       "query": {
                 *         "search": "",
                 *         "status": null,
                 *         "type": null,
                 *         "visibility": "all",
                 *         "trash": "exclude",
                 *         "limit": 30,
                 *         "cursor": null
                 *       },
                 *       "selection": [
                 *         {
                 *           "id": "f0000000-0000-4000-8000-000000000001",
                 *           "rowFingerprint": "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa",
                 *           "authorName": "Fixture"
                 *         }
                 *       ]
                 *     }
                 */
                "application/json": {
                    query: {
                        search?: string;
                        status?: string | null;
                        type?: string | null;
                        /** @enum {unknown} */
                        visibility?: "all" | "shown" | "hidden" | "unknown";
                        /** @enum {unknown} */
                        trash?: "exclude" | "only" | "all";
                        /** @constant */
                        limit?: 30;
                        cursor?: string | null;
                    };
                    selection: {
                        /** Format: uuid */
                        id: string;
                    }[];
                };
            };
        };
        responses: {
            /** @description CSV UTF-8 */
            200: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie, Origin";
                    "X-Content-Type-Options": "nosniff";
                    "Content-Disposition": string;
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example Titolo,Autore
                     *     Annuncio fixture,Autore fixture
                     */
                    "text/csv": string;
                };
            };
            /** @description Risposta JSON */
            400: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie, Origin";
                    "X-Content-Type-Options": "nosniff";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "invalid",
                     *       "correlationId": "f0000000-0000-4000-8000-000000000001"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "invalid";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId: string;
                    };
                };
            };
            /** @description Risposta JSON */
            403: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie, Origin";
                    "X-Content-Type-Options": "nosniff";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "denied",
                     *       "correlationId": "f0000000-0000-4000-8000-000000000001"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "denied";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId: string;
                    };
                };
            };
            /** @description Risposta JSON */
            409: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie, Origin";
                    "X-Content-Type-Options": "nosniff";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "conflict",
                     *       "correlationId": "f0000000-0000-4000-8000-000000000001"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "conflict";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId: string;
                    };
                };
            };
            /** @description Risposta JSON */
            503: {
                headers: {
                    "Cache-Control": "private, no-cache, no-store, must-revalidate, max-age=0";
                    Pragma: "no-cache";
                    Expires: "0";
                    Vary: "Cookie, Origin";
                    "X-Content-Type-Options": "nosniff";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "unavailable",
                     *       "correlationId": "f0000000-0000-4000-8000-000000000001"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "unavailable";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId: string;
                    };
                };
            };
        };
    };
    adminUsers: {
        parameters: {
            query?: {
                search?: string;
                offset?: number;
                registration?: "all" | "complete" | "incomplete";
                confirmation?: "all" | "confirmed" | "unconfirmed";
                from?: string;
                to?: string;
                excludedDomains?: string;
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
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "ok",
                     *       "data": {
                     *         "items": [],
                     *         "hasMore": false
                     *       }
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "ok";
                        data: {
                            items: {
                                /**
                                 * Format: uuid
                                 * @example f0000000-0000-4000-8000-000000000001
                                 */
                                id: string;
                                email: string | null;
                                /** @example 2026-12-01T10:00:00Z */
                                createdAt: string;
                                registeredAt: string | null;
                                confirmedAt: string | null;
                                profileCount: number;
                            }[];
                            hasMore: boolean;
                        };
                    };
                };
            };
            /** @description Risposta JSON */
            400: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "invalid"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "invalid";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            403: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "denied"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "denied";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Contesa temporanea */
            409: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "conflict",
                     *       "correlationId": "f0000000-0000-4000-8000-000000000001"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "conflict";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            503: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "unavailable"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "unavailable";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
        };
    };
    adminUser: {
        parameters: {
            query?: never;
            header?: never;
            path: {
                id: string;
            };
            cookie?: never;
        };
        requestBody?: never;
        responses: {
            /** @description Risposta JSON */
            200: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "ok",
                     *       "data": {
                     *         "id": "f0000000-0000-4000-8000-000000000001",
                     *         "email": null,
                     *         "createdAt": "2026-12-01T10:00:00Z",
                     *         "registeredAt": null,
                     *         "confirmedAt": null,
                     *         "profileCount": 0,
                     *         "authId": "f0000000-0000-4000-8000-000000000001",
                     *         "phone": null,
                     *         "newsletter": false,
                     *         "newsletterUpdatedAt": null,
                     *         "legalAcceptedAt": null,
                     *         "termsVersion": null,
                     *         "privacyVersion": null,
                     *         "cookieVersion": null,
                     *         "profiles": []
                     *       }
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "ok";
                        data: {
                            /**
                             * Format: uuid
                             * @example f0000000-0000-4000-8000-000000000001
                             */
                            id: string;
                            email: string | null;
                            /** @example 2026-12-01T10:00:00Z */
                            createdAt: string;
                            registeredAt: string | null;
                            confirmedAt: string | null;
                            profileCount: number;
                            /**
                             * Format: uuid
                             * @example f0000000-0000-4000-8000-000000000001
                             */
                            authId: string;
                            phone: string | null;
                            newsletter: boolean;
                            newsletterUpdatedAt: string | null;
                            legalAcceptedAt: string | null;
                            termsVersion: string | null;
                            privacyVersion: string | null;
                            cookieVersion: string | null;
                            profiles: components["schemas"]["ProfileRow"][];
                        };
                    };
                };
            };
            /** @description Risposta JSON */
            400: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "invalid"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "invalid";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            403: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "denied"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "denied";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            404: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "not_found"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "not_found";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Contesa temporanea */
            409: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "conflict",
                     *       "correlationId": "f0000000-0000-4000-8000-000000000001"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "conflict";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            503: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "unavailable"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "unavailable";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
        };
    };
    adminProfiles: {
        parameters: {
            query?: {
                search?: string;
                offset?: number;
                type?: "all" | "giocatore" | "squadra" | "staff-sportivo" | "arbitro" | "torneo-evento" | "campi-impianti-sportivi" | "servizi-consulenze" | "creators";
                region?: string;
                verification?: "all" | "verified" | "unverified";
                visibility?: "all" | "public" | "private" | "obscured";
                ownership?: "all" | "linked" | "unlinked";
                user?: string;
                sort?: "newest" | "oldest" | "announcements" | "followers";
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
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "ok",
                     *       "data": {
                     *         "items": [],
                     *         "hasMore": false
                     *       }
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "ok";
                        data: {
                            items: components["schemas"]["ProfileRow"][];
                            hasMore: boolean;
                        };
                    };
                };
            };
            /** @description Risposta JSON */
            400: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "invalid"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "invalid";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            403: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "denied"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "denied";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Contesa temporanea */
            409: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "conflict",
                     *       "correlationId": "f0000000-0000-4000-8000-000000000001"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "conflict";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            503: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "unavailable"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "unavailable";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
        };
    };
    adminProfile: {
        parameters: {
            query: {
                type: "giocatore" | "squadra" | "staff-sportivo" | "arbitro" | "torneo-evento" | "campi-impianti-sportivi" | "servizi-consulenze" | "creators";
            };
            header?: never;
            path: {
                id: string;
            };
            cookie?: never;
        };
        requestBody?: never;
        responses: {
            /** @description Risposta JSON */
            200: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "ok",
                     *       "data": {
                     *         "id": "Fixture",
                     *         "profileId": "f0000000-0000-4000-8000-000000000001",
                     *         "type": "giocatore",
                     *         "name": "Fixture",
                     *         "userId": null,
                     *         "email": null,
                     *         "verifiedAt": null,
                     *         "adminHidden": false,
                     *         "version": 0,
                     *         "visibility": "public",
                     *         "locations": [],
                     *         "fields": {},
                     *         "announcementCount": 0,
                     *         "publicAnnouncementCount": 0,
                     *         "followerCount": 0
                     *       }
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "ok";
                        data: {
                            id: string;
                            /**
                             * Format: uuid
                             * @example f0000000-0000-4000-8000-000000000001
                             */
                            profileId: string;
                            /** @enum {string} */
                            type: "giocatore" | "squadra" | "staff-sportivo" | "arbitro" | "torneo-evento" | "campi-impianti-sportivi" | "servizi-consulenze" | "creators";
                            name: string;
                            userId: string | null;
                            email: string | null;
                            verifiedAt: string | null;
                            adminHidden: boolean;
                            version: number;
                            /** @enum {string} */
                            visibility: "public" | "private" | "obscured";
                            locations: {
                                region: string;
                                city: string | null;
                            }[];
                            fields: {
                                [key: string]: unknown;
                            };
                            announcementCount: number;
                            publicAnnouncementCount: number;
                            followerCount: number;
                        };
                    };
                };
            };
            /** @description Risposta JSON */
            400: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "invalid"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "invalid";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            403: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "denied"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "denied";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            404: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "not_found"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "not_found";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Contesa temporanea */
            409: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "conflict",
                     *       "correlationId": "f0000000-0000-4000-8000-000000000001"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "conflict";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            503: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "unavailable"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "unavailable";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
        };
    };
    adminReports: {
        parameters: {
            query?: {
                search?: string;
                offset?: number;
                status?: "all" | "active" | "open" | "working" | "resolved" | "archived";
                target?: "all" | "annuncio" | "profilo";
                from?: string;
                to?: string;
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
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "ok",
                     *       "data": {
                     *         "items": [],
                     *         "hasMore": false
                     *       }
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "ok";
                        data: {
                            items: components["schemas"]["Report"][];
                            hasMore: boolean;
                        };
                    };
                };
            };
            /** @description Risposta JSON */
            400: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "invalid"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "invalid";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            403: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "denied"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "denied";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            503: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "unavailable"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "unavailable";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
        };
    };
    adminReport: {
        parameters: {
            query?: {
                search?: string;
                offset?: number;
                status?: "all" | "active" | "open" | "working" | "resolved" | "archived";
                target?: "all" | "annuncio" | "profilo";
                from?: string;
                to?: string;
            };
            header?: never;
            path: {
                id: string;
            };
            cookie?: never;
        };
        requestBody?: never;
        responses: {
            /** @description Risposta JSON */
            200: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "ok",
                     *       "data": {
                     *         "id": "f0000000-0000-4000-8000-000000000001",
                     *         "number": "1",
                     *         "createdAt": "2026-12-01T10:00:00Z",
                     *         "targetKind": "annuncio",
                     *         "targetId": "f0000000-0000-4000-8000-000000000001",
                     *         "title": "Fixture",
                     *         "reporterEmail": null,
                     *         "reason": null,
                     *         "status": "open",
                     *         "version": 0,
                     *         "note": "Fixture",
                     *         "updatedAt": null,
                     *         "updatedBy": null,
                     *         "profileTypes": []
                     *       }
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "ok";
                        data: components["schemas"]["Report"];
                    };
                };
            };
            /** @description Risposta JSON */
            400: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "invalid"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "invalid";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            403: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "denied"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "denied";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            404: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "not_found"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "not_found";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            503: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "unavailable"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "unavailable";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
        };
    };
    adminInvitationCodes: {
        parameters: {
            query?: {
                search?: string;
                offset?: number;
                pending?: boolean;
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
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "ok",
                     *       "data": {
                     *         "items": [],
                     *         "hasMore": false
                     *       }
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "ok";
                        data: {
                            items: components["schemas"]["InvitationCode"][];
                            hasMore: boolean;
                        };
                    };
                };
            };
            /** @description Risposta JSON */
            400: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "invalid"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "invalid";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            403: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "denied"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "denied";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            503: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "unavailable"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "unavailable";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
        };
    };
    adminInvitationCode: {
        parameters: {
            query?: {
                offset?: number;
                pending?: boolean;
                search?: string;
            };
            header?: never;
            path: {
                id: string;
            };
            cookie?: never;
        };
        requestBody?: never;
        responses: {
            /** @description Risposta JSON */
            200: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "ok",
                     *       "data": {
                     *         "items": [],
                     *         "hasMore": false,
                     *         "owner": {
                     *           "id": "f0000000-0000-4000-8000-000000000001",
                     *           "email": null,
                     *           "code": "Fixture",
                     *           "total": 0,
                     *           "pending": 0
                     *         }
                     *       }
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "ok";
                        data: {
                            items: {
                                /**
                                 * Format: uuid
                                 * @example f0000000-0000-4000-8000-000000000001
                                 */
                                id: string;
                                email: string | null;
                                /** @example 2026-12-01T10:00:00Z */
                                registeredAt: string;
                                /** @example 2026-12-01T10:00:00Z */
                                confirmedAt: string;
                                considered: boolean;
                            }[];
                            hasMore: boolean;
                            owner: components["schemas"]["InvitationCode"];
                        };
                    };
                };
            };
            /** @description Risposta JSON */
            400: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "invalid"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "invalid";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            403: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "denied"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "denied";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            404: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "not_found"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "not_found";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            503: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "unavailable"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "unavailable";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
        };
    };
    adminDistribution: {
        parameters: {
            query?: {
                view?: "queue" | "publications" | "channels";
                search?: string;
                channel?: string;
                region?: string;
                type?: string;
                state?: string;
                from?: string;
                to?: string;
                offset?: number;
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
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "ok",
                     *       "data": {
                     *         "items": [],
                     *         "hasMore": false
                     *       }
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "ok";
                        data: {
                            items: {
                                id: string;
                                /**
                                 * Format: uuid
                                 * @example f0000000-0000-4000-8000-000000000001
                                 */
                                announcementId: string;
                                title: string;
                                type: string;
                                createdAt: string | null;
                                origin: string;
                                regions: string[];
                                unassigned: boolean;
                                destinations: {
                                    /**
                                     * Format: uuid
                                     * @example f0000000-0000-4000-8000-000000000001
                                     */
                                    channelId: string;
                                    name: string;
                                    /** @enum {string} */
                                    state: "unprepared" | "draft" | "published" | "stale" | "source" | "unassigned" | "unavailable";
                                    recordId: string | null;
                                }[];
                            }[];
                            hasMore: boolean;
                        } | {
                            items: components["schemas"]["DistributionPublication"][];
                            hasMore: boolean;
                        } | {
                            items: {
                                /**
                                 * Format: uuid
                                 * @example f0000000-0000-4000-8000-000000000001
                                 */
                                id: string;
                                name: string;
                                url: string;
                                region: string | null;
                                active: boolean;
                                version: number;
                            }[];
                            hasMore: boolean;
                        };
                    };
                };
            };
            /** @description Risposta JSON */
            400: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "invalid"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "invalid";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            403: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "denied"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "denied";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            404: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "not_found"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "not_found";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            503: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "unavailable"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "unavailable";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
        };
    };
    adminDistributionDetail: {
        parameters: {
            query?: {
                channelId?: string;
                recordId?: string;
            };
            header?: never;
            path: {
                id: string;
            };
            cookie?: never;
        };
        requestBody?: never;
        responses: {
            /** @description Risposta JSON */
            200: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "ok",
                     *       "data": {
                     *         "detail": null,
                     *         "sourceHash": null,
                     *         "record": null,
                     *         "sourceHere": false,
                     *         "generated": null,
                     *         "history": []
                     *       }
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "ok";
                        data: {
                            detail: null | components["schemas"]["AnnouncementDetail"];
                            sourceHash: string | null;
                            record: null | components["schemas"]["DistributionPublication"];
                            sourceHere: boolean;
                            generated: null | {
                                text: string;
                                templateVersion: string;
                                temporary: boolean;
                            };
                            history: {
                                version: number;
                                /** @example 2026-12-01T10:00:00Z */
                                createdAt: string;
                                text: string;
                                url: string | null;
                                confirmed: boolean;
                                manual: boolean;
                            }[];
                        };
                    };
                };
            };
            /** @description Risposta JSON */
            400: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "invalid"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "invalid";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            403: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "denied"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "denied";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            404: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "not_found"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "not_found";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
            /** @description Risposta JSON */
            503: {
                headers: {
                    "Cache-Control": "private, no-store, max-age=0";
                    Vary: "Cookie";
                    [name: string]: unknown;
                };
                content: {
                    /**
                     * @example {
                     *       "status": "unavailable"
                     *     }
                     */
                    "application/json": {
                        /** @constant */
                        status: "unavailable";
                        /**
                         * Format: uuid
                         * @example f0000000-0000-4000-8000-000000000001
                         */
                        correlationId?: string;
                    };
                };
            };
        };
    };
}
