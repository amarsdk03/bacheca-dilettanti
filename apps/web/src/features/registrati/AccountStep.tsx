import Link from "next/link";
import {REGEXP_ONLY_DIGITS} from "input-otp";
import {ClipboardPasteIcon, EyeIcon, EyeOffIcon} from "lucide-react";
import {Button} from "@/components/ui/button";
import {Field, FieldDescription, FieldError, FieldGroup, FieldLabel} from "@/components/ui/field";
import {Input} from "@/components/ui/input";
import {InputGroup, InputGroupAddon, InputGroupButton, InputGroupInput} from "@/components/ui/input-group";
import {InputOTP, InputOTPGroup, InputOTPSlot} from "@/components/ui/input-otp";
import {Spinner} from "@/components/ui/spinner";
import InvitationCodeInfoDialog from "@/features/inviti/InvitationCodeInfoDialog";
import {type AuthFieldErrors} from "@/features/auth/types";
import {RequiredMark} from "@/features/pubblica-annuncio/components/InputFields/FieldRequirementIndicator";
import {INVITATION_CODE_LENGTH} from "@/features/inviti/invitation-code";
import type {useRegistrationAccount} from "./useRegistrationAccount";

interface AccountStepProps {
	model: ReturnType<typeof useRegistrationAccount>;
	nextPath: string;
	fieldErrors: AuthFieldErrors;
	emailAlreadyRegistered: boolean;
}

