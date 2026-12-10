import type {PublishableProfileType, TeamAnnouncementSubtype} from "@bacheca/announcements/features/pubblica-annuncio/publish-model";
import type {AnnouncementTypeFieldsProps} from "./announcement-type-fields-props";
import {PlayerFields} from "./sections/PlayerFields";
import {TeamMatchFields, TeamPlayerFields, TeamSponsorFields, TeamStaffFields} from "./sections/TeamFields";
import {CreatorFields, RefereeFields, ServiceFields, StaffFields} from "./sections/ProfessionalFields";
import {TournamentFields} from "./sections/TournamentFields";
import {FacilityFields} from "./sections/FacilityFields";

const teamFields = {
	"cerca-giocatore": TeamPlayerFields,
	"cerca-staff": TeamStaffFields,
	"cerca-partite-amichevoli": TeamMatchFields,
	"cerca-sponsor": TeamSponsorFields,
};

const profileFields = {
	giocatore: PlayerFields,
	"staff-sportivo": StaffFields,
	arbitro: RefereeFields,
	"servizi-consulenze": ServiceFields,
	creators: CreatorFields,
	"torneo-evento": TournamentFields,
	"campi-impianti-sportivi": FacilityFields,
};

export function AnnouncementTypeFields({profileType, teamSubtype, ...fields}: AnnouncementTypeFieldsProps & {
	profileType: PublishableProfileType;
	teamSubtype: TeamAnnouncementSubtype | null;
}) {
	const Fields = profileType === "squadra" ? (teamSubtype && teamFields[teamSubtype]) : profileFields[profileType];
	return Fields ? <Fields {...fields} /> : null;
}
