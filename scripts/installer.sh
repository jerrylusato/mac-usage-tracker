#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
PYTHON=.build/dmg-tools/bin/python
if [ ! -x "$PYTHON" ]; then
  python3 -m venv .build/dmg-tools
fi
"$PYTHON" -m pip install --quiet --disable-pip-version-check --require-hashes \
  --only-binary=:all: -r scripts/dmg-requirements.txt
exec "$PYTHON" scripts/installer.py "$@"
