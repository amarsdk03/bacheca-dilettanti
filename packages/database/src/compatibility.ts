import type { Database as Generated, Json } from "./database.generated";

type Functions = Generated["public"]["Functions"];
type InterestContact = { p_target_profile_type: string | null; p_email: string | null; p_phone: string | null };
type NotificationCursor = { p_cursor_date?: string | null; p_cursor_id?: string | null };

// PostgREST accepts JSON null for these arguments. Decimal bigint identifiers travel
// as strings in these callers so they survive a round trip through JavaScript.
type ArgumentOverrides = {
  web_profile_image_path_v1: { p_viewer: string | null };
  admin_moderate_profile_v1: { p_reason?: string | null };
  admin_moderate_announcement_v1: { p_reason?: string | null };
  set_profile_follow_v2: { p_source_type: string | null };
  get_notifications_v1: NotificationCursor;
  get_notifications_v2: NotificationCursor & { p_type?: string | null };
  mark_notifications_read_v1: { p_ids: string[] };
  admin_record_server_audit_v1: {
    p_actor_auth_user_uuid?: string | null; p_actor_utente_uuid?: string | null;
    p_resource_uuid?: string | null; p_failure_code?: string | null;
  };
  record_priority_checkout_event_v1: { p_payment_intent_id: string | null };
  my_interest_history: { p_cursor_date: string | null; p_cursor_id: string | null };
  admin_list_interests_v1: { p_before: string | null };
  admin_decide_interest_v1: { p_id: string; p_reason: string | null };
  submit_manifestazione_interesse_v1: InterestContact;
  submit_manifestazione_interesse_v2: InterestContact & { p_message: string | null };
  submit_segnalazione_v1: { p_anonymous_key_hash: string | null; p_reason: string | null; p_reporter_user_uuid: string | null };
  get_team_sponsors_v1: { p_viewer: string | null };
  save_team_with_sponsors_v1: { p_expected_team_id: string | null; p_revision: string | null };
  cleanup_team_sponsor_images_v1: { p_removed: string[] | null };
};

type ContactsRow = Functions["my_publication_contacts"]["Returns"][number];
type ReturnOverrides = {
  web_profile_image_path_v1: string | null;
  admin_profile_image_path_v1: string | null;
  my_publication_contacts: {
    [K in keyof ContactsRow]: K extends "email" | "phone" | "contact_role" ? ContactsRow[K] | null : ContactsRow[K]
  }[];
};

// Distribute over each installed overload while retaining its argument names and optionality.
type Adapt<Name, F> = F extends { Args: infer A; Returns: unknown }
  ? Omit<F, "Args" | "Returns"> & {
      Args: Name extends keyof ArgumentOverrides
        ? { [K in keyof A]: K extends keyof ArgumentOverrides[Name] ? ArgumentOverrides[Name][K] : A[K] }
        : A;
      Returns: Name extends keyof ReturnOverrides ? ReturnOverrides[Name] : F["Returns"];
    }
  : never;

type Empty = { [_ in never]: never };
export type Database = {
  __InternalSupabase: { PostgrestVersion: "14.5" };
  graphql_public: {
    Tables: Empty; Views: Empty; Enums: Empty; CompositeTypes: Empty;
    Functions: { graphql: { Args: { extensions?: Json; operationName?: string; query?: string; variables?: Json }; Returns: Json } };
  };
  public: Omit<Generated["public"], "Functions"> & {
    Functions: { [K in keyof Functions]: Adapt<K, Functions[K]> };
  };
};
