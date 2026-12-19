#!/usr/bin/env bash
# Extracts strings, updates po/*.po and compiles them into the package. Needs gettext.
set -euo pipefail
cd "$(dirname "$0")/.."

DOMAIN="plasma_applet_hu.procoder.claudeusage"
POT="po/$DOMAIN.pot"

COMMON=(--from-code=UTF-8 --package-name=claude-usage-plasmoid --add-location=file)
xgettext "${COMMON[@]}" -L JavaScript --kde -ki18n:1 -ki18nc:1c,2 \
    -o "$POT" package/contents/ui/*.qml package/contents/config/*.qml
xgettext "${COMMON[@]}" -L Python -j -o "$POT" package/contents/code/*.py
sed -i 's/charset=CHARSET/charset=UTF-8/' "$POT"

for po in po/*.po; do
    lang="$(basename "$po" .po)"
    out="package/contents/locale/$lang/LC_MESSAGES"
    msgmerge --quiet --update --backup=none "$po" "$POT"
    mkdir -p "$out"
    msgfmt --check --statistics -o "$out/$DOMAIN.mo" "$po"
done
