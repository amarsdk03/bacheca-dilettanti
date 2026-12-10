import Image from "next/image";

const bannerSizes = "(min-width: 1216px) 384px, (min-width: 1024px) calc((100vw - 4rem) / 3), (min-width: 640px) calc((100vw - 3rem) / 3), calc((100vw - 2rem) / 3)";

export default function DirectorySponsorBanners() {
	return (
		<div className="mt-8 flex w-full items-center justify-between">
			{["left", "center", "right"].map(slot => (
				<Image
					key={slot}
					src="/banner-pubblicita/placeholder.png"
					width={384}
					height={108}
					alt="Pubblicita per sponsor qui!"
					sizes={bannerSizes}
					loading="lazy"
				/>
			))}
		</div>
	);
}
