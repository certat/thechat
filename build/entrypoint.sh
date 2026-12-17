#!/usr/bin/env bash
# Recreates the layout of nixpkgs' services.mattermost: store symlinks plus writable config/logs/data.
set -euo pipefail

PKG="${THECHAT_PACKAGE:-/opt/thechat}"
DATA_DIR="${THECHAT_DATA_DIR:-/var/lib/thechat}"
CONFIG="$DATA_DIR/config/config.json"

if [ ! -x "$PKG/bin/mattermost" ]; then
    echo "entrypoint: no TheChat build at $PKG" >&2
    echo "entrypoint: build it with 'nix build .#thechat' or check the volume mount" >&2
    exit 1
fi

echo "entrypoint: using package $(readlink -f "$PKG")"

mkdir -p \
    "$DATA_DIR/config" \
    "$DATA_DIR/logs" \
    "$DATA_DIR/data" \
    "$DATA_DIR/plugins" \
    "$DATA_DIR/data/plugins" \
    "$DATA_DIR/data/.plugins/client"

# The server reinstalls plugins from the file store on each start, and the volume hides image content.
for p in "$PKG"/share/thechat/plugins/*.tar.gz; do
    [ -e "$p" ] || continue
    echo "entrypoint: installing plugin ${p##*/}"
    install -m 0644 "$p" "$DATA_DIR/data/plugins/"
done

for d in bin fonts i18n templates client; do
    ln -sfn "$PKG/$d" "$DATA_DIR/$d"
done

if [ ! -f "$CONFIG" ]; then
    echo "entrypoint: seeding config from package default"
    cp "$PKG/config/config.json" "$CONFIG"
    chmod u+w "$CONFIG"
    echo "entrypoint: package default SiteName = $(jq -r .TeamSettings.SiteName "$CONFIG")"
fi

# The server exits instead of retrying when the DB is briefly unreachable.
: "${THECHAT_DB_HOST:=postgres}"
: "${THECHAT_DB_PORT:=5432}"

echo -n "entrypoint: waiting for postgres at $THECHAT_DB_HOST:$THECHAT_DB_PORT"
for _ in $(seq 1 60); do
    if (exec 3<>"/dev/tcp/$THECHAT_DB_HOST/$THECHAT_DB_PORT") 2>/dev/null; then
        exec 3>&-
        echo " up"
        break
    fi
    echo -n "."
    sleep 1
done

cd "$DATA_DIR"
exec "$PKG/bin/mattermost" --config "$CONFIG"
