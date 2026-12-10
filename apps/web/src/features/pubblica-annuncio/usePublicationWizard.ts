import {
	PROFESSIONAL_REGIONS_EMPTY_MESSAGE,
	professionalLocationsAllowed
} from "@/features/profilo/professional-regions";
import {useRef, useState} from "react";
import {
	createProfileDrafts,
	createProfileLocations,
	type ProfileDrafts,
	type ProfileDraftUpdater,
	type ProfileLocationDraft,
	type ProfileLocations,
} from "@/features/profilo/profile-model";

import {createProfileSocialLinks, type ProfileSocialPlatform,} from "@/features/profilo/profile-social-links";
import {
	type AnnouncementContacts,
	type AnnouncementExtras,
	announcementRegionsAllowed,
	cloneProfileDrafts,
	cloneProfileLocations,
	cloneProfileSocialLinks,
	createAnnouncementDetailsDrafts,
	getContactErrors,
	getAnnouncementValidationErrors,
	getProfileValidationErrors,
	isPublishableProfileType,
	isTeamAnnouncementSubtype,
	PROFESSIONAL_AREA_ERROR,
	type PublishableProfileType,
	type PublishProfileContext,
	type TeamAnnouncementSubtype,
} from "@/features/pubblica-annuncio/publish-model";
import {getAnnouncementImageError} from "./types/announcementExtras";
import {buildPublicationPayload, prepareAnnouncementLocations, seedAnnouncementDetails} from "./publication-draft";
import {usePublicationImage} from "./usePublicationImage";

