#!/usr/bin/env bash
set -euo pipefail
[[ -f ./project.godot ]] || { echo "Ejecuta desde la raíz del proyecto"; exit 1; }
image=./build/tide/PbTactical-0.12.0-dev-x86_64.AppImage
# Older packages ship the same Godot 4.5.1 runtime. Always use local content.
for fallback in ./build/relay/PbTactical-0.11.0-dev-x86_64.AppImage ./build/frontline/PbTactical-0.10.0-dev-x86_64.AppImage ./build/stride/PbTactical-0.9.0-dev-x86_64.AppImage ./build/horizon/PbTactical-0.8.0-dev-x86_64.AppImage; do
  if [[ ! -f $image && -x $fallback ]]; then image=$fallback; fi
done
if [[ -f $image && -z ${GODOT:-} ]]; then
  if [[ ! -r /dev/fuse || ! -w /dev/fuse ]]; then export APPIMAGE_EXTRACT_AND_RUN=1; fi
  if [[ ${1:-} == --operacion ]]; then exec "$image" --local -- --operation; fi
  exec "$image" --local "$@"
fi
engine=${GODOT:-godot}
if ! command -v "$engine" >/dev/null; then
  echo 'Falta el AppImage en build/tide o Godot 4.5.1. Puedes indicar su ruta con GODOT.' >&2
  exit 1
fi
case "${1:-}" in
  --operacion) exec "$engine" --path . -- --operation ;;
  --demo) exec "$engine" --path . -- --demo ;;
  --tests) GODOT="$engine" exec bash ./tests/test.sh ;;
  --servidor) exec "$engine" --path . --headless -- --server ;;
  --portatil) exec "$engine" --path . -- --portatil ;;
  --entrenar) exec "$engine" --path . -- --practice ;;
  --prueba) exec "$engine" --path . --headless --quit-after 65 -- --practice ;;
  '') exec "$engine" --path . ;;
  *) echo 'Opciones: --operacion, --demo, --portatil, --entrenar, --servidor, --prueba, --tests'; exit 2 ;;
esac
