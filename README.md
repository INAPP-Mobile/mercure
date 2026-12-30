# Mercure

[![Deploy on Railway](https://railway.app/button.svg)](https://railway.com/deploy/mercure-1?utm_campaign=mercure)

![Mercure hub: app server publishes, browsers and phones subscribe over SSE](assets/mercure-hub.png)

Mercure real-time hub on Railway — publish updates from your app server, push them to browsers and phones over Server-Sent Events, with JWT authorization, event replay, and a built-in debugger. Official `dunglas/mercure` v1.1.10 image, digest-pinned, BoltDB history on a persistent volume, publisher/subscriber keys generated at deploy. Zero-field form.

## Deploy and Host

One service, one volume. The wrapper binds Railway's injected `$PORT` with automatic HTTPS off (Railway terminates TLS at its edge), stores BoltDB history at `/data/mercure.db` so reconnecting subscribers replay missed updates via `Last-Event-ID`, and enables the production-safe debugger UI plus the subscription API. Anonymous subscribing is off: every publish and subscribe needs a token.

| Setting | Value |
|---|---|
| Runtime | Mercure v1.1.10 (official image, digest-pinned; Caddy + Mercure module) |
| Plan | Hobby or above; idles in tens of MB of RAM |
| Port | Railway-injected `$PORT` |
| Persistence | `/data` volume (BoltDB update history, last 10,000 events) |
| Healthcheck | `/healthz`, unauthenticated |

## Why Deploy

- **Real-time without a websocket stack** — plain HTTP POST to publish, Server-Sent Events to subscribe; works through proxies, reconnects and replays automatically.
- **Generated keys, zero-field form** — publisher and subscriber HS256 keys are generated per deploy; no shared default secret, nothing to invent.
- **Issuer and audience pinned for you** — tokens must carry `iss` = your hub URL and `aud` = your hub URL + `/.well-known/mercure`; the template wires both to your Railway domain so tokens validate behind Railway's proxy.
- **Debugger included** — `/.well-known/mercure/debug/` lets you test publish/subscribe with a token you mint; it mints nothing itself, so it is safe in production.
- **Pinned and reproducible** — digest-pinned upstream image; what you deploy today is what redeploys tomorrow.
- **Yours to keep** — AGPL-3.0 Mercure, your history in your own volume.

## Common Use Cases

- Live notifications, chat, and presence in a Symfony/Laravel/Rails/Django app without running a websocket server
- Live dashboards and feeds that update the moment server-side data changes
- Private per-user topics: mint each user a subscriber token scoped to their own topic namespace
- Replacing a hosted Pusher/Ably bill with one small always-on service

## Getting Started

Deploy, then read `MERCURE_PUBLISHER_JWT_KEY` and `MERCURE_SUBSCRIBER_JWT_KEY` from the mercure service Variables tab. Your app mints OAuth 2.0 JWT access tokens (header `typ: at+jwt`) signed HS256 with those keys:

- `iss` must be exactly your hub URL, e.g. `https://mercure-production-xxxx.up.railway.app` (the `MERCURE_TRUSTED_ISSUERS` value)
- `aud` must be exactly the hub endpoint, e.g. `https://mercure-production-xxxx.up.railway.app/.well-known/mercure` (the `MERCURE_RESOURCE_IDENTIFIER` value)
- `exp` is required; include `sub`, `client_id`, `iat`, `jti`
- `authorization_details` grants actions over topics, e.g. `[{"type":"https://mercure.rocks/authorization-detail","actions":["publish"],"topics":[{"match":"*"}]}]`

Publish an update (publisher token):

```bash
curl -X POST "https://<your-domain>/.well-known/mercure" \
  -H "Authorization: Bearer <publisher-token>" \
  --data-urlencode "topic=https://example.com/books/1" \
  --data-urlencode "data={\"title\":\"Dune\"}" \
  --data-urlencode "private=on"
```

Subscribe from a browser (subscriber token in the `__Secure-mercure_access_token` cookie for `EventSource`, or a Bearer header via `fetch`):

```js
const url = new URL("https://<your-domain>/.well-known/mercure");
url.searchParams.append("match", "https://example.com/books/1");
const es = new EventSource(url, { withCredentials: true });
es.onmessage = (e) => console.log(JSON.parse(e.data));
```

For cookie-based `EventSource` from another origin, set `MERCURE_CORS_ORIGINS` to your app's exact origin (the default `*` suits Bearer-token clients, not credentialed cookies). Test everything first in the debugger at `/.well-known/mercure/debug/`. Full docs: [mercure.rocks/docs](https://mercure.rocks/docs).

## Configuration

| Variable | Value | Notes |
|---|---|---|
| `MERCURE_PUBLISHER_JWT_KEY` | generated | HS256 key for publisher tokens; read from the Variables tab, sign in your app, never ship to browsers. |
| `MERCURE_SUBSCRIBER_JWT_KEY` | generated | HS256 key for subscriber tokens; read from the Variables tab, sign in your app. |
| `MERCURE_TRUSTED_ISSUERS` | `https://${{RAILWAY_PUBLIC_DOMAIN}}` | Exact `iss` claim tokens must carry; auto-pinned to your hub URL. |
| `MERCURE_RESOURCE_IDENTIFIER` | `https://${{RAILWAY_PUBLIC_DOMAIN}}/.well-known/mercure` | Exact `aud` claim tokens must carry; auto-pinned to your hub endpoint. |
| `MERCURE_CORS_ORIGINS` | `*` (baked) | Override with your app's exact origin for credentialed browser `EventSource`. |
| `MERCURE_PUBLISHER_JWT_ALG` / `MERCURE_SUBSCRIBER_JWT_ALG` | `HS256` (baked) | JWT algorithms for the two keys. |
| `PORT` | injected by Railway | The hub binds this port; do not set manually. |

Baked in the wrapper (not form fields): BoltDB history at `/data/mercure.db` (10,000-event retention), debugger UI, subscription API, anonymous subscribing off, automatic HTTPS off behind Railway's edge.

### Deployment Dependencies

- Hobby plan or above; the hub idles in tens of MB and scales with concurrent subscribers
- Keep the service at exactly one replica — BoltDB history is single-node (clustered transports are a Mercure Enterprise feature)
- Back up the `/data` volume to keep update history; the container filesystem outside `/data` is ephemeral
- Rotate either JWT key in the Variables tab and redeploy to revoke all tokens signed with it

## Source Repository

[https://github.com/INAPP-Mobile/mercure](https://github.com/INAPP-Mobile/mercure)

Upstream: [dunglas/mercure](https://github.com/dunglas/mercure) (AGPL-3.0). Diagram: Mercure hub publishing/subscribing over SSE, from the upstream Mercure specification.
