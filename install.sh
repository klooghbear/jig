#!/usr/bin/env bash
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
claude_home="${CLAUDE_HOME:-$HOME/.claude}"
data="$claude_home/jig"
hooks="$claude_home/hooks/jig"

mkdir -p "$claude_home/skills" "$claude_home/agents" "$data" "$hooks"

for skill in "$repo"/skills/*/; do
  name="$(basename "$skill")"
  mkdir -p "$claude_home/skills/$name"
  cp -R "$skill". "$claude_home/skills/$name/"
  echo "skill     $name"
done

for agent in "$repo"/agents/*.md; do
  cp "$agent" "$claude_home/agents/"
  echo "subagent  $(basename "$agent" .md)"
done

for folder in standards workflow templates; do
  mkdir -p "$data/$folder"
  cp -R "$repo/$folder/". "$data/$folder/"
done

cp "$repo/retros/TEMPLATE.md" "$data/templates/retro.md"

cp "$repo"/hooks/*.sh "$hooks/"
chmod +x "$hooks"/*.sh
echo "hooks     $hooks"

version="$(git -C "$repo" describe --tags --always 2>/dev/null || echo "untagged")"
echo "$version" > "$data/VERSION"

echo
echo "Installed jig $version into $claude_home"

if ! command -v jq >/dev/null 2>&1; then
  echo
  echo "WARNING: jq is not installed. The hooks need it and will block until it is."
fi

echo
echo "Hooks are not active until they are registered. Merge the contents of"
echo "  $repo/hooks/settings-snippet.json"
echo "into $claude_home/settings.json. They only act in projects that have a .workflow/ folder."
