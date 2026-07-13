#!/usr/bin/env bash
# Nexus OS — uninstaller
# Usage: curl -fsSL https://nexus-os.dev/uninstall.sh | bash

set -euo pipefail

NEXUS_HOME="${NEXUS_HOME:-$HOME/.nexus-os}"

if [ ! -d "$NEXUS_HOME" ]; then
    echo "Nexus OS is not installed at $NEXUS_HOME. Nothing to do."
    exit 0
fi

echo "→ Stopping containers…"
docker compose -f "$NEXUS_HOME/docker-compose.yml" down --volumes --remove-orphans || true

read -rp "Delete $NEXUS_HOME (contains your Console data and all deployed instances)? [y/N] " ans
case "$ans" in
    y|Y|yes|YES)
        rm -rf "$NEXUS_HOME"
        echo "✓ Removed $NEXUS_HOME"
        ;;
    *)
        echo "Kept $NEXUS_HOME. Containers stopped."
        ;;
esac
