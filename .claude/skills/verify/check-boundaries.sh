#!/usr/bin/env bash
# Checks the layer rules in CLAUDE.md that can be found by searching imports.
# Exits 1 if any is broken. Folders that do not exist yet are skipped.
cd "$(dirname "$0")/../../.." || exit 2
failed=0

# check <message> <pattern> <path>...   Test files are ignored.
check() {
  local message=$1 pattern=$2 path hits
  shift 2
  local paths=()
  for path in "$@"; do [ -e "$path" ] && paths+=("$path"); done
  [ ${#paths[@]} -eq 0 ] && return
  hits=$(grep -rnE --include='*.ts' --include='*.tsx' --exclude='*.test.ts' --exclude='*.test.tsx' \
    --exclude-dir=__tests__ -e "$pattern" "${paths[@]}")
  if [ -n "$hits" ]; then
    printf 'FAIL  %s\n%s\n\n' "$message" "$hits"
    failed=1
  fi
}

# from <modules>: matches `from 'x'`, `import 'x'` and `import('x')`, for x or x/...
from() { printf "(from|import)[[:space:]]*\\(?[[:space:]]*['\"](%s)(/[^'\"]*)?['\"]" "$1"; }

check "domain/ imports a framework or another layer" \
  "$(from 'react|react-dom|next|axios|awilix|zod|@tanstack|@/(data|di|presentation|app|components|lib)')" domain
check "data/ imports React, presentation/, app/ or di/" \
  "$(from 'react|react-dom|next|@tanstack|@/(presentation|app|di|components)')" data
check "controllers import data/, di/, screens or framework hooks" \
  "$(from '@tanstack/react-query|next/navigation|react-i18next|@/(data|di|app|components)|@/presentation/(screens|components|contexts)')" \
  presentation/controllers
check "screens import domain/ or data/" "$(from '@/(domain|data)')" presentation/screens
check "app/ imports domain/, data/ or di/" "$(from '@/(domain|data|di)')" app
check "Axios is used outside data/http/" "$(from 'axios')" \
  app components di domain lib presentation data/repositories data/mappers data/dto data/storage data/mocks
check "process.env is read outside data/config.ts" 'process\.env' \
  app components di domain lib presentation data/http data/repositories data/mappers data/dto data/storage data/mocks
check "container.resolve is used outside page shells" 'container\.resolve' \
  app components data domain lib presentation/controllers presentation/components presentation/contexts presentation/utils

[ $failed -eq 0 ] && echo "Layer boundaries: OK"
exit $failed