export function AccountStep({model, nextPath, fieldErrors, emailAlreadyRegistered}: AccountStepProps) {
	const {
		account, updateAccount, pasteInvitationCode, showPassword, setShowPassword, emailLocked,
		emailRecoveryBusy, emailRecoveryError, otpError, otpFeedback, resolvedEmail, normalizedAccountEmail,
		registrationEmailStatus, verifiedSessionEmail, otpCode, setOtpCode, setOtpError, requestEmailRecovery, verifyRecoveryCode,
	} = model;
	return (
		<FieldGroup className="mx-auto max-w-2xl">
			<Field data-invalid={Boolean(fieldErrors.email || emailRecoveryError || emailAlreadyRegistered)}>
				<FieldLabel htmlFor="registration-email">Email <RequiredMark /></FieldLabel>
				<Input id="registration-email" name="email" value={account.email} onChange={(event) => updateAccount("email", event.target.value)} type="email" maxLength={254} placeholder="nome@esempio.it" autoComplete="email" required readOnly={emailLocked || emailRecoveryBusy} aria-invalid={Boolean(fieldErrors.email || emailRecoveryError || emailAlreadyRegistered)} aria-describedby={fieldErrors.email || emailRecoveryError || emailAlreadyRegistered ? "registration-email-error" : undefined} />
				{emailAlreadyRegistered ? (
					<FieldError id="registration-email-error">
						Email già registrata. <Link href={`/accedi?next=${encodeURIComponent(nextPath)}`} className="underline underline-offset-4">Accedi al tuo account</Link>.
					</FieldError>
				) : (
					<FieldError id="registration-email-error">{emailRecoveryError ?? fieldErrors.email}</FieldError>
				)}
			</Field>
			{(registrationEmailStatus === "sent" || registrationEmailStatus === "verifying" || registrationEmailStatus === "checking") && resolvedEmail === normalizedAccountEmail && (
				<Field data-invalid={Boolean(otpError)}>
					<FieldLabel htmlFor="registration-recovery-code">Codice OTP <RequiredMark /></FieldLabel>
					<div className="flex flex-col items-start justify-start sm:items-center sm:flex-row sm:justify-between gap-y-3 gap-x-5">
						<InputOTP
							id="registration-recovery-code"
							maxLength={6}
							pattern={REGEXP_ONLY_DIGITS}
							value={otpCode}
							onChange={(value) => {
								setOtpCode(value);
								setOtpError(undefined);
							}}
							inputMode="numeric"
							autoComplete="one-time-code"
							disabled={emailRecoveryBusy}
							required
							aria-required="true"
							aria-invalid={Boolean(otpError)} aria-describedby={otpError ? "registration-recovery-code-error" : undefined}
						>
							<InputOTPGroup>
								{Array.from({length: 6}, (_, index) => (
									<InputOTPSlot key={index} index={index} aria-invalid={Boolean(otpError)} />
								))}
							</InputOTPGroup>
						</InputOTP>
						<div className={"flex justify-start gap-3"}>
							<Button type="button" onClick={verifyRecoveryCode} disabled={emailRecoveryBusy} aria-busy={registrationEmailStatus === "verifying"} className="w-fit">
								{registrationEmailStatus === "verifying" && <Spinner data-icon="inline-start" aria-hidden="true" />}
								{registrationEmailStatus === "verifying" ? "Verifica…" : "Verifica codice"}
							</Button>
							<Button type="button" variant="outline" onClick={() => requestEmailRecovery(false)} disabled={emailRecoveryBusy} aria-busy={registrationEmailStatus === "checking"} className="w-fit">
								{registrationEmailStatus === "checking" && <Spinner data-icon="inline-start" aria-hidden="true" />}{registrationEmailStatus === "checking" ? "Invio in corso…" : "Invia di nuovo il codice"}
							</Button>
						</div>
					</div>
					{otpFeedback && <FieldDescription role="status">{otpFeedback}</FieldDescription>}
					<FieldError id="registration-recovery-code-error">{otpError}</FieldError>
				</Field>
			)}
			{emailLocked && <>
			<Field data-invalid={Boolean(fieldErrors.password)}>
				<FieldLabel htmlFor="registration-password">Password <RequiredMark /></FieldLabel>
				<InputGroup>
					<InputGroupInput id="registration-password" name="password" value={account.password} onChange={(event) => updateAccount("password", event.target.value)} type={showPassword ? "text" : "password"} minLength={8} maxLength={128} autoComplete="new-password" required aria-invalid={Boolean(fieldErrors.password)} aria-describedby={fieldErrors.password ? "registration-password-error" : undefined} />
					<InputGroupAddon align="inline-end">
						<InputGroupButton
							type="button"
							size="icon-xs"
							aria-label={showPassword ? "Nascondi password" : "Mostra password"}
							aria-pressed={showPassword}
							title={showPassword ? "Nascondi password" : "Mostra password"}
							onClick={() => setShowPassword((visible) => !visible)}
						>
							{showPassword ? <EyeOffIcon aria-hidden="true" /> : <EyeIcon aria-hidden="true" />}
						</InputGroupButton>
					</InputGroupAddon>
				</InputGroup>
				<FieldDescription>
					Utilizza una password sicura, composta da almeno 8 caratteri
				</FieldDescription>
				<FieldError id="registration-password-error">{fieldErrors.password}</FieldError>
			</Field>
			<Field data-invalid={Boolean(fieldErrors.confirmPassword)}>
				<FieldLabel htmlFor="registration-confirm-password">Conferma password <RequiredMark /></FieldLabel>
				<InputGroup>
					<InputGroupInput id="registration-confirm-password" name="confirmPassword" value={account.confirmPassword} onChange={(event) => updateAccount("confirmPassword", event.target.value)} type="password" minLength={8} maxLength={128} autoComplete="new-password" required aria-invalid={Boolean(fieldErrors.confirmPassword)} aria-describedby={fieldErrors.confirmPassword ? "registration-confirm-password-error" : undefined} />
				</InputGroup>
				<FieldError id="registration-confirm-password-error">{fieldErrors.confirmPassword}</FieldError>
			</Field>
			<Field data-invalid={Boolean(fieldErrors.inviteCode)}>
				<div className="flex items-center gap-0.5">
					<FieldLabel htmlFor="registration-invite-code">
						Codice invito
					</FieldLabel>
					<InvitationCodeInfoDialog />
				</div>
				<InputGroup className="h-9">
					<InputGroupInput
						id="registration-invite-code"
						name="inviteCode"
						value={account.inviteCode}
						onChange={(event) => updateAccount("inviteCode", event.target.value)}
						maxLength={INVITATION_CODE_LENGTH}
						autoComplete="off"
						aria-invalid={Boolean(fieldErrors.inviteCode)} aria-describedby={fieldErrors.inviteCode ? "registration-invite-code-error" : undefined}
					/>
					<InputGroupAddon align="inline-end" className="py-0">
						<InputGroupButton
							type="button"
							size="icon-sm"
							variant="ghost"
							className="text-foreground"
							aria-label="Incolla codice invito"
							title="Incolla codice invito"
							onClick={pasteInvitationCode}
						>
							<ClipboardPasteIcon aria-hidden="true" />
						</InputGroupButton>
					</InputGroupAddon>
				</InputGroup>
				<FieldDescription>Facoltativo. Inserisci il codice ricevuto da un amico.</FieldDescription>
				<FieldError id="registration-invite-code-error">{fieldErrors.inviteCode}</FieldError>
			</Field>
			</>}
			<FieldDescription className="text-center">
				{verifiedSessionEmail
					? "L’indirizzo email è verificato dalla sessione attiva."
					: <>Hai già un account? <Link href={`/accedi?next=${encodeURIComponent(nextPath)}`}>Accedi</Link></>}
			</FieldDescription>
		</FieldGroup>
	);
}
