"use client";

import {Button} from "@/components/ui/button";

export default function WebError({retry}: {retry: () => void}) {
	return (
		<section className="mx-auto flex min-h-72 max-w-lg flex-col items-center justify-center gap-4 px-4 py-10 text-center">
			<div role="alert">
				<h1 className="text-xl font-semibold">Pagina temporaneamente non disponibile</h1>
				<p className="mt-2 text-muted-foreground">Riprova a caricare la pagina.</p>
			</div>
			<Button onClick={retry}>Riprova</Button>
		</section>
	);
}
