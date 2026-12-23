#!/usr/bin/env bash
# Prepara lo que se sube como artefacto "e2e": .run/videos/ y cliente/playwright-report/.
# Se ejecuta desde la raíz de la rama de trabajo.
#
#   artefacto-e2e.sh limpiar   Antes de los e2e: borra los vídeos y el informe que haya, para no subir
#                              unos viejos o versionados si Playwright no llega a escribirlos.
#   artefacto-e2e.sh preparar  Después de los e2e: quita los enlaces simbólicos, que upload-artifact
#                              seguiría fuera de esas carpetas, y da la salida hay-informe (true o false).
#
# Variables de entorno:
#   GITHUB_OUTPUT   La pone GitHub. Obligatoria en "preparar".

set -euo pipefail

videos=.run/videos
informe=cliente/playwright-report

case ${1:-} in
  limpiar)
    rm -rf -- "$videos" "$informe"
    ;;
  preparar)
    : "${GITHUB_OUTPUT:?falta la variable GITHUB_OUTPUT}"
    # Las carpetas y sus padres, de fuera adentro.
    for ruta in .run "$videos" cliente "$informe"; do
      if [[ -L $ruta ]]; then
        echo "::warning::$ruta es un enlace simbólico: no se sube."
        rm -f -- "$ruta"
      fi
    done
    for carpeta in "$videos" "$informe"; do
      if [[ -d $carpeta ]]; then
        find "$carpeta" -type l -print -delete
      fi
    done
    if [[ -f $informe/index.html ]]; then
      echo "hay-informe=true" >>"$GITHUB_OUTPUT"
    else
      echo "hay-informe=false" >>"$GITHUB_OUTPUT"
    fi
    ;;
  *)
    echo "Uso: artefacto-e2e.sh limpiar|preparar" >&2
    exit 2
    ;;
esac