export function usePublicationWizard(registered: boolean, profileContext: PublishProfileContext | null) {
	const [step, setStep] = useState(1);
	const [profileType, setProfileType] = useState<PublishableProfileType | "">("");
	const [teamSubtype, setTeamSubtype] = useState<TeamAnnouncementSubtype | null>(null);
	const [profileDrafts, setProfileDrafts] = useState<ProfileDrafts>(() => (
		registered && profileContext ? cloneProfileDrafts(profileContext.drafts) : createProfileDrafts()
	));
	const [profileLocations, setProfileLocations] = useState<ProfileLocations>(() => (
		registered && profileContext ? cloneProfileLocations(profileContext.locations) : createProfileLocations()
	));
	const [profileSocialLinks, setProfileSocialLinks] = useState(() => (
		registered && profileContext ? cloneProfileSocialLinks(profileContext.socialLinks) : createProfileSocialLinks()
	));
	const [announcementDrafts, setAnnouncementDrafts] = useState(createAnnouncementDetailsDrafts);
	const [announcementTitle, setAnnouncementTitle] = useState("");
	const [announcementLocations, setAnnouncementLocations] = useState<ProfileLocationDraft[]>([]);
	const [contacts, setContacts] = useState<AnnouncementContacts>({email: "", phone: "", contactRole: ""});
	const [saveContacts, setSaveContacts] = useState(false);
	const contactErrors = getContactErrors(contacts);
	const [extras, setExtras] = useState<AnnouncementExtras>({genericLink: ""});
	const {image: announcementImage, previewUrl: announcementImagePreviewUrl, updateImage: updateAnnouncementImage} = usePublicationImage();
	const [profileUnlocked, setProfileUnlocked] = useState(false);
	const [submissionId, setSubmissionId] = useState(() => globalThis.crypto.randomUUID());
	const [profileValidationVisible, setProfileValidationVisible] = useState(false);
	const [announcementValidationVisible, setAnnouncementValidationVisible] = useState(false);
	const profileLocationSnapshot = useRef<string | null>(null);
	const enabledProfileTypes = registered ? profileContext?.enabledProfileTypes ?? [] : [];
	const authorizedRestrictedProfileTypes = registered ? profileContext?.authorizedRestrictedProfileTypes ?? [] : [];
	const profileDirty = Boolean(
		registered
		&& profileContext
		&& profileType
		&& JSON.stringify({
			draft: profileDrafts[profileType],
			locations: profileLocations[profileType],
			socialLinks: profileSocialLinks[profileType],
		}) !== JSON.stringify({
			draft: profileContext.drafts[profileType],
			locations: profileContext.locations[profileType],
			socialLinks: profileContext.socialLinks[profileType],
		}),
	);
	const imageError = getAnnouncementImageError(announcementImage);

	const professionalRegions = profileContext?.professionalRegions ?? [];
	const allProfileValidationErrors = profileType
		? getProfileValidationErrors(profileType, profileDrafts, profileLocations)
		: {};
	const profileValidationErrors = registered && (!profileUnlocked || !profileDirty)
		? {...allProfileValidationErrors, nationality: undefined}
		: allProfileValidationErrors;
	if (profileType === "servizi-consulenze" && !professionalLocationsAllowed(profileLocations[profileType], professionalRegions)) {
		profileValidationErrors.locations = professionalRegions.length === 0 ? PROFESSIONAL_REGIONS_EMPTY_MESSAGE : PROFESSIONAL_AREA_ERROR;
	}
	const profileValidationMessage = profileType
		? Object.values({...profileValidationErrors, ...contactErrors}).find(Boolean) ?? null
		: "Seleziona una tipologia di profilo.";
	const announcementValidationErrors = profileType
		? getAnnouncementValidationErrors(profileType, teamSubtype, announcementDrafts, announcementLocations, contacts, extras, announcementTitle)
		: {};
	const allowedAnnouncementRegions = profileType === "servizi-consulenze"
		? professionalRegions
		: undefined;
	if (allowedAnnouncementRegions && !announcementRegionsAllowed(announcementLocations, allowedAnnouncementRegions)) {
		announcementValidationErrors.locations = PROFESSIONAL_AREA_ERROR;
	}
	const announcementValidationMessage = profileType
		? Object.values(announcementValidationErrors).find(Boolean) ?? null
		: "Seleziona una tipologia di profilo.";
	const step1Valid = profileType !== "" && (profileType !== "squadra" || teamSubtype !== null);
	const step2Valid = step1Valid && profileValidationMessage === null;
	const step3Valid = step2Valid && announcementValidationMessage === null && imageError === null;

	const payload = buildPublicationPayload({
		profileType, teamSubtype, registered, profileUnlocked, profileDirty, profileDrafts, profileLocations,
		profileSocialLinks, announcementDrafts, announcementTitle, announcementLocations,
		contacts, extras, saveContacts, submissionId,
	});

	const goToStep = (nextStep: number) => {
		setStep(nextStep);
		window.scrollTo({top: 0, behavior: "smooth"});
	};

	const handleTabChange = (value: string) => {
		const targetStep = Number(value.replace("tab-", ""));
		if (targetStep === 2 && !step1Valid) return;
		if (targetStep === 3 && !step2Valid) return;
		if (targetStep === 4 && !step3Valid) return;
		if (targetStep === 3 && step < 3) {
			prepareAnnouncementStep();
			return;
		}
		goToStep(targetStep);
	};

	const handleProfileTypeChange = (value: string) => {
		if (!isPublishableProfileType(value)) return;
		if (registered && !enabledProfileTypes.includes(value)) return;
		if (value === profileType) return;
		resetCompilation(value);
		setProfileType(value);
		setTeamSubtype(null);
	};

	const handleTeamSubtypeChange = (value: string) => {
		if (!isTeamAnnouncementSubtype(value) || value === teamSubtype) return;
		resetCompilation();
		setTeamSubtype(value);
	};

	const resetCompilation = (nextType = profileType) => {
		setProfileDrafts(registered && profileContext ? cloneProfileDrafts(profileContext.drafts) : createProfileDrafts());
		setProfileLocations(registered && profileContext ? cloneProfileLocations(profileContext.locations) : createProfileLocations());
		setProfileSocialLinks(registered && profileContext ? cloneProfileSocialLinks(profileContext.socialLinks) : createProfileSocialLinks());
		setAnnouncementDrafts(createAnnouncementDetailsDrafts());
		setAnnouncementTitle("");
		setContacts((nextType && profileContext?.contactDefaults?.[nextType]) || {email: "", phone: "", contactRole: ""});
		setSaveContacts(false);
		setExtras({genericLink: ""});
		updateAnnouncementImage(null);
		setSubmissionId(globalThis.crypto.randomUUID());
		setStep(1);
		setProfileValidationVisible(false);
		setAnnouncementValidationVisible(false);
		setProfileUnlocked(false);
		setAnnouncementLocations([]);
		profileLocationSnapshot.current = null;
	};

	const updateProfileDraft: ProfileDraftUpdater = (type, field, value) => {
		setProfileDrafts((previous) => ({
			...previous,
			[type]: {...previous[type], [field]: value},
		}) as ProfileDrafts);
	};

	const updateProfileLocations = (type: PublishableProfileType, value: ProfileLocationDraft[]) => {
		setProfileLocations((previous) => ({...previous, [type]: value}));
	};

	const updateProfileSocialLinks = (type: PublishableProfileType, platform: ProfileSocialPlatform, value: string) => {
		setProfileSocialLinks((previous) => ({
			...previous,
			[type]: {...previous[type], [platform]: value},
		}));
	};

	const prepareAnnouncementStep = () => {
		if (!profileType || profileValidationMessage) {
			setProfileValidationVisible(true);
			return;
		}

		const nextLocations = prepareAnnouncementLocations(profileType, profileLocations[profileType], profileLocationSnapshot.current);
		profileLocationSnapshot.current = nextLocations.snapshot;
		if (nextLocations.locations !== null) setAnnouncementLocations(nextLocations.locations);
		setAnnouncementDrafts((previous) => seedAnnouncementDetails(profileType, profileDrafts, previous));
		setProfileValidationVisible(false);
		goToStep(3);
	};

	const continueToConfirmation = () => {
		if (announcementValidationMessage || imageError) {
			setAnnouncementValidationVisible(true);
			return;
		}
		setAnnouncementValidationVisible(false);
		goToStep(4);
	};


	return {
		step, step1Valid, step2Valid, step3Valid, goToStep, handleTabChange,
		handleProfileTypeChange, handleTeamSubtypeChange, prepareAnnouncementStep, continueToConfirmation,
		profileType, teamSubtype, enabledProfileTypes, authorizedRestrictedProfileTypes, submissionId,
		profileDrafts, profileLocations, profileSocialLinks, profileUnlocked, setProfileUnlocked,
		professionalRegions, updateProfileDraft, updateProfileLocations, updateProfileSocialLinks,
		profileValidationErrors: profileValidationVisible ? profileValidationErrors : {},
		contacts, setContacts, contactErrors: profileValidationVisible ? contactErrors : {}, saveContacts, setSaveContacts,
		allowedAnnouncementRegions, announcementDrafts, setAnnouncementDrafts, announcementTitle, setAnnouncementTitle,
		announcementLocations, setAnnouncementLocations, extras, setExtras,
		announcementImage, announcementImagePreviewUrl, updateAnnouncementImage,
		announcementValidationErrors: announcementValidationVisible ? announcementValidationErrors : {},
		payload,
	};
}
