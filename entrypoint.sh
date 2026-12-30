#!/bin/sh
# Derive the token issuer/audience from the live Railway domain when the
# configured values are unset, bare, or still the localhost defaults. A
# template-expression URL can resolve before a domain exists
# (https://${{RAILWAY_PUBLIC_DOMAIN}} -> bare "https://"), which would make
# every token fail validation; the injected RAILWAY_PUBLIC_DOMAIN is the
# ground truth at boot. Explicit non-default values are left untouched.
set -eu

if [ -n "${RAILWAY_PUBLIC_DOMAIN:-}" ]; then
	case "${MERCURE_TRUSTED_ISSUERS:-}" in
		"" | "https://" | "https://localhost")
			MERCURE_TRUSTED_ISSUERS="https://${RAILWAY_PUBLIC_DOMAIN}"
			export MERCURE_TRUSTED_ISSUERS
			;;
	esac
	case "${MERCURE_RESOURCE_IDENTIFIER:-}" in
		"" | "https://" | "https://localhost/.well-known/mercure")
			MERCURE_RESOURCE_IDENTIFIER="https://${RAILWAY_PUBLIC_DOMAIN}/.well-known/mercure"
			export MERCURE_RESOURCE_IDENTIFIER
			;;
	esac
fi

mkdir -p /data
exec "$@"
