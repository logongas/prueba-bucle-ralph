# shellcheck shell=bash
# Qué issue coge el bucle ahora: el filtro de la línea de órdenes (un issue o un
# autor) y el orden de preferencia. Las reglas que dependen de cómo se guarda el
# issue en GitHub (estado, autor con permiso, bloqueos) son de issue_manager.sh
# candidatos; aquí solo está la política del bucle. Se carga con source, después
# de lib/comun.sh (usa su función issue):
#
#   source "$(dirname "$0")/lib/elegir_issue.sh"
#
# Al cargarse no hace nada: solo define funciones. No escribe en el log: lo que
# tenga que contar va por stderr, y quien lo llama decide qué hacer con ello.
#
# Globales que deja (no cambian después de leer_filtro):
#   FILTRO       los argumentos para issue candidatos: (--issue N), (--autor LOGIN) o ()
#   FILTRO_TEXTO el filtro para los mensajes ("" si no hay)

FILTRO=(); FILTRO_TEXTO=""

# leer_filtro VALOR: un número es un issue y lo demás, la cuenta de GitHub de su
# autor. Sale con 1 si no es ninguna de las dos cosas.
# shellcheck disable=SC2034  # FILTRO_TEXTO lo usa el script que carga este fichero
leer_filtro() {
  if [[ "$1" =~ ^#?([0-9]+)$ ]]; then
    FILTRO=(--issue "${BASH_REMATCH[1]}"); FILTRO_TEXTO="issue ${BASH_REMATCH[1]}"
  elif [[ "$1" =~ ^[A-Za-z0-9]([A-Za-z0-9-]{0,38})$ ]]; then
    FILTRO=(--autor "$1"); FILTRO_TEXTO="autor $1"
  else
    return 1
  fi
}

# elegir_issue: entre los candidatos de issue_manager.sh (abiertos, fuera de
# Backlog, de un autor con permiso y sin bloqueos, del más antiguo al más nuevo,
# y que pasan el filtro), primero los de Respondido (la persona está esperando)
# y, si no hay, los que están en el bucle. Escribe "N respuesta" o "N fase".
# Sale con 1 si no hay ninguno y con 2 si no se pueden leer los candidatos. Por
# stderr, los issues que salta issue_manager.sh y por qué.
elegir_issue() {
  local candidatos n e
  if ! candidatos="$(issue candidatos "${FILTRO[@]}")"; then
    echo "AVISO: issue candidatos falla: no se elige ningún issue" >&2
    return 2
  fi
  n="$(awk '$2 == "Respondido" { print $1; exit }' <<<"$candidatos")"
  if [[ -n "$n" ]]; then echo "$n respuesta"; return 0; fi
  while read -r n e; do
    [[ -n "$n" ]] || continue
    if en_el_bucle "$e"; then echo "$n fase"; return 0; fi
  done <<<"$candidatos"
  return 1
}

# en_el_bucle ESTADO: si un issue en ESTADO es de la fábrica (fuera de Backlog,
# Humano, Respondido y Hecho, donde espera a la persona o ha terminado).
en_el_bucle() { [[ ! "$1" =~ ^(Backlog|Humano|Respondido|Hecho)$ ]]; }
