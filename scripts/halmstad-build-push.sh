#!/usr/bin/env bash
# Halmstad: build the deploy image and push it as both
#   ghcr.io/jacobwod/hajk:halmstad          (latest, what production pulls)
#   ghcr.io/jacobwod/hajk:halmstad-<commit> (kept, for rollbacks)
# Refuses to build unless the checkout is exactly what's pushed to the fork.
set -euo pipefail

IMAGE=ghcr.io/jacobwod/hajk
cd "$(dirname "$0")/.."

fail() { echo "✗ $*" >&2; exit 1; }

[ "$(git rev-parse --abbrev-ref HEAD)" = "hstd-main" ] || fail "Not on hstd-main."

# Modified or untracked files would end up in the image.
[ -z "$(git status --porcelain)" ] || { git status --short; fail "Uncommitted changes."; }

# So would ignored ones (e.g. local maps in apps/backend/App_Data, or
# apps/client/.env.local), except what .dockerignore already excludes.
ignored=$(git status --porcelain --ignored=matching | sed -n 's/^!! //p' \
  | grep -vE '(^|/)(node_modules|build|dist)/$|(^|/)\.DS_Store$' || true)
[ -z "$ignored" ] || { echo "$ignored"; fail "Ignored local files would be copied into the image. Remove them first."; }

git fetch -q origin
[ "$(git rev-parse HEAD)" = "$(git rev-parse origin/hstd-main)" ] \
  || fail "HEAD differs from origin/hstd-main. Pull or push first."

SHA=$(git rev-parse --short HEAD)
echo "→ Building $IMAGE:halmstad and $IMAGE:halmstad-$SHA"
docker buildx build --platform linux/amd64 --push \
  --tag "$IMAGE:halmstad" \
  --tag "$IMAGE:halmstad-$SHA" \
  .
echo "✓ Pushed $IMAGE:halmstad-$SHA"
