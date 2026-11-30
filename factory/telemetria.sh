#!/usr/bin/env bash
# El bloque de telemetría del comentario «Cerrado» de un issue: tres tablas (por
# sesión y por fase, con totales, y por modelo), hechas con .factory/issue-N/telemetria.jsonl.
# Lo usan cerrar.sh, al publicar «Cerrado», y el bucle, al completarlo con la
# sesión de respuesta que ha cerrado. El uso, en ayuda() (al final) o con --help.
# Formato de la línea y del bloque: factory/formatos.md, «Telemetría».
#
# - Empieza siempre por la marca <!-- factory:telemetria -->: desde ella hasta el
#   final del comentario es el bloque, y así se puede cambiar entero.
# - Las líneas que no son un objeto JSON se saltan.
# - Las filas van por inicio_ms (el jsonl está en orden de fin de sesión).
# - Las redes de seguridad con dentro_de_sesion: true no suman duración: ya está
#   dentro de la de la sesión que las ha lanzado.
# - Como mucho LIMITE bytes: si no cabe, la tabla por sesión pierde sus primeras
#   filas; los totales se calculan siempre con todas.
#
# Códigos de salida: 0 bien, 1 no se puede leer el jsonl, 2 uso incorrecto.
set -euo pipefail
shopt -s inherit_errexit

# shellcheck source=lib/comun.sh
source "$(dirname "$0")/lib/comun.sh"

readonly LIMITE=60000   # bytes del bloque: por debajo de los 65 536 caracteres de un comentario

