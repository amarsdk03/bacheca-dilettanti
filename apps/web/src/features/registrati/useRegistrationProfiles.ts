import {useState} from "react";
import {isProfileType, MAX_PROFILE_COUNT, PROFILE_OPTIONS, type ProfileType} from "@/features/profilo/profile-model";
import {isPrimaryRegistrationProfileType, isRegistrableProfileType} from "@/features/registrati/registration-payload";

export function useRegistrationProfiles(acknowledgeServerError: () => void) {
	const [selectedProfileTypes, setSelectedProfileTypes] = useState<ProfileType[]>([]);
	const [primaryProfileType, setPrimaryProfileType] = useState<ProfileType | "">("");
	const [profileSelectionError, setProfileSelectionError] = useState<string>();
	const [showPrimaryProfileError, setShowPrimaryProfileError] = useState(false);
	const selectedProfilesInCatalogOrder = PROFILE_OPTIONS
		.map((option) => option.value)
		.filter((type) => selectedProfileTypes.includes(type));
	const registrableProfileTypes = selectedProfilesInCatalogOrder.filter(isRegistrableProfileType);
	const currentProfileType = isPrimaryRegistrationProfileType(primaryProfileType) && registrableProfileTypes.includes(primaryProfileType)
		? primaryProfileType
		: null;

	const toggleProfileType = (type: ProfileType, checked: boolean) => {
		acknowledgeServerError();
		if (checked && selectedProfileTypes.includes(type)) return;
		if (checked && selectedProfileTypes.length >= MAX_PROFILE_COUNT) {
			setProfileSelectionError(`Puoi selezionare al massimo ${MAX_PROFILE_COUNT} profili.`);
			return;
		}

		const nextSelectedProfileTypes = checked
			? [...selectedProfileTypes, type]
			: selectedProfileTypes.filter((selectedType) => selectedType !== type);
		const previousRegistrableProfiles = selectedProfileTypes.filter(isRegistrableProfileType);
		const nextRegistrableProfiles = nextSelectedProfileTypes.filter(isRegistrableProfileType);

		setSelectedProfileTypes(nextSelectedProfileTypes);
		setPrimaryProfileType((previousPrimary) => {
			if (nextRegistrableProfiles.length === 0) return "";
			if (nextRegistrableProfiles.length === 1) return nextRegistrableProfiles[0];
			if (previousRegistrableProfiles.length <= 1) return "";
			return previousPrimary !== "" && isRegistrableProfileType(previousPrimary) && nextRegistrableProfiles.includes(previousPrimary)
				? previousPrimary
				: "";
		});

		setProfileSelectionError(undefined);
		setShowPrimaryProfileError(false);
	};

	const choosePrimary = (value: string) => {
		if (!isProfileType(value) || !isRegistrableProfileType(value) || !registrableProfileTypes.includes(value)) return;
		acknowledgeServerError();
		setPrimaryProfileType(value);
		setShowPrimaryProfileError(false);
	};

	function validateSelection() {
		if (selectedProfileTypes.length === 0) {
			setProfileSelectionError("Seleziona almeno una tipologia di profilo per continuare.");
			return false;
		}

		if (registrableProfileTypes.length === 0) {
			setProfileSelectionError("Seleziona almeno una tipologia di profilo disponibile.");
			return false;
		}

		if (!primaryProfileType || !isRegistrableProfileType(primaryProfileType) || !registrableProfileTypes.includes(primaryProfileType)) {
			setShowPrimaryProfileError(true);
			return false;
		}
		return true;
	}

	return {
		selectedProfileTypes, primaryProfileType, selectedProfilesInCatalogOrder, registrableProfileTypes, currentProfileType,
		profileSelectionError, setProfileSelectionError, showPrimaryProfileError, setShowPrimaryProfileError,
		toggleProfileType, choosePrimary, validateSelection,
	};
}
