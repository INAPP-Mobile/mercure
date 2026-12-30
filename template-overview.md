# Deploy and Host Mercure on Railway

[![Deploy on Railway](https://railway.app/button.svg)](https://railway.com/deploy/mercure-1?utm_campaign=mercure)

![Mercure hub: app server publishes, browsers and phones subscribe over SSE](https://raw.githubusercontent.com/INAPP-Mobile/mercure/main/assets/mercure-hub.png)

Mercure real-time hub — publish updates from your app server, push them to browsers and phones over Server-Sent Events, with JWT authorization, event replay, and a built-in debugger. Official `dunglas/mercure` v1.1.10 image, digest-pinned, BoltDB history on a persistent volume, publisher/subscriber keys generated at deploy. Zero-field form.

What gets deployed:

- **mercure** — official Mercure v1.1.10 hub (Caddy + Mercure module), public domain, `/data` volume for BoltDB update history

## About Hosting

One service, one volume. The wrapper binds Railway's injected `$PORT` with automatic HTTPS off (Railway terminates TLS at its edge), stores BoltDB history at `/data/mercure.db` so reconnecting subscribers replay missed updates via `Last-Event-ID`, and enables the production-safe debugger UI plus the subscription API. Anonymous subscribing is off: every publish and subscribe needs a token signed with your generated keys, and the token issuer/audience are auto-pinned to your Railway domain so tokens validate behind Railway's proxy.

| Setting | Value |
|---|---|
| Runtime | Mercure v1.1.10 (official image, digest-pinned) |
| Plan | Hobby or above; idles in tens of MB of RAM |
| Port | Railway-injected `$PORT` |
| Persistence | `/data` volume (BoltDB history, last 10,000 events) |
| Healthcheck | `/healthz`, unauthenticated |

## Why Deploy Mercure on Railway?

- **Real-time without a websocket stack** — plain HTTP POST to publish, Server-Sent Events to subscribe; works through proxies, reconnects and replays automatically.
- **Generated keys, zero-field form** — publisher and subscriber HS256 keys are generated per deploy; no shared default secret published in an overview, nothing to invent.
- **Issuer and audience pinned for you** — `iss` = your hub URL, `aud` = your hub endpoint, wired to your Railway domain at deploy.
- **Debugger included** — `/.well-known/mercure/debug/` tests publish/subscribe with a token you mint; it mints nothing itself, so it is safe in production.
- **Pinned and reproducible** — digest-pinned upstream image; what you deploy today is what redeploys tomorrow.

## Common Use Cases

- Live notifications, chat, and presence without running a websocket server
- Live dashboards and feeds that update the moment server-side data changes
- Private per-user topics with subscriber tokens scoped to each user's namespace
- Replacing a hosted Pusher/Ably bill with one small always-on service

## Dependencies for Mercure

Mercure needs no external account, database, or API key — the single service and its volume are the whole deployment. After deploying, read `MERCURE_PUBLISHER_JWT_KEY` and `MERCURE_SUBSCRIBER_JWT_KEY` from the mercure service Variables tab and mint OAuth 2.0 JWT access tokens in your app (header `typ: at+jwt`, `iss` = your hub URL, `aud` = your hub endpoint, `exp` required, `authorization_details` granting publish/subscribe topics). Publish with a Bearer publisher token; subscribe with a Bearer subscriber token or the `__Secure-mercure_access_token` cookie for browser `EventSource`.

| Variable | Value | Notes |
|---|---|---|
| `MERCURE_PUBLISHER_JWT_KEY` | generated | HS256 key for publisher tokens; never ship to browsers. |
| `MERCURE_SUBSCRIBER_JWT_KEY` | generated | HS256 key for subscriber tokens. |
| `MERCURE_TRUSTED_ISSUERS` | `https://${{RAILWAY_PUBLIC_DOMAIN}}` | Exact `iss` claim; auto-pinned to your hub URL. |
| `MERCURE_RESOURCE_IDENTIFIER` | `https://${{RAILWAY_PUBLIC_DOMAIN}}/.well-known/mercure` | Exact `aud` claim; auto-pinned to your hub endpoint. |
| `MERCURE_CORS_ORIGINS` | `*` (baked) | Override with your app's exact origin for credentialed browser `EventSource`. |
| `PORT` | injected by Railway | Do not set manually. |

Baked in the wrapper (not form fields): BoltDB history on `/data`, debugger UI, subscription API, anonymous subscribing off.

### Deployment Dependencies

- Hobby plan or above; idles in tens of MB, scales with concurrent subscribers
- Exactly one replica — BoltDB history is single-node
- Back up the `/data` volume to keep update history
- Rotate either JWT key and redeploy to revoke its tokens
