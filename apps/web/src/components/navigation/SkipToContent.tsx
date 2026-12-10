"use client";

export default function SkipToContent() {
	return (
		<a href="#contenuto-principale"
			className="sr-only focus:not-sr-only focus:fixed focus:top-2 focus:left-2 focus:z-[100] focus:rounded-md focus:bg-background focus:px-4 focus:py-2 focus:text-foreground focus:outline-2"
			onClick={event => {
				const afterNavigation = Array.from(document.querySelectorAll<HTMLElement>("[data-after-navigation]"))
					.find(element => element.getClientRects().length > 0);
				if (!afterNavigation) return;
				event.preventDefault();
				afterNavigation.focus({preventScroll: true});
				afterNavigation.scrollIntoView();
			}}>
			Salta al contenuto
		</a>
	);
}
