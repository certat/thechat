#!/usr/bin/env bash
# Usage (CWD = webapp/): rebrand-webapp.sh <brand-name> <brand-mark.svg> <brand-colour> <wordmark.tsx> <mark.tsx>
# footer.tsx and copyright strings must survive; see docs/COMPLIANCE.md.
set -euo pipefail

BRAND_NAME="$1"
BRAND_MARK="$2"
BRAND_COLOR="$3"
TPL_WORDMARK="$4"
TPL_MARK="$5"

if [ ! -d channels/src ]; then
    echo "rebrand-webapp.sh: expected CWD to be the webapp source root" >&2
    exit 1
fi

# Attribution, links to Mattermost's own site/docs, and the real Mattermost mobile apps.
PROTECTED_KEYS='[
  "about.copyright",
  "about.notice",
  "about.teamEditionLearn",
  "about.enterpriseEditionLearn",
  "about.planNameLearn",
  "admin.email.mhpnsHelp",
  "admin.email.mtpnsHelp",
  "admin.manage_tokens.userAccessTokensDescription"
]'

for f in channels/src/i18n/*.json; do
    [ -e "$f" ] || continue
    jq --arg brand "$BRAND_NAME" --argjson protected "$PROTECTED_KEYS" '
        with_entries(
          if (.key | IN($protected[])) or (.value | type == "string" and test("Mattermost,? Inc")) then
            .
          else
            .value |= (if type == "string" then gsub("Mattermost"; $brand) else . end)
          end
        )
    ' "$f" > "$f.rebranded"
    mv "$f.rebranded" "$f"
done

if ! jq -e '."about.copyright" | test("Mattermost, Inc\\.")' \
        channels/src/i18n/en.json > /dev/null; then
    echo "rebrand-webapp.sh: about.copyright lost the Mattermost, Inc. notice" >&2
    exit 1
fi

# Only the exact literal 'Mattermost': copyright strings read "Mattermost, Inc." and never match.
grep -rlZ --include='*.ts' --include='*.tsx' "'Mattermost'" channels/src \
    | xargs -0 --no-run-if-empty sed -i "s/'Mattermost'/'${BRAND_NAME}'/g"

sed -i \
    -e "s|<title>Mattermost</title>|<title>${BRAND_NAME}</title>|" \
    -e "s|\(name='application-name' content='\)Mattermost'|\1${BRAND_NAME}'|" \
    channels/src/root.html

extract_attr() {
    grep -o "$1=\"[^\"]*\"" "$BRAND_MARK" | head -1 | sed "s|^$1=\"||; s|\"\$||"
}

VIEWBOX="$(extract_attr viewBox)"
TRANSFORM="$(extract_attr transform)"
PATH_D="$(grep -o ' d="[^"]*"' "$BRAND_MARK" | head -1 | sed 's|^ d="||; s|"$||')"

for v in VIEWBOX TRANSFORM PATH_D; do
    if [ -z "${!v}" ]; then
        echo "rebrand-webapp.sh: could not extract $v from $BRAND_MARK" >&2
        exit 1
    fi
done

render_tsx() {
    sed -e "s|@VIEWBOX@|${VIEWBOX}|g" \
        -e "s|@TRANSFORM@|${TRANSFORM}|g" \
        -e "s|@PATH_D@|${PATH_D}|g" \
        -e "s|@BRAND_NAME@|${BRAND_NAME}|g" \
        "$1" > "$2"
}

render_tsx "$TPL_WORDMARK" \
    channels/src/components/common/svg_images_components/logo_dark_blue_svg.tsx
render_tsx "$TPL_MARK" \
    channels/src/components/widgets/icons/mattermost_logo.tsx

if grep -l '@[A-Z_]*@' \
        channels/src/components/common/svg_images_components/logo_dark_blue_svg.tsx \
        channels/src/components/widgets/icons/mattermost_logo.tsx 2>/dev/null; then
    echo "rebrand-webapp.sh: unsubstituted placeholder left in a logo component" >&2
    exit 1
fi

install -Dm444 "$BRAND_MARK" channels/src/images/logo.svg

# rsvg resolves currentColor to black, so bitmaps get the brand colour baked in.
colored="$(mktemp -t brand-mark-colored.XXXXXX.svg)"
trap 'rm -f "$colored"' EXIT
sed "s|currentColor|${BRAND_COLOR}|g" "$BRAND_MARK" > "$colored"

# Keeps the original pixel size, which e-mail templates and CSS hardcode; the mark is centred inside.
render_onto() {
    local target="$1" w="$2" h="$3" side left top
    side=$(( w < h ? w : h ))
    left=$(( (w - side) / 2 ))
    top=$(( (h - side) / 2 ))
    rsvg-convert \
        --page-width "$w" --page-height "$h" \
        --left "$left" --top "$top" \
        -w "$side" -h "$side" \
        -o "$target" "$colored"
}

render_onto channels/src/images/logo.png            465 91
render_onto channels/src/images/logoWhite.png       219 36
render_onto channels/src/images/logo-email.png      288 48
render_onto channels/src/images/logo_email_blue.png 264 44
render_onto channels/src/images/logo_email_dark.png 264 44
render_onto channels/src/images/logo_email_gray.png 132 22

for icon in channels/src/images/favicon/*.png; do
    [ -e "$icon" ] || continue
    size="${icon##*-}"
    size="${size%x*}"
    case "$size" in
        [0-9]*)
            rsvg-convert -w "$size" -h "$size" \
                -o "$icon" "$colored"
            ;;
    esac
done

echo "rebrand-webapp.sh: rebranded webapp as '${BRAND_NAME}'" >&2
