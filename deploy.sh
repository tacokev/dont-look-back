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
touch "$SITE/.nojekyll"
REMOTE="$(git remote get-url origin)"
cd "$SITE"
git init -q -b gh-pages
git add -A
git commit -qm "Publish web build"
git push -qf "$REMOTE" gh-pages
echo "Published."
