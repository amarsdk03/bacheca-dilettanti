import {useEffect, useRef, useState} from "react";

export function usePublicationImage() {
	const [image, setImage] = useState<File | null>(null);
	const [previewUrl, setPreviewUrl] = useState<string | null>(null);
	const currentUrl = useRef<string | null>(null);

	useEffect(() => () => {
		if (currentUrl.current) URL.revokeObjectURL(currentUrl.current);
		currentUrl.current = null;
	}, []);

	function updateImage(nextImage: File | null) {
		if (currentUrl.current) URL.revokeObjectURL(currentUrl.current);
		const nextUrl = nextImage ? URL.createObjectURL(nextImage) : null;
		currentUrl.current = nextUrl;
		setPreviewUrl(nextUrl);
		setImage(nextImage);
	}

	return {image, previewUrl, updateImage};
}
