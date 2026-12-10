#!/bin/bash
# EduAll minibeast · option 2 (flow only) · installer for AnythingLLM Desktop (macOS).
# Double-click while AnythingLLM Desktop is open (or run: bash install_mac.command).
cd "$(dirname "$0")"; HERE="$(pwd)"
echo "== EduAll minibeast · option 2 (flow only) =="
STORAGE="${ANYTHINGLLM_STORAGE:-$HOME/Library/Application Support/anythingllm-desktop/storage}"
[ -d "$STORAGE" ] || { echo "AnythingLLM Desktop storage not found: $STORAGE"; read -r -p "Press Enter to close." _; exit 1; }
mkdir -p runs
DEST="$STORAGE/plugins/agent-skills"; mkdir -p "$DEST"
for d in agent-skills/*/; do d="${d%/}"
  name=$(basename "$d"); rm -rf "$DEST/$name"; cp -R "$d" "$DEST/$name"
  if [ -f "$DEST/$name/plugin.json" ]; then
    D="$HERE" perl -0pi -e 's/"default": ""/"default": "$ENV{D}"/; s/("DATA_DIR": \{)/$1 "value": "$ENV{D}",/' "$DEST/$name/plugin.json"
  fi
  echo "  installed skill: $name"
done
API="http://localhost:3001/api"
if [ "$(curl -s -o /dev/null -w '%{http_code}' "$API/ping")" != "200" ]; then
  echo "AnythingLLM is not running: open it and run this installer again."; read -r -p "Press Enter to close." _; exit 1; fi
for f in flows/*.json; do
  D="$HERE" perl -pe 's/__DATA_DIR__/$ENV{D}/g' "$f" > /tmp/eduall_flow.json
  NAME=$(grep -o '"name": "[^"]*"' /tmp/eduall_flow.json | head -1 | cut -d'"' -f4)
  UUID=$(grep -o '"uuid": "[^"]*"' /tmp/eduall_flow.json | head -1 | cut -d'"' -f4)
  printf '{"name": "%s", "uuid": "%s", "config": ' "$NAME" "$UUID" > /tmp/eduall_body.json; cat /tmp/eduall_flow.json >> /tmp/eduall_body.json; printf '}' >> /tmp/eduall_body.json
  curl -s -X POST "$API/agent-flows/save" -H "Content-Type: application/json" --data @/tmp/eduall_body.json | grep -q '"success":true' && echo "  saved agent flow: $NAME" || echo "  could not save $NAME (build it by hand: README.md)"
done
if curl -s "$API/workspaces" | grep -q '"slug":"minibeast-flow"'; then SLUG="minibeast-flow"; else
  SLUG=$(curl -s -X POST "$API/workspace/new" -H "Content-Type: application/json" -d '{"name":"minibeast-flow"}' | grep -o '"slug":"[^"]*"' | head -1 | cut -d'"' -f4); fi
curl -s -o /dev/null -X POST "$API/workspace/$SLUG/update" -H "Content-Type: application/json" --data @workspace_settings.json && echo "Workspace '$SLUG' configured."
echo ""; echo "Done. Open the '$SLUG' workspace in AnythingLLM and follow README.md."
read -r -p "Press Enter to close." _
