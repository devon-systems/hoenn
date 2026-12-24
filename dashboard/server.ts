const node = 'cluster="hoenn",job="node"';
const root = node + ',mountpoint="/"';
const metrics = {
  cpu: `100 * (1 - avg by(host) (rate(node_cpu_seconds_total{${node},mode="idle"}[5m])))`,
  memory: `100 * (1 - node_memory_MemAvailable_bytes{${node}} / node_memory_MemTotal_bytes{${node}})`,
  disk: `max by(host) (100 * (1 - node_filesystem_avail_bytes{${root}} / node_filesystem_size_bytes{${root}}))`,
  load: `node_load1{${node}}`,
  cores: `count by(host) (node_cpu_seconds_total{${node},mode="idle"})`,
};
const containers =
  'cluster="hoenn",job="cadvisor",container!="",container!="POD",pod!=""';
const pods = {
  cpu: `sum by(namespace,pod) (rate(container_cpu_usage_seconds_total{${containers}}[5m]))`,
  memory: `sum by(namespace,pod) (container_memory_working_set_bytes{${containers}}) / 1048576`,
};
const ranges = new Map([
  ["1h", 3600],
  ["6h", 21600],
  ["24h", 86400],
  ["7d", 604800],
  ["30d", 2592000],
]);
type Sample = [number, string];
type Series = {
  metric: Record<string, string>;
  values: Sample[];
  value: Sample;
};
type Stream = { stream: { namespace?: string }; values: [string, string][] };
async function query<T>(path: string, params: Record<string, string>) {
  const host = Bun.env.MONITOR_HOST ?? "127.0.0.1";
  const response = await fetch(
    `http://${host}:${path.startsWith("/loki") ? 3030 : 3020}${path}?${new URLSearchParams(params)}`,
    { signal: AbortSignal.timeout(15000) },
  );
  if (!response.ok) throw Error(`Upstream ${response.status}`);
  const result = (await response.json()) as { data: { result: T[] } };
  return result.data.result;
}
async function snapshot(view: string, seconds: number) {
  const end = Math.floor(Date.now() / 1000);
  const interval = { start: String(end - seconds), end: String(end) };
  if (view === "events") {
    const streams = await query<Stream>("/loki/api/v1/query_range", {
      ...interval,
      query: '{cluster="hoenn",job="kubernetes-events"}',
      limit: "100",
      direction: "backward",
    });
    return streams
      .flatMap(({ stream, values }) =>
        values.map(([time, line]) => {
          const { name, kind, reason, type, msg } = JSON.parse(line);
          return {
            time: Number(time) / 1e6,
            namespace: stream.namespace,
            name,
            kind,
            reason,
            type,
            msg,
          };
        }),
      )
      .sort((a, b) => b.time - a.time);
  }
  const history = view === "hosts";
  const step = Math.max(60, seconds / 240);
  const rows = await Promise.all(
    Object.entries(history ? metrics : pods).map(async ([key, expr]) => {
      const series = await query<Series>(
        history ? "/api/v1/query_range" : "/api/v1/query",
        history
          ? { ...interval, step: String(step), query: expr }
          : { query: expr, time: interval.end },
      );
      return [
        key,
        series.map(({ metric, values, value }) => ({
          name: history ? metric.host : metric.namespace + "/" + metric.pod,
          points: (history ? values : [value]).map(([t, v]) => [t, Number(v)]),
        })),
      ] as const;
    }),
  );
  return { end, step, seconds, rows: Object.fromEntries(rows) };
}
const cache = new Map<string, { until: number; data: Promise<unknown> }>();
Bun.serve({
  hostname: Bun.env.BIND_ADDRESS ?? "127.0.0.1",
  port: 3040,
  idleTimeout: 20,
  async fetch(req) {
    const { pathname, searchParams } = new URL(req.url);
    if (req.method !== "GET") return new Response(null, { status: 405 });
    const match = pathname.match(/^\/api\/(hosts|pods|events)$/);
    if (match) {
      const view = match[1];
      const seconds = ranges.get(
        view === "pods" ? "1h" : (searchParams.get("range") ?? "1h"),
      );
      if (!seconds) return new Response(null, { status: 400 });
      const key = view + seconds;
      let entry = cache.get(key);
      if (!entry || entry.until <= Date.now()) {
        entry = { until: Date.now() + 20000, data: snapshot(view, seconds) };
        cache.set(key, entry);
      }
      try {
        return Response.json(await entry.data, {
          headers: { "Cache-Control": "no-store" },
        });
      } catch (error) {
        cache.delete(key);
        console.error(error);
        return new Response(null, { status: 502 });
      }
    }
    const file = /^\/assets\/[\w.-]+$/.test(pathname)
      ? pathname
      : ["/", "/pods", "/events"].includes(pathname)
        ? "/index.html"
        : null;
    if (!file) return new Response(null, { status: 404 });
    return new Response(Bun.file(import.meta.dir + "/dist" + file), {
      headers: {
        "Content-Security-Policy":
          "default-src 'self'; style-src 'self' 'unsafe-inline'; frame-ancestors 'none'",
      },
    });
  },
});
