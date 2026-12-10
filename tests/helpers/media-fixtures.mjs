import sharp from "sharp";
import {createHash} from "node:crypto";

export const mediaId = "11111111-1111-4111-8111-111111111111";
const pixel = () => sharp({create: {width: 3, height: 2, channels: 3, background: "green"}});
export const images = {
  "image/jpeg": await pixel().jpeg().withMetadata({orientation: 6}).withExifMerge({IFD0: {Artist: "B10 fixture"}, IFD3: {GPSLatitudeRef: "N", GPSLatitude: "45/1 0/1 0/1", GPSLongitudeRef: "E", GPSLongitude: "9/1 0/1 0/1"}}).toBuffer(),
  "image/png": await pixel().png().toBuffer(),
  "image/webp": await pixel().webp().toBuffer(),
};
export function announcementKey(mime) {
  const digest = createHash("sha256").update(images[mime]).digest("hex");
  return `${mediaId}/${mediaId}/${digest}.${mime === "image/jpeg" ? "jpg" : mime.slice(6)}`;
}
