#!/bin/bash
# Re-exports the game and publishes it to GitHub Pages.
set -euo pipefail
cd "$(dirname "$0")"
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
mkdir -p build/web
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --export-release Web build/web/index.html
SITE="$(mktemp -d)"
cp build/web/* "$SITE"
# Name the game file after its contents, so browsers never reuse an old saved copy.
# The last few versions stay online for pages that were loaded just before an update.
PACK="index-$(shasum build/web/index.pck | cut -c1-10).pck"
mkdir -p build/packs
cp build/web/index.pck "build/packs/$PACK"
touch "build/packs/$PACK"
ls -t build/packs/index-*.pck | head -n 4 | while IFS= read -r f; do cp "$f" "$SITE"; done
python3 - "$SITE/index.html" "$PACK" <<'PY'
import sys
path, pack = sys.argv[1:]
html = open(path, encoding="utf-8").read()
for old, new in [
    ('"executable":"index"', '"executable":"index","mainPack":"%s"' % pack),
    ('"index.pck":', '"%s":' % pack),
]:
    if html.count(old) != 1:
        sys.exit("Could not find %s in index.html" % old)
    html = html.replace(old, new)
open(path, "w", encoding="utf-8").write(html)
PY
touch "$SITE/.nojekyll"
REMOTE="$(git remote get-url origin)"
cd "$SITE"
git init -q -b gh-pages
git add -A
git commit -qm "Publish web build"
git push -qf "$REMOTE" gh-pages
echo "Published."
