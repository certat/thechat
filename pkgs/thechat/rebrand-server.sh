#!/usr/bin/env bash
# Usage (CWD = Mattermost source root): rebrand-server.sh <brand-name>
# Copyright notices and SupportSettings/NativeappSettings links are left alone.
set -euo pipefail

BRAND_NAME="$1"

if [ ! -d server/i18n ]; then
    echo "rebrand-server.sh: expected CWD to be the repository root" >&2
    exit 1
fi

sed -i \
    "s|^\(\tTeamSettingsDefaultSiteName  *= \)\"Mattermost\"|\1\"${BRAND_NAME}\"|" \
    server/public/model/config.go

grep -q "TeamSettingsDefaultSiteName.*\"${BRAND_NAME}\"" server/public/model/config.go \
    || { echo "rebrand-server.sh: failed to set default site name" >&2; exit 1; }

# Strings naming the company stay whole: rewriting them would strip a notice or make a false claim.
for f in server/i18n/*.json; do
    [ -e "$f" ] || continue
    jq --arg brand "$BRAND_NAME" '
        def rebrand:
            if type == "string" and (test("Mattermost,? Inc") | not)
            then gsub("Mattermost"; $brand) else . end;
        map(.translation |= walk(rebrand))
    ' "$f" > "$f.rebranded"
    mv "$f.rebranded" "$f"
done

jq -e '.[] | select(.id == "api.templates.email_footer_v2") | .translation
        | test("Mattermost, Inc\\.")' server/i18n/en.json > /dev/null \
    || { echo "rebrand-server.sh: e-mail footer lost the Mattermost, Inc. notice" >&2; exit 1; }

sed -i \
    "s|<h1>Mattermost Compliance Export</h1>|<h1>${BRAND_NAME} Compliance Export</h1>|" \
    server/templates/globalrelay_compliance_export.html

echo "rebrand-server.sh: rebranded server as '${BRAND_NAME}'" >&2
