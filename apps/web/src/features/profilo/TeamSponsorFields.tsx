"use client";

import {useEffect, useRef} from "react";
import {ArrowDown, ArrowUp, Plus, Trash2} from "lucide-react";
import {Button} from "@/components/ui/button";
import {Field, FieldDescription, FieldError, FieldGroup, FieldLabel, FieldLegend, FieldSet} from "@/components/ui/field";
import {Input} from "@/components/ui/input";
import {MAX_SPONSOR_NAME, MAX_TEAM_SPONSORS, sponsorImageError, sponsorLink, teamSponsorImageHref} from "./team-sponsors";

export type TeamSponsorDraft = {id: string; name: string; link: string; imageId: string | null; file: File | null};

function DraftImage({file, url}: {file: File | null; url?: string}) {
	const image = useRef<HTMLImageElement>(null);
	useEffect(() => {
		if (!file || !image.current) return;
		const preview = URL.createObjectURL(file);
		image.current.src = preview;
		return () => URL.revokeObjectURL(preview);
	}, [file]);
	if (!file && !url) return null;
	// eslint-disable-next-line @next/next/no-img-element
	return <img ref={image} src={file ? undefined : url} alt="Anteprima dello sponsor" className="h-20 w-36 rounded-md border object-contain" />;
}

export function sponsorDraftError(item: TeamSponsorDraft) {
	if (!item.name.trim() || item.name.trim().length > MAX_SPONSOR_NAME) return "Inserisci il nome dello sponsor.";
	if (sponsorLink(item.link) === undefined) return "Inserisci un link HTTP o HTTPS valido.";
	if (item.file) return sponsorImageError(item.file);
	return item.imageId ? null : "Seleziona un’immagine per lo sponsor.";
}

export default function TeamSponsorFields({profileId, items, onChange, showErrors}: {
	profileId?: string; items: TeamSponsorDraft[]; onChange: (items: TeamSponsorDraft[]) => void; showErrors: boolean;
}) {
	const update = (id: string, patch: Partial<TeamSponsorDraft>) => onChange(items.map(item => item.id === id ? {...item, ...patch} : item));
	function move(from: number, to: number) {
		const reordered = [...items];
		[reordered[from], reordered[to]] = [reordered[to], reordered[from]];
		onChange(reordered);
	}

	return (
		<FieldSet>
			<FieldLegend>Sponsor e partner</FieldLegend>
			<FieldDescription>Puoi aggiungere fino a tre sponsor. Nome, immagine e link saranno visibili nel profilo pubblico della squadra.</FieldDescription>
			<FieldGroup>
				{items.map((item, index) => {
					const error = showErrors ? sponsorDraftError(item) : item.file && sponsorImageError(item.file);
					const id = "team-sponsor-" + item.id;
					return (
						<FieldSet key={item.id} className="gap-3 rounded-lg border p-3">
							<FieldLegend variant="label">Sponsor {index + 1}</FieldLegend>
							<div className="flex flex-wrap gap-2">
								<Button type="button" size="sm" variant="outline" disabled={index === 0} onClick={() => move(index, index - 1)}>
									<ArrowUp data-icon="inline-start" aria-hidden="true" />Sposta su
								</Button>
								<Button type="button" size="sm" variant="outline" disabled={index === items.length - 1} onClick={() => move(index, index + 1)}>
									<ArrowDown data-icon="inline-start" aria-hidden="true" />Sposta giù
								</Button>
								<Button type="button" size="sm" variant="ghost" onClick={() => onChange(items.filter(other => other.id !== item.id))}>
									<Trash2 data-icon="inline-start" aria-hidden="true" />Rimuovi sponsor
								</Button>
							</div>
							<Field>
								<FieldLabel htmlFor={id + "-name"}>Nome sponsor</FieldLabel>
								<Input id={id + "-name"} value={item.name} maxLength={MAX_SPONSOR_NAME} required
									onChange={event => update(item.id, {name: event.target.value})} />
							</Field>
							<Field>
								<FieldLabel htmlFor={id + "-link"}>Link facoltativo</FieldLabel>
								<Input id={id + "-link"} type="url" value={item.link} maxLength={2048}
									onChange={event => update(item.id, {link: event.target.value})} />
							</Field>
							<Field data-invalid={Boolean(error)}>
								<FieldLabel htmlFor={id + "-image"}>{item.imageId || item.file ? "Sostituisci immagine" : "Immagine sponsor"}</FieldLabel>
								<Input id={id + "-image"} type="file" accept="image/png,image/jpeg,image/webp"
									aria-describedby={id + "-image-help"}
									aria-invalid={Boolean(item.file && sponsorImageError(item.file))}
									onChange={event => {
										const file = event.currentTarget.files?.[0];
										event.currentTarget.value = "";
										if (file) update(item.id, {file});
									}} />
								<FieldDescription id={id + "-image-help"}>PNG, JPEG o WebP, fino a 5 MB e 40 megapixel.</FieldDescription>
								<DraftImage file={item.file} url={profileId && item.imageId ? teamSponsorImageHref(profileId, item.imageId) : undefined} />
								{item.file && item.imageId && <Button type="button" variant="outline" size="sm" className="self-start"
									onClick={() => update(item.id, {file: null})}>Mantieni immagine attuale</Button>}
								{error && <FieldError>{error}</FieldError>}
							</Field>
						</FieldSet>
					);
				})}
				{items.length < MAX_TEAM_SPONSORS && (
					<Button type="button" variant="outline" className="self-start"
						onClick={() => onChange([...items, {id: crypto.randomUUID(), name: "", link: "", imageId: null, file: null}])}>
						<Plus data-icon="inline-start" aria-hidden="true" />Aggiungi sponsor
					</Button>
				)}
			</FieldGroup>
		</FieldSet>
	);
}
