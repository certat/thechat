#!/usr/bin/env bash
# Creates the first admin and team via `mmctl --local` (no credentials needed), then smoke-tests the build.
set -uo pipefail

PKG="${THECHAT_PACKAGE:-/opt/thechat}"
DATA_DIR="${THECHAT_DATA_DIR:-/var/lib/thechat}"
SOCKET="${THECHAT_LOCAL_SOCKET:-$DATA_DIR/thechat_local.socket}"

# mmctl has no socket-path flag, only this env var; must match LocalModeSocketLocation.
export MMCTL_LOCAL_SOCKET_PATH="$SOCKET"

MMCTL="$PKG/bin/mmctl"

: "${ADMIN_EMAIL:=admin@thechat.test}"
: "${ADMIN_USERNAME:=admin}"
: "${ADMIN_PASSWORD:=TheChat-dev-1234!}"
: "${TEAM_NAME:=main}"
: "${TEAM_DISPLAY_NAME:=TheChat}"

echo "setup: waiting for the local socket at $SOCKET"
for _ in $(seq 1 60); do
    [ -S "$SOCKET" ] && break
    sleep 1
done

if [ ! -S "$SOCKET" ]; then
    echo "setup: local socket never appeared." >&2
    echo "setup: check MM_SERVICESETTINGS_ENABLELOCALMODE is true, that" >&2
    echo "setup: MM_SERVICESETTINGS_LOCALMODESOCKETLOCATION matches $SOCKET," >&2
    echo "setup: and see 'docker compose logs thechat'." >&2
    exit 1
fi

# Tolerates only explicit already-exists errors so reruns are safe but real failures surface.
run_idempotent() {
    local what="$1"
    shift
    local out rc
    out="$("$@" 2>&1)"
    rc=$?

    if [ "$rc" -eq 0 ]; then
        echo "setup: $what created"
        return 0
    fi

    if printf '%s' "$out" | grep -qiE 'already exists|already in use|already been taken|already a member'; then
        echo "setup: $what already exists, continuing"
        return 0
    fi

    echo "setup: $what FAILED (exit $rc):" >&2
    printf '%s\n' "$out" | sed 's/^/setup:   /' >&2
    return 1
}

fail=0

run_idempotent "admin $ADMIN_EMAIL" \
    "$MMCTL" --local user create \
    --email "$ADMIN_EMAIL" \
    --username "$ADMIN_USERNAME" \
    --password "$ADMIN_PASSWORD" \
    --system-admin \
    --email-verified || fail=1

run_idempotent "team $TEAM_NAME" \
    "$MMCTL" --local team create \
    --name "$TEAM_NAME" \
    --display-name "$TEAM_DISPLAY_NAME" \
    --private=false || fail=1

run_idempotent "team membership" \
    "$MMCTL" --local team users add "$TEAM_NAME" "$ADMIN_EMAIL" || fail=1

if [ "$fail" -ne 0 ]; then
    echo >&2
    echo "setup: provisioning failed -- not running verification" >&2
    exit 1
fi

echo
echo "setup: ---------- verifying the build ----------"

site_name="$("$MMCTL" --local config get TeamSettings.SiteName 2>&1 | tr -d '"[:space:]')"
if [ "$site_name" = "TheChat" ]; then
    echo "setup: [ok]   TeamSettings.SiteName is TheChat"
else
    echo "setup: [FAIL] TeamSettings.SiteName is '$site_name', expected TheChat"
    fail=1
fi

if grep -rql 'Mattermost, Inc\.' "$PKG/client" 2>/dev/null; then
    echo "setup: [ok]   Mattermost, Inc. copyright present in the built client"
else
    echo "setup: [FAIL] copyright notice missing from the built client"
    fail=1
fi

if grep -rql 'TheChat' "$PKG/client" 2>/dev/null; then
    echo "setup: [ok]   TheChat branding present in the built client"
else
    echo "setup: [FAIL] no TheChat branding in the built client"
    fail=1
fi

echo "setup: [info] $("$MMCTL" --local system version 2>&1 | tr '\n' ' ')"
echo "setup: -------------------------------------------"
echo

# The seat cap is not checked: mmctl cannot report it.

if [ "$fail" -ne 0 ]; then
    echo "setup: verification FAILED -- see above" >&2
    exit 1
fi

cat <<EOF
setup: done.

  TheChat   ${SITE_URL:-http://localhost:8065}
  MailHog   http://localhost:8025

  admin     $ADMIN_EMAIL
  password  $ADMIN_PASSWORD
  team      $TEAM_DISPLAY_NAME ($TEAM_NAME)

Try it: invite a user from the UI and watch the invitation arrive in MailHog.
EOF