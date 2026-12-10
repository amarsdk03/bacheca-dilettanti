import type {HomeChartResult, HomeMetric} from "../contracts";
import {parseHomeChart} from "../response-validation";
import {readAdminJson} from "../../dashboard/client/read-json";

const STATUS = {ok: 200, unavailable: 503} as const;

export async function readHomeChart(metric: HomeMetric, signal: AbortSignal): Promise<HomeChartResult> {
  const {status, body} = await readAdminJson(`/api/home/charts?metric=${metric}`, signal, STATUS, "HOME_UNAVAILABLE", "error");
  if (status === "denied") return {status, code: "ACCESS_DENIED"};
  if (status === "ok" && body) return {status, chart: parseHomeChart(body.chart, metric)};
  if (body?.code === "HOME_UNAVAILABLE" && typeof body.correlationId === "string")
    return {status: "unavailable", code: "HOME_UNAVAILABLE", correlationId: body.correlationId};
  throw new Error("HOME_UNAVAILABLE");
}
