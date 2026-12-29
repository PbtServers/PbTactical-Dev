#!/usr/bin/env bash
set -euo pipefail
sha256sum --strict -c assets.sha256
diff -u <(awk '{print $2}' assets.sha256 | grep '^art/' | LC_ALL=C sort) \
        <(find art -type f ! -name '*.import' ! -name '*.uid' | LC_ALL=C sort)
if find art -type l | grep -q .; then echo 'Revisar enlaces simbólicos en art/' >&2; exit 1; fi
echo 'Inventario de arte verificado'
