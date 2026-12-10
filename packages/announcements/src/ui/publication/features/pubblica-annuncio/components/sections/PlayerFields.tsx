import {FieldDescription, FieldGroup} from "../../../../components/ui/field";
import CategorieCalcioMultiselectField from "../InputFields/CategorieCalcioMultiselectField";
import {CATEGORIE_CALCIO_GROUPS} from "@bacheca/announcements/features/pubblica-annuncio/types/pubblicaAnnuncio";
import {DescriptionField} from "../announcement-fields";
import type {AnnouncementTypeFieldsProps} from "../announcement-type-fields-props";

export function PlayerFields({drafts, errors, updateDraft, announcementLocations}: AnnouncementTypeFieldsProps) {
	return (
		<FieldGroup>
			<div>
				<CategorieCalcioMultiselectField
					label="Categorie ricercate"
					required error={errors.playerCategories}
					items={CATEGORIE_CALCIO_GROUPS}
					value={drafts.giocatore.categorie_ricercate}
					onValueChangeAction={(value) => updateDraft("giocatore", "categorie_ricercate", value)}
					includeAny
					groupAnyExclusive
					className={"pb-2"}
				/>
				<FieldDescription>Se non trovi la tua categoria specifica, scrivila nelle informazioni aggiuntive dell’annuncio.</FieldDescription>
			</div>
			{announcementLocations}
			<DescriptionField
				id="announcement-player-description"
				label="Informazioni aggiuntive"
				value={drafts.giocatore.descrizione_aggiuntiva}
				onChange={(value) => updateDraft("giocatore", "descrizione_aggiuntiva", value)}
				error={errors.description}
				placeholder="Descrivi disponibilità, obiettivi e tipo di opportunità che stai cercando..."
			/>
		</FieldGroup>
	);
}
