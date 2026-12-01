# shellcheck shell=bash
# Lo común a los scripts de la fábrica. A diferencia de las herramientas de util/,
# esto sí sabe de la fábrica: la carpeta principal, agents.config.js, la ruta de
# los worktrees y la lista de estados de un issue. Se carga con source:
#
#   source "$(dirname "$0")/lib/comun.sh"
#
# Al cargarse no hace nada: solo define funciones. No cambia las opciones de bash
# (set, shopt): las pone el script que lo carga.
#
# Las globales que dejan las funciones de aquí están en MAYÚSCULAS y no cambian
# después de cargarlas:
#   PRINCIPAL, UTIL             ir_a_principal
#   CONFIG, RAMA, PLANTILLA     cargar_config (CONFIG es agents.config.js en JSON)
#   TABLERO                     cargar_config (puede estar vacío: lo crea kanban_manager.sh)
#   DUENO, REPO                 cargar_repo (REPO es "dueño/nombre")

# --- Parar ---------------------------------------------------------------------
# Escribe el error y sale con 1. Un script puede redefinirla después del source
# (factory.sh lo hace para que quede en su log). Ojo: dentro de "$(...)" solo
# sale del subshell, no del script.
falla() { echo "ERROR: $*" >&2; exit 1; }

# --- Rutas ---------------------------------------------------------------------
# Va a la carpeta principal del repositorio (la del primer worktree), aunque el
# script se lance desde el worktree de un issue: la configuración y los logs son
# siempre los de la carpeta principal.
ir_a_principal() {
  local raiz
  raiz="$(git -C "$(dirname "${BASH_SOURCE[0]}")" rev-parse --show-toplevel)" \
    || falla "el script no está dentro de un repositorio git"
  PRINCIPAL="$(git -C "$raiz" worktree list --porcelain | awk 'NR==1 {print $2}')"
  UTIL="$PRINCIPAL/factory/util"
  readonly PRINCIPAL UTIL
  cd "$PRINCIPAL" || falla "no se puede entrar en $PRINCIPAL"
}

# ruta_worktree N: la carpeta del worktree del issue N, junto a la principal.
ruta_worktree() { echo "$(dirname "$PRINCIPAL")/$(basename "$PRINCIPAL")-wt-issue-$1"; }

# --- Configuración ---------------------------------------------------------------
# agents.config.js de la carpeta actual, en JSON.
config_json() {
  node --input-type=module -e 'const c=(await import(process.cwd()+"/agents.config.js")).default; console.log(JSON.stringify(c))'
}

# Carga agents.config.js. Para si no se puede leer o le falta factory.rama o
# factory.plantilla.
# shellcheck disable=SC2034  # TABLERO lo usan los scripts que cargan este fichero
cargar_config() {
  CONFIG="$(config_json)" || falla "no se puede leer agents.config.js"
  RAMA="$(config_de .factory.rama)"
  PLANTILLA="$(config_de .factory.plantilla)"
  TABLERO="$(config_de .factory.tablero)"
  [[ -n "$RAMA" ]] || falla "falta factory.rama en agents.config.js"
  [[ -n "$PLANTILLA" ]] || falla "falta factory.plantilla en agents.config.js"
  readonly CONFIG RAMA PLANTILLA
}

# config_de FILTRO: lo que da jq -r con FILTRO sobre la configuración ("" si no está).
config_de() { jq -r "$1 // empty" <<<"$CONFIG"; }

# El dueño y el repositorio de GitHub de la carpeta actual.
# shellcheck disable=SC2034  # REPO lo usan los scripts que cargan este fichero
cargar_repo() {
  DUENO="$(github repo owner)" || falla "no se puede leer el repositorio de GitHub"
  REPO="$DUENO/$(github repo name)" || falla "no se puede leer el repositorio de GitHub"
  readonly DUENO REPO
}

# --- Git ------------------------------------------------------------------------
existe_ref() { git show-ref -q --verify "$1"; }

