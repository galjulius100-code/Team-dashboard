#!/bin/bash
# Rebuild index.html from src/dashboard.html.enc + saved edits, and push only if the content changed.
# Usage (from the repo root): PW='<site password>' bash build/sync.sh texts.json notes.json [export.json]
set -e
cd "$(dirname "$0")/.."
[ -n "$PW" ] || { echo "PW is not set"; exit 1; }
TMP=$(mktemp -d)
openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 -pass env:PW -in src/dashboard.html.enc -out "$TMP/dashboard.html"
python3 build/build_site.py "$TMP/dashboard.html" "$1" "$2" "$TMP/plain.html" ${3:+"$3"}
NEW=$(sha256sum "$TMP/plain.html" | cut -d' ' -f1)
if [ -f build/last.sha ] && [ "$(cat build/last.sha)" = "$NEW" ]; then echo "NO_CHANGES"; rm -rf "$TMP"; exit 0; fi
( cd "$TMP" && npm init -y >/dev/null 2>&1 && npm install --silent staticrypt@3 >/dev/null 2>&1 && \
  npx staticrypt plain.html -p "$PW" -d enc --short --remember 30 \
  --template-title "לוח מצב פרויקטים" --template-instructions "הדף מוגן בסיסמה. הזן את הסיסמה שקיבלת כדי לצפות." \
  --template-button "כניסה" --template-placeholder "סיסמה" --template-error "הסיסמה שגויה, נסה שוב." --template-remember "לזכור אותי במחשב הזה" \
  --template-color-primary "#0e7490" --template-color-secondary "#eef2f6" >/dev/null )
cp "$TMP/enc/plain.html" index.html
echo "$NEW" > build/last.sha
rm -rf "$TMP"
git add index.html build/last.sha
git -c user.name="Gal Juliusburger" -c user.email="galjulius100-code@users.noreply.github.com" commit -q -m "Sync site with dashboard edits

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
git -c push.negotiate=true push origin main 2>&1 | tail -1
echo "PUSHED"
