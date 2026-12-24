import { useState } from "react";
import { createRoot } from "react-dom/client";
import { BrowserRouter, NavLink, useLocation, useSearchParams } from "react-router";
import { QueryClient, QueryClientProvider, useQuery } from "@tanstack/react-query";
import {
  Activity,
  Boxes,
  ScrollText,
  RefreshCw,
  Cpu,
  MemoryStick,
  HardDrive,
  Gauge,
  Server,
  Clock3,
} from "lucide-react";
import { Button } from "@/components/ui/button";
import "@fontsource-variable/nunito-sans";
import "@fontsource/press-start-2p/latin-400.css";
import "./style.css";

type Series = { name: string; points: [number, number | null][] };
type Snapshot = {
  end: number;
  step: number;
  seconds: number;
  rows: Record<string, Series[]>;
};
type EventRow = {
  time: number;
  namespace: string;
  kind: string;
  name: string;
  reason: string;
  type: string;
  msg: string;
};
const metrics = [
  { id: "cpu", label: "CPU", icon: Cpu, detail: "Busy time · 5 min average" },
  {
    id: "memory",
    label: "Memory",
    icon: MemoryStick,
    detail: "Used · excluding available memory",
  },
  {
    id: "disk",
    label: "Disk",
    icon: HardDrive,
    detail: "Root filesystem · space in use",
  },
  {
    id: "load",
    label: "Load",
    icon: Gauge,
    detail: "Runnable and waiting tasks · 1 min average",
  },
];
const colors = ["#008c71", "#3464d9", "#e84758", "#9748c7", "#c06400", "#238ca8"];
const ranges = ["1h", "6h", "24h", "7d", "30d"];
const routes = [
  { url: "/", label: "Overview", icon: Activity, title: "Cluster overview" },
  { url: "/pods", label: "Pods", icon: Boxes, title: "Pod usage" },
  {
    url: "/events",
    label: "Events",
    icon: ScrollText,
    title: "Cluster events",
  },
];
function format(value: number | null | undefined, suffix = "", digits = 1) {
  return value == null ? "—" : value.toFixed(digits) + suffix;
}
function names(data: Snapshot) {
  return [
    ...new Set(
      Object.values(data.rows)
        .flat()
        .map((s) => s.name),
    ),
  ].sort();
}
function current(data: Snapshot, key: string, name: string) {
  const last = data.rows[key].find((s) => s.name === name)?.points.at(-1);
  return last?.[0] === data.end ? last[1] : null;
}
function clock(t: number, day = false) {
  return new Date(t * 1000).toLocaleString(
    [],
    day
      ? { month: "short", day: "numeric" }
      : { hour: "2-digit", minute: "2-digit", hour12: false },
  );
}

