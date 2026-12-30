# Mercure hub v1.1.10 (official dunglas/mercure image, digest-pinned).
# Digest-only FROM (no tag) so both the Dockerfile builder and Railpack
# detect and build this repo on first deploy and on redeploys.
FROM dunglas/mercure@sha256:a23048514eaefd8c4f3e89850c2bbcf6b5866cd678f393d15e5c322024fb3914

LABEL org.opencontainers.image.source="https://github.com/INAPP-Mobile/mercure"

# Railway mounts persistent volumes root-owned; the hub runs as root so the
# BoltDB history file on /data is always writable. The upstream image is a
# Caddy build with the Mercure module and already runs as root.
USER root

# Baked defaults so the one-click deploy form stays zero-field. The template
# overrides the JWT keys with generated secrets and pins the issuer/audience
# to the service's Railway domain; these localhost values only apply to a
# bare `docker run` of this repo.
ENV PORT=8080 \
    MERCURE_PUBLISHER_JWT_ALG=HS256 \
    MERCURE_SUBSCRIBER_JWT_ALG=HS256 \
    MERCURE_TRUSTED_ISSUERS=https://localhost \
    MERCURE_RESOURCE_IDENTIFIER=https://localhost/.well-known/mercure \
    MERCURE_CORS_ORIGINS=* \
    XDG_DATA_HOME=/data \
    XDG_CONFIG_HOME=/data/config

# Custom Caddyfile: binds Railway's injected $PORT (never a hardcoded public
# port), disables automatic HTTPS (Railway terminates TLS at its edge),
# stores BoltDB history on the /data volume, enables the production-safe
# debugger UI and the subscription API, and adds an unauthenticated
# /healthz for Railway's healthcheck. Anonymous subscribing stays off.
COPY Caddyfile /etc/caddy/Caddyfile
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 8080

# Entrypoint derives iss/aud from the live Railway domain if the configured
# values resolved empty or still hold the localhost defaults, then execs.
ENTRYPOINT ["/entrypoint.sh"]
CMD ["caddy", "run", "--config", "/etc/caddy/Caddyfile", "--adapter", "caddyfile"]
