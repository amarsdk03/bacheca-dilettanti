import {isSuspendedProfile} from "@/features/category-availability";
import {Badge} from "@/components/ui/badge";
import {Checkbox} from "@/components/ui/checkbox";
import {Field, FieldContent, FieldDescription, FieldError, FieldGroup, FieldLabel, FieldLegend, FieldSet, FieldTitle} from "@/components/ui/field";
import {RadioGroup, RadioGroupItem} from "@/components/ui/radio-group";
import {isComingSoonProfileType, isRestrictedProfileType, MAX_PROFILE_COUNT, PROFILE_OPTIONS} from "@/features/profilo/profile-model";
import ComingSoonBadge from "@/features/profilo/ComingSoonBadge";
import {RequiredMark} from "@/features/pubblica-annuncio/components/InputFields/FieldRequirementIndicator";
import {isRegistrableProfileType} from "@/features/registrati/registration-payload";
import type {useRegistrationProfiles} from "./useRegistrationProfiles";

export function ProfileTypesStep({model}: {model: ReturnType<typeof useRegistrationProfiles>}) {
	const {
		selectedProfileTypes, registrableProfileTypes, primaryProfileType, toggleProfileType,
		profileSelectionError, choosePrimary, showPrimaryProfileError,
	} = model;
	return (
		<FieldGroup spacing="sections">
			<FieldSet>
				<FieldLegend variant="label">Seleziona i tuoi profili <RequiredMark /></FieldLegend>
				<FieldDescription>Scegli fino a {MAX_PROFILE_COUNT} tipologie. Completa ora il profilo principale e aggiungi gli altri dalla tua area personale.</FieldDescription>
				<Badge variant="secondary" className="w-fit">{selectedProfileTypes.length} di {MAX_PROFILE_COUNT} selezionati</Badge>
				<FieldGroup data-slot="checkbox-group" className="grid gap-3 sm:grid-cols-2">
					{PROFILE_OPTIONS.filter(option => !isSuspendedProfile(option.value)).map(({value, label, description: optionDescription, icon: Icon}) => {
						const checked = selectedProfileTypes.includes(value);
						const comingSoon = isComingSoonProfileType(value);
						const restricted = isRestrictedProfileType(value);
						const disabled = comingSoon || restricted || (!checked && selectedProfileTypes.length >= MAX_PROFILE_COUNT);

						return (
							<div key={value} className="relative">
								<FieldLabel htmlFor={`registration-type-${value}`} className={"h-full"}>
									<Field orientation="horizontal" data-disabled={disabled} aria-disabled={disabled}>
										<Icon aria-hidden="true" />
										<FieldContent>
											<FieldTitle className="flex-wrap mb-0.5">
												<span>{label}</span>
												{comingSoon && <ComingSoonBadge />}
												{restricted && (
													<Badge className={"pt-0.5"} variant="outline">
														Accesso limitato
													</Badge>
												)}
											</FieldTitle>
											<FieldDescription>{optionDescription}</FieldDescription>
										</FieldContent>
										<Checkbox
											id={`registration-type-${value}`}
											checked={checked}
											onCheckedChange={(nextChecked) => toggleProfileType(value, Boolean(nextChecked))}
											disabled={disabled}
											aria-invalid={Boolean(profileSelectionError)}
										/>
									</Field>
									</FieldLabel>
							</div>
						);
					})}
				</FieldGroup>
				{profileSelectionError && <FieldError>{profileSelectionError}</FieldError>}
			</FieldSet>

			{registrableProfileTypes.length > 1 && (
				<FieldSet>
					<FieldLegend variant="label">Scegli il profilo principale <RequiredMark /></FieldLegend>
					<FieldDescription>È il profilo che rappresenterà per primo la tua presenza sulla piattaforma.</FieldDescription>
					<RadioGroup
						value={primaryProfileType}
						onValueChange={choosePrimary}
						aria-invalid={showPrimaryProfileError}
						className="grid gap-3 sm:grid-cols-2"
					>
						{PROFILE_OPTIONS.filter(({value}) => isRegistrableProfileType(value) && registrableProfileTypes.includes(value)).map(({value, label, icon: Icon}) => (
							<FieldLabel key={value} htmlFor={`registration-primary-${value}`}>
								<Field orientation="horizontal">
									<Icon aria-hidden="true" />
									<FieldTitle>{label}</FieldTitle>
									<RadioGroupItem id={`registration-primary-${value}`} value={value} aria-invalid={showPrimaryProfileError} />
								</Field>
							</FieldLabel>
						))}
					</RadioGroup>
					{showPrimaryProfileError && <FieldError>Seleziona il profilo principale per continuare.</FieldError>}
				</FieldSet>
			)}
		</FieldGroup>
	);
}