# --- La carpeta de planes del issue -----------------------------------------------
# Sin acentos, en minúsculas y con guiones.
slug() { iconv -f utf8 -t ascii//TRANSLIT <<<"$1" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g; s/^-|-$//g'; }

# carpeta_issue WT: la carpeta de planes del issue $N, relativa a la raíz: la que
# haya en el worktree WT o, si no hay, la que sale del título (con slug). Sale
# con 1 si no puede leer el título o el slug sale vacío.
carpeta_issue() {
  local wt="$1" d t s
  for d in "$wt"/agents_plans/"$N"-*/; do
    [[ -d "$d" ]] && { d="${d%/}"; echo "agents_plans/${d##*/}"; return 0; }
  done
  t="$(issue titulo "$N")" || return 1
  s="$(slug "$t")" || return 1
  [[ -n "$s" ]] || return 1
  echo "agents_plans/$N-$s"
}

# empujar DIR ARG...: git push -q origin ARG... desde DIR, sin las líneas
# «remote:» que añade GitHub. Si falla no para: el error se ve en la salida.
empujar() {
  local dir="$1"; shift
  git -C "$dir" push -q origin "$@" 2>&1 | grep -v '^remote:' || true
}

# La carpeta actual en RAMA y sin cambios sin commit, o para.
exigir_principal_limpia() {
  [[ "$(git branch --show-current)" == "$RAMA" ]] || falla "la carpeta principal tiene que estar en $RAMA"
  [[ -z "$(git status --porcelain)" ]] || falla "la carpeta principal tiene cambios sin commit"
}

# --- Telemetría -------------------------------------------------------------------
# Una línea JSON por sesión de Claude y por red de seguridad, en
# .factory/issue-N/telemetria.jsonl (formatos.md, «Telemetría»). Nada de esto
# puede parar a quien lo llama: las funciones salen con ≠ 0 si fallan y quien las
# llama lo apunta y sigue. Se llaman con ||, así que dentro no actúa set -e: cada
# paso se comprueba a mano.

# telemetria_de N: la ruta absoluta del jsonl del issue N.
telemetria_de() { echo "$PRINCIPAL/.factory/issue-$1/telemetria.jsonl"; }

ahora_ms() { date +%s%3N; }
# fecha_de_ms MS: la fecha ISO 8601, con zona horaria, de MS (milisegundos desde 1970).
fecha_de_ms() { date -d "@$(( $1 / 1000 ))" -Iseconds; }

# siguiente_vuelta N: 1 + el mayor "vuelta" del jsonl del issue N (1 si no hay
# jsonl). Se salta las líneas que no son un objeto JSON.
siguiente_vuelta() {
  local f; f="$(telemetria_de "$1")"
  [[ -f "$f" ]] || { echo 1; return 0; }
  jq -nR '[inputs | fromjson? | objects | .vuelta | numbers] | (max // 0) + 1 | floor' < "$f"
}

# anadir_linea N JSON: añade la línea al jsonl del issue N, de una sola
# escritura, creando su carpeta si no existe.
anadir_linea() {
  local d="$PRINCIPAL/.factory/issue-$1"
  [[ -n "$2" ]] || return 1
  mkdir -p "$d" || return 1
  printf '%s\n' "$2" >> "$d/telemetria.jsonl" || return 1
}

# apuntar_red N VUELTA FASE INICIO_MS DURACION_MS RC DENTRO: la línea de una red
# de seguridad (sin datos de Claude). DENTRO es true si corre dentro de una
# sesión de Claude del bucle, que ya cuenta su duración.
apuntar_red() {
  local fecha linea
  fecha="$(fecha_de_ms "$4")" || return 1
  linea="$(jq -nc --argjson issue "$1" --argjson vuelta "$2" --arg fase "$3" --arg fecha "$fecha" \
      --argjson inicio "$4" --argjson dur "$5" --argjson rc "$6" --argjson dentro "$7" '
    {fecha: $fecha, inicio_ms: $inicio, issue: $issue, vuelta: $vuelta, fase: $fase,
     sesion: "red de seguridad", donde: "verificar", session_id: null,
     rc: $rc, resultado: (if $rc == 0 then "bien" else "mal" end), error: ($rc != 0),
     dentro_de_sesion: $dentro, duracion_ms: $dur, duracion_claude_ms: null, duracion_api_ms: null,
     turnos: null, tokens: null, modelos: null, coste_usd: null, subagentes: null, permisos_denegados: null}')" \
    || return 1
  anadir_linea "$1" "$linea"
}

# --- Los estados de un issue ----------------------------------------------------
# Backlog, Pendiente, una por fase de factory.fases, Hecho, Humano y Respondido,
# en este orden: son las columnas del tablero (kanban_manager.sh) y los estados
# que entiende issue_manager.sh. Necesita cargar_config.
lista_estados() {
  printf '%s\n' Backlog Pendiente
  config_de '.factory.fases[]'
  printf '%s\n' Hecho Humano Respondido
}

# --- Las herramientas de util/ y el issue -------------------------------------------
github() { "$UTIL/github.sh" "$@"; }
sandbox() { "$UTIL/sandbox.sh" "$@"; }
# Todo lo del issue (estado, comentarios, rondas, etiquetas, cerrar) pasa por aquí:
# ver lib/issue_manager.sh.
issue() { "$PRINCIPAL/factory/lib/issue_manager.sh" "$@"; }
# Crear los sandboxes de la fábrica (con su red) y gestionarlos: ver lib/sandbox_manager.sh.
sandbox_manager() { "$PRINCIPAL/factory/lib/sandbox_manager.sh" "$@"; }

# --- Los sandboxes de la fábrica ---------------------------------------------------
# sbx no tiene etiquetas. Un sandbox es de la fábrica si su nombre es de los que
# pone ella (issue-N, verificar-..., cierre-...) Y se creó sobre la carpeta
# principal de este repositorio: así no se toca nunca uno de otro proyecto.
# Si sbx falla, falla (dentro de "$(...)", el que llama tiene que mirarlo).
sandboxes_fabrica() {
  local todos
  todos="$(sandbox sandbox ls --workspace "$PRINCIPAL")" || return 1
  grep -E '^(issue-[0-9]+|verificar-|cierre-)' <<<"$todos" || true
}