main() {
  case "${1:-}" in -h|--help|help) ayuda; exit 0 ;; esac
  [[ "${1:-}" =~ ^[0-9]+$ && $# -le 2 ]] || { ayuda >&2; exit 2; }
  local n="$1" carpeta="${2:-}" f
  ir_a_principal
  f="$(telemetria_de "$n")"
  if [[ ! -e "$f" ]]; then
    printf '%s\n%s\n' '<!-- factory:telemetria -->' '_(No hay telemetría de este issue.)_'
    exit 0
  fi
  jq -nrR --arg carpeta "$carpeta" --argjson limite "$LIMITE" "$(programa)" < "$f" \
    || falla "no se puede leer $f"
}

# shellcheck disable=SC2016  # los $ son variables de jq
programa() {
  cat <<'JQ'
def pad2: tostring | if length < 2 then "0" + . else . end;
def miles: floor | tostring | [explode | reverse | _nwise(3) | reverse | implode] | reverse | join(" ");
def num: if type == "number" then miles else "—" end;
def coste: if type == "number" then (. * 100 | round) as $c | "\($c / 100 | floor | miles),\($c % 100 | pad2) $" else "—" end;
def dur: if type == "number" then (. / 1000 | round) as $s | "\($s / 60 | floor) min \($s % 60 | pad2) s" else "—" end;
def negrita: if . == "—" then . else "**\(.)**" end;
def suma(f): [.[] | f | numbers] | if length == 0 then null else add end;
def tok(k): if (.tokens | type) == "object" then .tokens[k] else null end;
def dentro: .dentro_de_sesion == true;
def rc: if .rc == null then 0 else .rc end;
def fecha_corta: (.fecha // "") | if type == "string" and test("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}")
  then "\(.[8:10])-\(.[5:7]) \(.[11:16])" else "—" end;
def sin_prefijo: sub("^claude-"; "");
# El modelo principal: el de más coste
def modelo: if (.modelos | type) == "object" and (.modelos | length) > 0
  then .modelos | to_entries | max_by(.value.coste_usd? // 0) | .key | sin_prefijo else "—" end;
# Lo que ha ido mal, entre paréntesis
def sufijo: if .error == true or rc != 0 then
    " (" + (if .resultado == "success" or .resultado == null
            then (if rc != 0 then "rc \(rc)" else "error" end) else .resultado end) + ")"
  else "" end;
def nombre: (.sesion // "—") + sufijo + (if dentro then " (dentro de la sesión)" else "" end);
def duracion: if dentro then "(\(.duracion_ms | dur))" else .duracion_ms | dur end;
def fila: "| \(.vuelta | num) | \(fecha_corta) | \(.fase // "—") | \(nombre) | \(modelo) | \(duracion) | \(.turnos | num) | \(tok("entrada") | num) | \(tok("salida") | num) | \(tok("cache_leida") | num) | \(tok("cache_escrita") | num) | \(.coste_usd | coste) |";
def sesiones($n; $s; $p): if $n == 1 then "1 \($s)" else "\($n) \($p)" end;
def sin_dentro: map(select(dentro | not));

[inputs | fromjson? | objects] | sort_by(.inicio_ms) as $todas
| ($todas | map(.fase // "—") | reduce .[] as $f ([]; if any(.[]; . == $f) then . else . + [$f] end)) as $fases
# Por modelo: tokens y coste de todas sus apariciones (subagentes incluidos); la
# duración, la de las sesiones en las que es el modelo principal
| ([$todas[] | (if dentro then null else .duracion_ms end) as $d | modelo as $principal
    | (.modelos // {}) | objects | to_entries[] | select(.value | type == "object")
    | .value + {k: .key, d: (if (.key | sin_prefijo) == $principal then $d else null end)}]
   | group_by(.k)
   | map({k: .[0].k, d: suma(.d), e: suma(.entrada), s: suma(.salida), cl: suma(.cache_leida),
          ce: suma(.cache_escrita), c: suma(.coste_usd)})
   | sort_by(-(.c // 0))) as $modelos
| ("<!-- factory:telemetria -->\n#### Telemetría por sesión\n\n"
   + "| Vuelta | Fecha | Fase | Sesión | Modelo | Duración | Turnos | Entrada | Salida | Caché leída | Caché escrita | Coste* |\n"
   + "| ---: | --- | --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |") as $cabecera
| ([
    "| **Total** | | | **\(sesiones($todas | length; "sesión"; "sesiones"))** | | \($todas | sin_dentro | suma(.duracion_ms) | dur | negrita) | \($todas | suma(.turnos) | num | negrita) | \($todas | suma(tok("entrada")) | num | negrita) | \($todas | suma(tok("salida")) | num | negrita) | \($todas | suma(tok("cache_leida")) | num | negrita) | \($todas | suma(tok("cache_escrita")) | num | negrita) | \($todas | suma(.coste_usd) | coste | negrita) |",
    "",
    "#### Telemetría por fase",
    "",
    "| Fase | Vueltas | Sesiones | Duración | Entrada | Salida | Coste* |",
    "| --- | ---: | ---: | ---: | ---: | ---: | ---: |",
    ($fases[] as $f | ($todas | map(select((.fase // "—") == $f))) as $l
      | "| \($f) | \($l | map(.vuelta) | unique | length) | \($l | length) | \($l | sin_dentro | suma(.duracion_ms) | dur) | \($l | suma(tok("entrada")) | num) | \($l | suma(tok("salida")) | num) | \($l | suma(.coste_usd) | coste) |"),
    "| **Total** | **\($todas | map(.vuelta) | unique | length)** | **\($todas | length)** | \($todas | sin_dentro | suma(.duracion_ms) | dur | negrita) | \($todas | suma(tok("entrada")) | num | negrita) | \($todas | suma(tok("salida")) | num | negrita) | \($todas | suma(.coste_usd) | coste | negrita) |",
    "",
    (if ($modelos | length) > 0 then
      "#### Telemetría por modelo",
      "",
      "| Modelo | Duración | Entrada | Salida | Caché leída | Caché escrita | Coste* |",
      "| --- | ---: | ---: | ---: | ---: | ---: | ---: |",
      ($modelos[] | "| \(.k | sin_prefijo) | \(.d | dur) | \(.e | num) | \(.s | num) | \(.cl | num) | \(.ce | num) | \(.c | coste) |"),
      ""
    else empty end),
    "\\* Coste estimado con el precio de lista de la API; no es lo que se paga con suscripción."
  ] | join("\n")) as $pie
| [$todas[] | fila] as $filas
| (if $carpeta == "" then "el jsonl del issue" else "`\($carpeta)/telemetria.jsonl`" end) as $donde
| def recorte($n): "| … | | | \(sesiones($n; "sesión anterior"; "sesiones anteriores")) (en \($donde)) | | | | | | | | |";
  # Cada fila ocupa sus bytes y el salto de línea
  ($limite - ($cabecera | utf8bytelength) - ($pie | utf8bytelength) - 2) as $sitio
| (if ($filas | map(utf8bytelength + 1) | add // 0) <= $sitio then $filas
   else
     (reduce ($filas | reverse[]) as $r ({queda: ($sitio - (recorte($filas | length) | utf8bytelength) - 1), k: [], lleno: false};
        if .lleno then .
        elif .queda >= ($r | utf8bytelength) + 1 then .queda -= ($r | utf8bytelength) + 1 | .k = [$r] + .k
        else .lleno = true end) | .k) as $k
     | [recorte(($filas | length) - ($k | length))] + $k
   end) as $visibles
| [$cabecera] + $visibles + [$pie] | join("\n")
JQ
}

# =====================================================================================
# Mensajes de ayuda: en este bloque solo están los textos de ayuda
# =====================================================================================
ayuda() {
  cat <<'FIN'
Uso: factory/telemetria.sh N [CARPETA]

Escribe en Markdown el bloque de telemetría del issue N para su comentario
«Cerrado»: la marca <!-- factory:telemetria -->, una tabla por sesión y otra por
fase, con totales, otra por modelo y el aviso de que el coste es estimado.
Lo lee de .factory/issue-N/telemetria.jsonl, en la carpeta principal.

  CARPETA   la carpeta de planes del issue (agents_plans/N-slug); solo se usa en
            el texto de la fila que dice cuántas sesiones no caben

Salida: 0 bien (también sin jsonl: lo dice el bloque), 1 no se puede leer el
jsonl, 2 uso incorrecto.
FIN
}

# Todo en una línea: bash lee el script mientras lo ejecuta; así ya ha leído
# hasta el final antes de empezar.
main "$@"; exit
