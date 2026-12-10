import assert from "node:assert/strict";
import {test} from "node:test";
import {crc32, deflateSync} from "node:zlib";
import {createHash} from "node:crypto";
import sharp from "sharp";
import {adminServerLoader} from "./helpers/admin-server-loader.mjs";
import {images, mediaId} from "./helpers/media-fixtures.mjs";

const load = adminServerLoader();
const {validUpload, validStoredImage, validProfileKey} =
  load("packages/announcements/src/features/pubblica-annuncio/server/media-validation.ts");

function grayscalePng(width, height) {
  function chunk(name, data) {
    const body = Buffer.concat([Buffer.from(name), data]);
    const length = Buffer.alloc(4), checksum = Buffer.alloc(4);
    length.writeUInt32BE(data.length);
    checksum.writeUInt32BE(crc32(body));
    return Buffer.concat([length, body, checksum]);
  }
  const header = Buffer.alloc(13);
  header.writeUInt32BE(width);
  header.writeUInt32BE(height, 4);
  header[8] = 8;
  return Buffer.concat([Buffer.from([137,80,78,71,13,10,26,10]), chunk("IHDR", header),
    chunk("IDAT", deflateSync(Buffer.alloc((width + 1) * height))), chunk("IEND", Buffer.alloc(0))]);
}

test("40 megapixels applies at upload while larger historical images can still be read", async () => {
  const atLimit = grayscalePng(8000, 5000), over = grayscalePng(8000, 5001);
  assert(await validUpload(atLimit, "image/png"));
  assert.equal(await validUpload(over, "image/png"), false);
  assert(await validStoredImage(new Blob([over]), "image/png"));
  for (const [mime, bytes] of Object.entries(images)) {
    assert(await validUpload(bytes, mime));
    assert.equal(await validUpload(bytes.subarray(0, -10), mime), false);
    assert.equal(await validStoredImage(new Blob([bytes.subarray(0, -10)]), mime), false);
  }
  assert.equal(await validUpload(images["image/png"], "image/jpeg"), false);
  assert.equal(await validUpload(Buffer.alloc(5 * 1024 * 1024 + 1), "image/png"), false);
});

test("original JPEG orientation and EXIF remain byte-identical through validation", async () => {
  const jpeg = images["image/jpeg"], original = Buffer.from(jpeg);
  const meta = await sharp(jpeg).metadata();
  assert.equal(meta.orientation, 6);
  assert(meta.exif.includes("B10 fixture"));
  assert(await validUpload(jpeg, "image/jpeg"));
  assert.deepEqual(jpeg, original);
  assert.equal(createHash("sha256").update(jpeg).digest("hex"), createHash("sha256").update(original).digest("hex"));
});

test("photo download accepts inherited and historical keys and checks profile and scope", () => {
  const path = scope => mediaId + "/" + scope + "/" + mediaId + ".webp";
  assert(validProfileKey(path("principale"), mediaId, "squadra"));
  assert(validProfileKey(path("professionisti-studi"), mediaId, "servizi-consulenze"));
  assert.equal(validProfileKey(path("squadra"), mediaId, "main"), false);
  assert.equal(validProfileKey(path("squadra"), mediaId.replace(/^1/, "a"), "squadra"), false);
  assert.equal(validProfileKey(path("squadra") + "?download", mediaId, "squadra"), false);
});

test("lost commit response preserves the file and failed cleanup is retried and acknowledged", async () => {
  const files = new Set(["old"]), retired = new Set();
  let active, committed, removeFails = true, uploadFails = false;
  const {changeProfileImage, cleanupProfileImages} = adminServerLoader({dependencies: {
    "@/features/profilo/profile-image": {profileImageHref: () => "/fixture", PROFILE_IMAGES_BUCKET: "immagini_profili"},
  }})("apps/web/src/features/profilo/server/profile-image-mutations.ts");
  const client = {
    rpc: async (name, args) => {
      switch (name) {
        case "reserve_profile_image_v1": committed = false; return {data: args.p_revision};
        case "change_profile_image_v1": active = args.p_revision; committed = true; retired.add("old"); throw Error("lost response");
        case "resolve_profile_image_v1": if (!committed) retired.add(args.p_revision); return {data: committed};
        case "cleanup_profile_images_v1":
          for (const path of args.p_removed ?? []) retired.delete(path);
          return {data: [...retired].map(path => ({path}))};
        default: assert.fail(name);
      }
    },
    storage: {from: () => ({
      upload: async path => {files.add(path); return {error: uploadFails ? Error("upload failed") : null};},
      remove: async paths => {
        assert(!paths.includes(active));
        if (removeFails) return {error: Error("offline")};
        for (const path of paths) files.delete(path);
        return {error: null};
      },
    })},
  };
  assert.equal(await changeProfileImage(client, mediaId, mediaId, "main", images["image/webp"]), "/fixture");
  assert(files.has(active) && retired.has("old"));
  removeFails = false;
  await cleanupProfileImages(client);
  await cleanupProfileImages(client);
  assert.deepEqual([...files], [active]);
  uploadFails = true;
  await assert.rejects(() => changeProfileImage(client, mediaId, mediaId, "main", images["image/webp"]), /upload failed/);
  assert.deepEqual([...files], [active]);
});
