import "server-only";
import {createHmac} from "node:crypto";
import {isIP} from "node:net";
import {headers} from "next/headers";

export async function anonymousReportSource() {
  const mode = process.env.REPORT_SOURCE_MODE;
  if (!mode || mode === "off") return null;
  const secret = process.env.REPORT_SOURCE_HMAC_KEY;
  if (mode !== "vercel-direct" || process.env.VERCEL !== "1" || !secret || !/^[a-f0-9]{64}$/i.test(secret)) {
    throw new Error("REPORT_SOURCE_UNAVAILABLE");
  }
  const input = (await headers()).get("x-vercel-forwarded-for");
  if (!input || input.includes("%") || !isIP(input)) throw new Error("REPORT_SOURCE_UNAVAILABLE");
  let address = isIP(input) === 6 ? new URL("http://[" + input + "]").hostname.slice(1,-1) : input;
  const mapped = /^::ffff:([a-f0-9]{1,4}):([a-f0-9]{1,4})$/.exec(address);
  if (mapped) {
    const bytes = Buffer.alloc(4);
    bytes.writeUInt16BE(parseInt(mapped[1],16));
    bytes.writeUInt16BE(parseInt(mapped[2],16),2);
    address = Array.from(bytes).join(".");
  }
  const now = Date.now();
  function digest(time: number) {
    const day = new Date(time).toISOString().slice(0,10);
    return createHmac("sha256", Buffer.from(secret!, "hex")).update(day + ":" + address).digest("hex");
  }
  return {p_source_today: digest(now), p_source_yesterday: digest(now - 86_400_000)};
}
