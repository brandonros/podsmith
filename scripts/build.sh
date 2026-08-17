#!/usr/bin/env bash
# Sync this folder into the dev pod, then build it there.
set -euo pipefail

NS=podsmith
POD=podsmith-0
DEST=/workspaces/podsmith

# macOS tar writes ._AppleDouble sidecars that the C# compiler then tries to
# compile. --no-xattrs is not enough on its own; this is the flag that works.
export COPYFILE_DISABLE=1

tar -cf - \
    --exclude .git --exclude bin --exclude obj --exclude charts . \
  | kubectl -n "$NS" exec -i -c podsmith "$POD" -- tar -xf - -C "$DEST"

# Rewrite pod paths to local ones so $msCompile makes errors clickable.
kubectl -n "$NS" exec -c podsmith "$POD" -- \
    dotnet build "$DEST/Podsmith.Api.csproj" \
  | sed "s#$DEST/#$PWD/#g"
