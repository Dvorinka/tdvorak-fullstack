# Observability - Rustrak + Maple

Split by question, never by app. Send errors to **Rustrak** or traces/metrics to **Maple**, not both unless a distributed system genuinely needs trace waterfalls plus user-facing error grouping.

## When to use which

| Question | Tool | Floor / SDK |
|---|---|---|
| What broke, how often, in which release, who gets paged? | **Rustrak** (Sentry-compatible) | Go: `sentry-go` (`sentrygin` / `sentryhttp`); React: `@sentry/react` |
| Where did this request go, which hop was slow? | **Maple** (OTLP/HTTP traces, logs, metrics) | `otelgin` / `otelpgx` over OTLP HTTP/protobuf |
| Web traffic / product analytics | **Rybbit** | Single script snippet; never SaaS error trackers for analytics |
| Host uptime / container stats | **Beszel** | Lightweight agent; do not add a second uptime tool |

## Rules

- **No SaaS Sentry DSNs.** Self-hosted Rustrak speaks the Sentry envelope protocol, so an existing Sentry SDK only swaps the DSN.
- **No gRPC to Maple.** Maple ingests OTLP over HTTP (`http/protobuf`), not gRPC (`:4317`). Override framework defaults (Java/.NET/Python) that default to gRPC.
- **Always send the Maple ingest key.** Self-hosted deployments enforcing ingest auth return `401` on `POST /v1/traces` without `Authorization`:
  ```bash
  OTEL_EXPORTER_OTLP_ENDPOINT=<maple-url>
  OTEL_EXPORTER_OTLP_PROTOCOL=http/protobuf
  OTEL_EXPORTER_OTLP_HEADERS=Authorization=Bearer%20<MAPLE_INGEST_KEY>
  OTEL_SERVICE_NAME=<service>
  ```
- **Distributed services only for OTel.** Standard `slog`/`zap` + Rustrak is the floor for single-service apps. Adopt Maple OTel only when tracing across services (runner -> API -> DB, ingress -> node -> storage).
- **MCP triage (Rustrak):** Agents can read/triage live errors via the Rustrak HTTP MCP endpoint (`/mcp`) with a bearer token configured via `${file:...}` or env vars in the harness MCP config. Never commit tokens or embed private DSNs in public/forked client bundles.
