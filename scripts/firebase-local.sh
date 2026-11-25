#!/usr/bin/env bash
set -euo pipefail
GARAGE_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$GARAGE_ROOT"
for GARAGE_NODE in "$GARAGE_ROOT"/.local-tools/node-*/bin; do
  if [[ -x "$GARAGE_NODE/node" ]]; then
    export PATH="$GARAGE_NODE:$PATH"
    break
  fi
done
for GARAGE_JAVA in "$GARAGE_ROOT"/.local-tools/jdk-*/Contents/Home; do
  if [[ -x "$GARAGE_JAVA/bin/java" ]]; then
    export JAVA_HOME="$GARAGE_JAVA"
    export PATH="$GARAGE_JAVA/bin:$PATH"
    break
  fi
done
export FIREBASE_EMULATORS_PATH="$GARAGE_ROOT/.local-tools/emulators"
export XDG_CONFIG_HOME="$GARAGE_ROOT/.local-tools/config"
export FIREBASE_CLI_DISABLE_UPDATE_CHECK=true
GARAGE_CLI="$GARAGE_ROOT/.local-tools/firebase/node_modules/.bin/firebase"
if [[ ! -x "$GARAGE_CLI" ]]; then
  GARAGE_CLI="$(command -v firebase || true)"
fi
if [[ -z "$GARAGE_CLI" ]] || ! command -v node >/dev/null; then
  echo 'Node.js dan Firebase CLI belum tersedia. Lihat README.md.' >&2
  exit 1
fi
if ! java -version >/dev/null 2>&1; then
  echo 'Java 21 atau lebih baru diperlukan untuk emulator Firestore.' >&2
  exit 1
fi
if [[ "${1:-start}" == 'exec' ]]; then
  shift
  exec "$GARAGE_CLI" emulators:exec --only auth,firestore --project demo-autogarage "$@"
fi
set -- emulators:start --only auth,firestore --project demo-autogarage
GARAGE_IMPORT_DIR="${GARAGE_EMULATOR_IMPORT:-.emulator-data}"
if [[ -f "$GARAGE_IMPORT_DIR/firebase-export-metadata.json" ]]; then
  set -- "$@" --import "$GARAGE_IMPORT_DIR"
fi
exec "$GARAGE_CLI" "$@" --export-on-exit .emulator-data
