import {useState} from "react";
import {toast} from "@/components/ui/toast";
import type {AuthFieldErrors} from "@/features/auth/types";
import {hasFieldErrors, validateRegistration} from "@/features/auth/validation";
import {requestRegistrationEmailRecovery, verifyRegistrationEmailRecovery} from "@/features/registrati/server/actions";
import {getInvitationCodeError, INVITATION_CODE_LENGTH} from "@/features/inviti/invitation-code";

type RegistrationEmailStatus = "unchecked" | "checking" | "sent" | "verifying" | "verified";

interface AccountDraft {
	email: string;
	password: string;
	confirmPassword: string;
	inviteCode: string;
}

const INITIAL_ACCOUNT_DRAFT: AccountDraft = {
	email: "",
	password: "",
	confirmPassword: "",
	inviteCode: "",
};

export function useRegistrationAccount(existingSessionEmail: string | null, initialInviteCode: string, acknowledgeServerError: () => void) {
	const [account, setAccount] = useState<AccountDraft>(() => ({
		...INITIAL_ACCOUNT_DRAFT,
		email: existingSessionEmail ?? "",
		inviteCode: initialInviteCode,
	}));
	const [registrationEmailStatus, setRegistrationEmailStatus] = useState<RegistrationEmailStatus>(
		existingSessionEmail ? "verified" : "unchecked",
	);
	const [resolvedEmail, setResolvedEmail] = useState<string | null>(
		existingSessionEmail?.trim().toLowerCase() ?? null,
	);
	const [verifiedSessionEmail, setVerifiedSessionEmail] = useState<string | null>(existingSessionEmail);
	const [otpCode, setOtpCode] = useState("");
	const [emailRecoveryError, setEmailRecoveryError] = useState<string>();
	const [otpError, setOtpError] = useState<string>();
	const [otpFeedback, setOtpFeedback] = useState<string>();
	const [registeredEmail, setRegisteredEmail] = useState(false);
	const [showPassword, setShowPassword] = useState(false);
	const [clientFieldErrors, setClientFieldErrors] = useState<AuthFieldErrors>({});
	const normalizedAccountEmail = account.email.trim().toLowerCase();
	const emailRecoveryBusy = registrationEmailStatus === "checking" || registrationEmailStatus === "verifying";
	const emailLocked = Boolean(verifiedSessionEmail);

	const updateAccount = (field: keyof AccountDraft, value: string) => {
		acknowledgeServerError();
		setAccount((previous) => ({...previous, [field]: value}));
		setClientFieldErrors((previous) => ({...previous, [field]: undefined}));
		if (field === "email" && !emailLocked) {
			setRegistrationEmailStatus("unchecked");
			setResolvedEmail(null);
			setOtpCode("");
			setEmailRecoveryError(undefined);
			setOtpError(undefined);
			setOtpFeedback(undefined);
			setRegisteredEmail(false);
		}
	};

	const pasteInvitationCode = async () => {
		try {
			const clipboardText = await navigator.clipboard.readText();
			const pastedCode = clipboardText.match(/(?:codice-invito=)?([0-9a-f]{16})/i)?.[1]
				?? clipboardText.trim().slice(0, INVITATION_CODE_LENGTH);
			updateAccount("inviteCode", pastedCode);
			toast.add({title: "Codice invito incollato", type: "success"});
		} catch {
			toast.add({
				title: "Incolla non riuscito",
				description: "Consenti l’accesso agli appunti oppure incolla il codice nel campo.",
				type: "error",
			});
		}
	};

	const validateAccountStep = () => {
		const formData = new FormData();
		formData.set("email", account.email);
		formData.set("password", account.password);
		formData.set("confirmPassword", account.confirmPassword);
		const {fieldErrors: nextErrors} = validateRegistration(formData);
		const inviteCodeError = getInvitationCodeError(account.inviteCode);
		if (inviteCodeError) nextErrors.inviteCode = inviteCodeError;

		setClientFieldErrors(nextErrors);
		return !hasFieldErrors(nextErrors);
	};

	const requestEmailRecovery = async (firstRequest: boolean) => {
		setRegistrationEmailStatus("checking");
		setEmailRecoveryError(undefined);
		setOtpError(undefined);
		setOtpFeedback(undefined);
		setRegisteredEmail(false);

		const result = await requestRegistrationEmailRecovery({email: normalizedAccountEmail}).catch(() => null);
		if (!result) {
			setRegistrationEmailStatus(firstRequest ? "unchecked" : "sent");
			setEmailRecoveryError("Non è stato possibile verificare l’indirizzo. Riprova tra poco.");
			return;
		}
		if (result.status === "verified") {
			setRegistrationEmailStatus("verified");
			setResolvedEmail(result.email);
			setVerifiedSessionEmail(result.email);
			setOtpFeedback(result.message);

			return;
		}
		if (result.status === "rate_limited") {
			setRegistrationEmailStatus("sent");
			setResolvedEmail(normalizedAccountEmail);
			setEmailRecoveryError(result.message);
			return;
		}
		if (result.status === "sent") {
			setRegistrationEmailStatus("sent");
			setResolvedEmail(normalizedAccountEmail);
			setOtpCode("");
			setOtpFeedback(result.message);
			return;
		}
		if (result.status === "already_registered") {
			setRegistrationEmailStatus("unchecked");
			setRegisteredEmail(true);
			setEmailRecoveryError(result.message);
			return;
		}

		setRegistrationEmailStatus(firstRequest ? "unchecked" : "sent");
		setEmailRecoveryError(result.message);
	};

	const verifyRecoveryCode = async () => {
		if (!/^\d{6}$/.test(otpCode)) {
			setOtpError("Inserisci il codice a 6 cifre ricevuto via email.");
			return;
		}

		setRegistrationEmailStatus("verifying");
		setOtpError(undefined);
		setEmailRecoveryError(undefined);
		const result = await verifyRegistrationEmailRecovery({
			email: normalizedAccountEmail,
			code: otpCode,
		}).catch(() => null);
		if (!result) {
			setRegistrationEmailStatus("sent");
			setOtpError("Non è stato possibile verificare il codice. Riprova.");
			return;
		}

		if (result.status === "verified") {
			setRegistrationEmailStatus("verified");
			setResolvedEmail(result.email);
			setVerifiedSessionEmail(result.email);
			setOtpFeedback(result.message);
			return;
		}
		if (result.status === "already_registered") {
			setRegistrationEmailStatus("unchecked");
			setRegisteredEmail(true);
			setEmailRecoveryError(result.message);
			return;
		}

		setRegistrationEmailStatus("sent");
		setOtpError(result.message);
	};

	return {
		account, updateAccount, pasteInvitationCode, showPassword, setShowPassword,
		emailLocked, emailRecoveryBusy, emailRecoveryError, otpError, otpFeedback, registeredEmail,
		resolvedEmail, normalizedAccountEmail, registrationEmailStatus, verifiedSessionEmail,
		otpCode, setOtpCode, setOtpError, requestEmailRecovery, verifyRecoveryCode,
		clientFieldErrors, validateAccountStep,
	};
}