function History({ data }: { data: Snapshot }) {
  const [params, setParams] = useSearchParams();
  const metric = metrics.find((m) => m.id === params.get("metric")) ?? metrics[0];
  const host = params.get("host") ?? "";
  function select(key: string, value: string) {
    const next = new URLSearchParams(params);
    if (value) next.set(key, value);
    else next.delete(key);
    setParams(next);
  }
  const [cursor, setCursor] = useState<number>();
  const hosts = names(data);
  const selected = hosts.includes(host) ? host : "";
  const lines = data.rows[metric.id].filter((s) => !selected || selected === s.name);
  const { end, seconds, step } = data;
  const start = end - seconds;
  const percent = metric.id !== "load";
  const suffix = percent ? "%" : "";
  const high = percent
    ? 100
    : Math.max(
        4,
        Math.ceil(
          Math.max(0, ...lines.flatMap((s) => s.points.map((p) => p[1] ?? 0))) / 4,
        ) * 4,
      );
  const time =
    cursor == null ? end : start + Math.round((cursor * seconds) / step) * step;
  return (
    <>
      <section className="panel">
        <div className="grid grid-cols-4 border-b border-slate-200">
          {metrics.map((m) => (
            <button
              key={m.id}
              className="metric"
              aria-pressed={metric.id === m.id}
              onClick={() => select("metric", m.id)}
            >
              <m.icon size={19} />
              {m.label}
            </button>
          ))}
        </div>
        <div className="p-4 sm:p-6">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div>
              <h2>
                {metric.label} {percent ? "usage" : "average"}
              </h2>
              <p>{metric.detail}</p>
            </div>
            <div className="flex flex-wrap gap-x-4 gap-y-1">
              {hosts.map((name, i) => (
                <button
                  key={name}
                  className="legend"
                  aria-pressed={selected === name}
                  onClick={() => select("host", selected === name ? "" : name)}
                  style={{ opacity: selected && selected !== name ? 0.5 : 1 }}
                >
                  <i style={{ background: colors[i % colors.length] }} />
                  {name}
                </button>
              ))}
            </div>
          </div>
          <div
            className="plot"
            onPointerLeave={() => setCursor(undefined)}
            onPointerMove={(e) => {
              const box = e.currentTarget.getBoundingClientRect();
              setCursor(Math.max(0, Math.min(1, (e.clientX - box.left) / box.width)));
            }}
          >
            {[0, 1, 2, 3, 4].map((i) => (
              <div className="gridline" key={i} style={{ top: i * 25 + "%" }}>
                <span>
                  {(high * (4 - i)) / 4}
                  {suffix}
                </span>
              </div>
            ))}
            <svg
              viewBox="0 0 1000 200"
              preserveAspectRatio="none"
              role="img"
              aria-label={metric.label + " history by host"}
            >
              {lines.map(({ name, points }) => {
                let previous = 0;
                const d = points
                  .map(([t, v]) => {
                    if (v == null) return "";
                    const command = t - previous > step ? "M" : "L";
                    previous = t;
                    return (
                      command +
                      ((t - start) * 1000) / seconds +
                      " " +
                      (200 - (v * 200) / high)
                    );
                  })
                  .join(" ");
                return (
                  <path
                    key={name}
                    d={d}
                    stroke={colors[hosts.indexOf(name) % colors.length]}
                    fill="none"
                    strokeWidth="2.5"
                    strokeLinejoin="round"
                    strokeLinecap="round"
                    vectorEffect="non-scaling-stroke"
                  />
                );
              })}
            </svg>
            {!lines.length && (
              <div className="absolute inset-0 grid place-items-center">
                No samples for this period
              </div>
            )}
            {cursor != null && (
              <div
                className="marker"
                style={{ left: ((time - start) / seconds) * 100 + "%" }}
              >
                <div style={cursor > 0.5 ? { right: 6 } : { left: 6 }}>
                  {new Date(time * 1000).toLocaleString()}
                  {lines.map((s) => (
                    <div key={s.name}>
                      {s.name}{" "}
                      <b>{format(s.points.find((p) => p[0] === time)?.[1], suffix)}</b>
                    </div>
                  ))}
                </div>
              </div>
            )}
            <div className="ticks">
              {[0, 1, 2, 3, 4].map((i) => (
                <span key={i}>{clock(start + (i * seconds) / 4, seconds > 86400)}</span>
              ))}
            </div>
          </div>
        </div>
      </section>
      <section className="panel">
        <h2 className="flex gap-2 items-center px-5 py-4">
          <Server size={20} />
          Hosts <small>{hosts.length}</small>
        </h2>
        <div className="overflow-auto">
          <table>
            <thead>
              <tr>
                <th>Host</th>
                <th>Cores</th>
                {metrics.map((m) => (
                  <th key={m.id}>{m.label}</th>
                ))}
              </tr>
            </thead>
            <tbody>
              {hosts.map((name, i) => (
                <tr key={name}>
                  <td>
                    <button
                      className="legend"
                      onClick={() => select("host", selected === name ? "" : name)}
                      aria-pressed={name === selected}
                    >
                      <i style={{ background: colors[i % colors.length] }} />
                      {name}
                    </button>
                  </td>
                  <td>{current(data, "cores", name) ?? "—"}</td>
                  {metrics.map((m) => {
                    const v = current(data, m.id, name);
                    return (
                      <td key={m.id}>
                        {m.id === "load" ? (
                          format(v, "", 2)
                        ) : (
                          <div className="meter">
                            {v != null && (
                              <span>
                                <b
                                  style={{
                                    width: v + "%",
                                    background:
                                      v >= 90
                                        ? "#e84758"
                                        : v >= 75
                                          ? "#efa730"
                                          : "#12b789",
                                  }}
                                />
                              </span>
                            )}
                            {format(v, "%")}
                          </div>
                        )}
                      </td>
                    );
                  })}
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>
    </>
  );
}
function Details({ data }: { data: Snapshot | EventRow[] }) {
  const [filter, setFilter] = useState("");
  const [sort, setSort] = useState("cpu");
  const events = Array.isArray(data);
  const matches = (s: string) => s.toLowerCase().includes(filter.toLowerCase());
  const items = events
    ? data.filter((row) => matches(Object.values(row).join(" ")))
    : names(data)
        .filter(matches)
        .sort(
          (a, b) => (current(data, sort, b) ?? -1) - (current(data, sort, a) ?? -1),
        );
  return (
    <section className="panel">
      <div className="flex flex-wrap gap-3 items-center justify-between p-5">
        <h2>{events ? "Latest 100 events" : "Running containers by pod"}</h2>
        <input
          type="search"
          aria-label="Filter results"
          placeholder="Filter results…"
          value={filter}
          onChange={(e) => setFilter(e.target.value)}
        />
      </div>
      {!items.length ? (
        <p className="p-5">No matching results</p>
      ) : events ? (
        items.map((item, i) => {
          const row = item as EventRow;
          return (
            <article key={i}>
              <div className="flex flex-wrap gap-x-3">
                <strong
                  className={
                    row.type === "Warning" ? "text-red-700" : "text-emerald-700"
                  }
                >
                  {row.reason}
                </strong>
                <b>
                  {row.namespace} / {row.kind} / {row.name}
                </b>
                <time className="ml-auto">{new Date(row.time).toLocaleString()}</time>
              </div>
              <p>{row.msg}</p>
            </article>
          );
        })
      ) : (
        <div className="overflow-auto">
          <table>
            <thead>
              <tr>
                <th>Namespace / pod</th>
                {["cpu", "memory"].map((id) => (
                  <th key={id}>
                    <button onClick={() => setSort(id)}>
                      {id === "cpu" ? "CPU (cores)" : "Memory (MiB)"}{" "}
                      {sort === id ? "↓" : ""}
                    </button>
                  </th>
                ))}
              </tr>
            </thead>
            <tbody>
              {items.map((item) => {
                const name = String(item);
                return (
                  <tr key={name}>
                    <td>{name}</td>
                    <td>{format(current(data, "cpu", name), "", 3)}</td>
                    <td>{format(current(data, "memory", name))}</td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      )}
    </section>
  );
}
function App() {
  const { pathname } = useLocation();
  const route = routes.find((r) => r.url === pathname) ?? routes[0];
  const [params, setParams] = useSearchParams();
  const range = ranges.find((r) => r === params.get("range")) ?? "1h";
  const api =
    pathname === "/pods"
      ? "/api/pods"
      : "/api" + (pathname === "/events" ? "/events" : "/hosts") + "?range=" + range;
  const { data, isFetching, isError, refetch, dataUpdatedAt } = useQuery<
    Snapshot | EventRow[]
  >({
    queryKey: [api],
    queryFn: async ({ signal }) => {
      const res = await fetch(api, { signal });
      if (!res.ok) throw Error();
      return res.json();
    },
    refetchInterval: 30000,
    retry: 1,
  });
  return (
    <>
      <header>
        <nav>
          <div className="brand">
            <span className="ball" />
            Hoenn
          </div>
          {routes.map((r) => (
            <NavLink key={r.url} to={r.url + "?range=" + range}>
              <r.icon size={18} />
              {r.label}
            </NavLink>
          ))}
          <div className="ml-auto flex items-center gap-3">
            <strong className={isError ? "text-red-700" : "text-emerald-700"}>
              ● {isError ? "Offline" : data ? "Live" : "Connecting"}
            </strong>
            <Button
              variant="outline"
              size="icon-sm"
              aria-label="Refresh"
              disabled={isFetching}
              onClick={() => refetch()}
            >
              <RefreshCw className={isFetching ? "motion-safe:animate-spin" : ""} />
            </Button>
          </div>
        </nav>
      </header>
      <main>
        <div className="coast">
          <div>
            <h1>{route.title}</h1>
            <p>Hoenn region</p>
          </div>
        </div>
        <div className="flex flex-wrap items-center gap-3 justify-between">
          <div className="flex items-center gap-2 text-sm font-bold text-slate-600">
            <Clock3 size={16} />
            {dataUpdatedAt
              ? "Updated " + new Date(dataUpdatedAt).toLocaleTimeString()
              : "Waiting for data"}{" "}
            · 30s refresh
          </div>
          {pathname !== "/pods" && (
            <div className="ranges">
              {ranges.map((r) => (
                <Button
                  key={r}
                  size="sm"
                  variant="ghost"
                  aria-pressed={range === r}
                  onClick={() => setParams({ ...Object.fromEntries(params), range: r })}
                >
                  {r}
                </Button>
              ))}
            </div>
          )}
        </div>
        {isError && (
          <div role="alert" className="panel p-5">
            Couldn’t refresh {pathname === "/events" ? "Loki" : "Prometheus"}.{" "}
            {data && "Showing the previous response."} Retrying automatically.
          </div>
        )}
        {!data && !isError && (
          <div className="panel p-10 text-center">
            Loading {route.label.toLowerCase()}…
          </div>
        )}
        {data &&
          (pathname === "/" && !Array.isArray(data) ? (
            <History data={data} />
          ) : (
            <Details key={pathname} data={data} />
          ))}
      </main>
    </>
  );
}
const client = new QueryClient();
createRoot(document.getElementById("root")!).render(
  <QueryClientProvider client={client}>
    <BrowserRouter>
      <App />
    </BrowserRouter>
  </QueryClientProvider>,
);
