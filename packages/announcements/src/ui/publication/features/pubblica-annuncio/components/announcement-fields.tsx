import {Field, FieldError, FieldLabel} from "../../../components/ui/field";
import {Input} from "../../../components/ui/input";
import {Textarea} from "../../../components/ui/textarea";
import FieldRequirementIndicator from "./InputFields/FieldRequirementIndicator";
import OptionalLabel from "./InputFields/OptionalLabel";

export function DescriptionField({
	id,
	label,
	value,
	onChange,
	required = false,
	recommended = false,
	placeholder,
	error,
}: {
	id: string;
	label: string;
	value: string;
	onChange: (value: string) => void;
	required?: boolean;
	recommended?: boolean;
	placeholder?: string;
	error?: string;
}) {
	return (
		<Field data-invalid={Boolean(error)}>
			<div className="flex items-center justify-between gap-3">
				<FieldLabel htmlFor={id}>
					{label} {recommended && !required
						? <OptionalLabel value="consigliato" />
						: <FieldRequirementIndicator required={required} />}
				</FieldLabel>
				<span className="text-xs text-muted-foreground">{value.length}/5000</span>
			</div>
			<Textarea
				id={id}
				value={value}
				onChange={(event) => onChange(event.target.value.slice(0, 5000))}
				placeholder={placeholder}
				maxLength={5000}
				required={required}
				aria-required={required}
				aria-invalid={Boolean(error)}
				className="min-h-32 resize-y"
			/>
			{error && <FieldError>{error}</FieldError>}
		</Field>
	);
}

export function TextField({
	id,
	label,
	value,
	onChange,
	required = false,
	placeholder,
	type = "text",
	min,
	max,
	step,
	maxLength = 160,
	error,
}: {
	id: string;
	label: string;
	value: string;
	onChange: (value: string) => void;
	required?: boolean;
	placeholder?: string;
	type?: "text" | "number" | "date" | "time";
	min?: number;
	max?: number;
	step?: number;
	maxLength?: number;
	error?: string;
}) {
	return (
		<Field data-invalid={Boolean(error)}>
			<FieldLabel htmlFor={id}>{label} <FieldRequirementIndicator required={required} /></FieldLabel>
			<Input
				id={id}
				type={type}
				value={value}
				onChange={(event) => onChange(event.target.value)}
				placeholder={placeholder}
				min={min}
				max={max}
				step={step}
				maxLength={type === "text" ? maxLength : undefined}
				required={required}
				aria-required={required}
				aria-invalid={Boolean(error)}
			/>
			{error && <FieldError>{error}</FieldError>}
		</Field>
	);
}

