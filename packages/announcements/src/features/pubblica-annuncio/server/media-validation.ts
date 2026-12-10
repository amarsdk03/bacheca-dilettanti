import "server-only";
import sharp from "sharp";
import {detectAnnouncementImageMime, MAX_ANNOUNCEMENT_IMAGE_BYTES} from "../types/announcementExtras";

export const MAX_IMAGE_PIXELS = 40_000_000;
const uuid = "[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}";
const announcementKey = new RegExp(`^${uuid}/${uuid}/[0-9a-f]{64}\\.(jpg|png|webp)$`);
const revision = new RegExp(`^${uuid}\\.webp$`, "i");

export function validAnnouncementKey(key: string, mime: string) {
  const match = announcementKey.exec(key);
  return !!match && match[0] === key && mime === "image/" + (match[1] === "jpg" ? "jpeg" : match[1]);
}

export function validProfileKey(key: string, profileId: string, scope: string) {
  const parts = key.split("/");
  if (parts.length !== 3 || parts[0] !== profileId.toLowerCase() || parts[2].length !== 41 || !revision.test(parts[2])) return false;
  return parts[1] === "principale" || (scope !== "main" && parts[1] === scope)
    || (scope === "servizi-consulenze" && parts[1] === "professionisti-studi");
}

// Check container boundaries without decompressing a historical image on every request.
function completeImage(bytes: Buffer, mime: string) {
  if (mime === "image/webp") return bytes.readUInt32LE(4) + 8 === bytes.length;
  if (mime === "image/jpeg") return bytes.lastIndexOf(Buffer.from([0xff, 0xd9])) > 2;
  for (let offset = 8; offset + 12 <= bytes.length;) {
    const length = bytes.readUInt32BE(offset);
    if (offset + 12 + length > bytes.length) return false;
    if (bytes.toString("ascii", offset + 4, offset + 8) === "IEND") return length === 0;
    offset += 12 + length;
  }
  return false;
}

export async function validUpload(bytes: Uint8Array, mime: string) {
  if (!bytes.length || bytes.length > MAX_ANNOUNCEMENT_IMAGE_BYTES || detectAnnouncementImageMime(bytes) !== mime) return false;
  if (!completeImage(Buffer.from(bytes.buffer, bytes.byteOffset, bytes.byteLength), mime)) return false;
  try {
    const source = sharp(bytes, {animated: true, limitInputPixels: MAX_IMAGE_PIXELS, failOn: "warning"});
    const meta = await source.metadata();
    if (!meta.width || !meta.height || meta.width * meta.height > MAX_IMAGE_PIXELS || "image/" + meta.format !== mime) return false;
    // Force decoding before admitting the original bytes to Storage.
    await source.resize(1, 1, {fit: "fill"}).raw().toBuffer();
    return true;
  } catch {
    return false;
  }
}

export async function validStoredImage(file: Blob, mime: string, maxBytes = MAX_ANNOUNCEMENT_IMAGE_BYTES) {
  if (!file.size || file.size > maxBytes) return false;
  const bytes = Buffer.from(await file.arrayBuffer());
  if (bytes.length !== file.size || detectAnnouncementImageMime(bytes) !== mime || !completeImage(bytes, mime)) return false;
  try {
    // Metadata inspection doesn't decode the pixels or impose the upload cap on historical images.
    const meta = await sharp(bytes, {limitInputPixels: false}).metadata();
    return !!meta.width && !!meta.height && "image/" + meta.format === mime;
  } catch {
    return false;
  }
}
