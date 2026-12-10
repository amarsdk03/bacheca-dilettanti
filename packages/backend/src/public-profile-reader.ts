import type {PostgrestQueryBuilder} from "@supabase/supabase-js";
import type {Database} from "@bacheca/database";

type Schema = Database["public"];
type Relation = "profilo" | "profilo_squadra" | "profilo_torneo_evento" | "media_profilo";

export interface PublicProfileReader {
  from<T extends Relation>(table: T): Pick<
    PostgrestQueryBuilder<Database["__InternalSupabase"], Schema, Schema["Tables"][T], T>,
    "select"
  >;
}
