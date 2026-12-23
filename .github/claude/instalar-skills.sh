#!/usr/bin/env bash
# Instala los skills de agent-kit para el usuario que lanza Claude: clona agent-kit, enlaza en
# $HOME/.claude/skills/ cada carpeta de skills/global/ que tenga SKILL.md e instala el comando
# playwright-cli, si no está. Se usa lo último que haya en la rama master de agent-kit.
#
# Uso: instalar-skills.sh
#
# Variables de entorno:
#   RUNNER_TEMP    Carpeta donde se clona agent-kit. Obligatoria; GitHub Actions ya la define.
#   HOME           Los skills se enlazan en $HOME/.claude/skills/. Obligatoria.
#   AGENT_KIT_URL  Opcional, para probar en local. Por defecto, el repositorio de agent-kit en GitHub.

set -euo pipefail

fallar() {
  printf '::error::%s\n' "$1" >&2
  exit 1
}

[[ -n ${RUNNER_TEMP:-} ]] || fallar "Falta la variable RUNNER_TEMP."
[[ -n ${HOME:-} ]] || fallar "Falta la variable HOME."

url=${AGENT_KIT_URL:-https://github.com/logongas/agent-kit.git}
destino="$HOME/.claude/skills"

copia=$(mktemp -d "$RUNNER_TEMP/agent-kit.XXXXXX") ||
  fallar "No se ha podido crear una carpeta en $RUNNER_TEMP."
# Sin GIT_TERMINAL_PROMPT=0, una URL que no existe puede quedarse pidiendo usuario y contraseña.
GIT_TERMINAL_PROMPT=0 git clone --quiet --depth 1 --branch master -- "$url" "$copia" ||
  fallar "No se ha podido clonar la rama master de $url."
commit=$(git -C "$copia" log -1 --format='%H (%s)') ||
  fallar "No se ha podido leer el commit de agent-kit."
echo "agent-kit: commit $commit"

mkdir -p "$destino" || fallar "No se ha podido crear $destino."
enlazados=0
for skill in "$copia"/skills/global/*/; do
  skill=${skill%/}
  [[ -f $skill/SKILL.md ]] || continue
  enlace="$destino/${skill##*/}"
  # Si ya hay una carpeta, ln crearía el enlace dentro de ella y se seguiría usando la vieja.
  [[ -L $enlace || ! -e $enlace ]] || fallar "$enlace ya existe y no es un enlace."
  ln -sfn -- "$skill" "$enlace" || fallar "No se ha podido crear el enlace $enlace."
  echo "Skill enlazado: ${skill##*/}"
  enlazados=$((enlazados + 1))
done
((enlazados > 0)) || fallar "agent-kit no tiene ningún skill en skills/global/."

python3 "$copia/skills/global/playwright-cli.instalar.py" ||
  fallar "No se ha podido instalar playwright-cli."
