#!/usr/bin/env bash
# El bucle de la fábrica: lleva los issues por sus fases, una vuelta tras otra.
# El uso, en ayuda() (al final) o con --help.
# Ver factory/README.md y factory/formatos.md. Un solo bucle a la vez.
#
# El script está en tres niveles, de arriba abajo:
#   1. Alto nivel: el algoritmo (main, bucle y vuelta).
#   2. Nivel medio: cada paso de la vuelta.
#   3. Bajo nivel: lo que solo usa este script (log, efectos sobre GitHub, git).
#      Lo que comparte con los otros scripts está en lib/comun.sh.
# Los textos de los comentarios en el issue están aparte, en «Textos».
#
# Códigos de salida: 0 bien (--una, --dry-run o sin issues), 1 se para, 2 uso incorrecto.
set -euo pipefail
shopt -s inherit_errexit

# shellcheck source=lib/comun.sh
source "$(dirname "$0")/lib/comun.sh"

readonly ETIQUETA="agente trabajando"
readonly TOPE=30          # vueltas seguidas en un issue antes de pasarlo a Humano
readonly ESPERA=600       # segundos que duerme cuando no hay issues
readonly T_SIGUIENTE=900  # límite de siguiente-fase
readonly T_FUSIONAR=3600  # límite de do-factory-fusionar
readonly T_FASE=7200      # límite de un skill de fase (dentro del sandbox)
readonly T_RESPUESTA=1800 # límite de la sesión que aplica las respuestas (cerrar.sh tarda minutos)
readonly ESTADO="$HOME/.local/state/factory"
readonly SES="$ESTADO/sesiones"   # la salida de cada claude -p
readonly LOG="$ESTADO/factory.log"

# Globales. En MAYÚSCULAS, las que no cambian después del arranque: SECO y UNA
# (leer_argumentos) y las de lib/comun.sh (PRINCIPAL, CONFIG, RAMA, PLANTILLA,
# TABLERO, DUENO, REPO). En minúsculas, el estado de la vuelta:
#   N                     el issue en el que está ("" si ninguno)
#   wt, sb, ts, carpeta   su worktree, su sandbox, la hora de la vuelta y su carpeta de planes
#   actual, fase, motivo  la columna de antes, la fase que toca y por qué (decidir_fase)
#   antes                 el commit del sandbox antes del skill (trabajar_fase)
#   en_humano             1 si traer_desarrollo lo ha pasado a Humano
#   tipo, no_cuadra       la ronda de la vuelta de respuesta y, si no vale, por qué (recoger_respuestas)
#   skill_en_marcha       el sandbox con un skill corriendo, para pararlo al salir
#   puede_escribir        caché de autor_de_confianza
N=""; skill_en_marcha=""

# =================================================================================
# 1. Alto nivel
# =================================================================================

main() {
  leer_argumentos "$@"
  ir_a_principal
  mkdir -p "$SES"
  log "Arranca el bucle$( ((SECO)) && echo ' (--dry-run)')$( ((UNA)) && echo ' (--una)')"
  comprobar_entorno
  (( SECO )) || limpiar_restos
  trap al_salir EXIT
  bucle
}

bucle() {
  local anterior="" vueltas=0 eleccion clase
  while true; do
    N=""
    if ! eleccion="$(elegir_issue)"; then
      if (( SECO || UNA )); then log "Sin issues disponibles"; exit 0; fi
      log "Sin issues disponibles, duerme 10 min"; sleep "$ESPERA"; continue
    fi
    read -r N clase <<<"$eleccion"
    log "Issue elegido: $(github issue title "$N")$([[ "$clase" == respuesta ]] && echo ' (Respondido)')"
    if [[ "$clase" == respuesta ]]; then              # no cuenta para el tope
      marcar_trabajando
      vuelta_respuesta
      quitar_etiqueta
      (( SECO || UNA )) && exit 0
      continue
    fi
    [[ "$N" == "$anterior" ]] || { vueltas=0; anterior="$N"; }
    vueltas=$((vueltas + 1))
    if (( vueltas > TOPE && ! SECO )); then
      parar_por_tope; vueltas=0; continue
    fi
    marcar_trabajando
    vuelta
    quitar_etiqueta
    (( SECO || UNA )) && exit 0
  done
}

# Una vuelta en el issue N: rama al día, rama de desarrollo traída, decidir la
# fase y hacer lo que toque.
vuelta() {
  preparar_vuelta
  preparar_rama_y_worktree
  if (( ! SECO )); then
    traer_desarrollo
    (( en_humano )) && return 0                     # conflicto sin resolver: ya está en Humano
  fi
  decidir_fase
  if (( SECO )); then informar_dry_run; return 0; fi
  [[ "$fase" == "Error" ]] && falla "siguiente-fase devuelve Error: $motivo"
  subir_rama_host                                   # el commit de Humano, si lo hay
  comentar "$(texto_fase)"
  case "$fase" in
    Humano)    a_humano dudas "Dudas: falta tu respuesta" "$(texto_dudas)" ;;
    Terminado) verificar_y_entregar ;;
    *)         trabajar_fase; recoger_vuelta ;;
  esac
}

# Una vuelta de respuesta en el issue N, que la persona ha pasado a Respondido:
# recoger lo respondido en GitHub, sin interpretarlo, y aplicarlo con el skill
# del tipo de la ronda. Sin sandbox y sin traer la rama de desarrollo.
vuelta_respuesta() {
  preparar_vuelta
  preparar_rama_y_worktree
  local f="$PRINCIPAL/.factory/issue-$N/respuestas.md"
  recoger_respuestas "$f"
  if [[ -n "$no_cuadra" ]]; then
    log "Respondido: no se recogen las respuestas: $no_cuadra"
    if (( SECO )); then git worktree remove --force "$wt"; return 0; fi
    comentar "$(texto_no_recogida)"; mover Humano
    return 0
  fi
  log "Respondido: recogidas las respuestas (tipo $tipo) en $f"
  if (( SECO )); then
    log "--dry-run: lanzaría /do-factory-$tipo --respuestas $f"
    git worktree remove --force "$wt"; return 0
  fi
  aplicar_respuestas "$f"
}

# =================================================================================
# 2. Nivel medio
# =================================================================================

# --- Arranque --------------------------------------------------------------------
comprobar_entorno() {
  local t sk f
  for t in gh jq git node claude sbx flock timeout iconv; do
    command -v "$t" >/dev/null || falla "falta la herramienta $t"
  done
  gh auth status >/dev/null 2>&1 || falla "gh no tiene sesión (gh auth login)"
  gh auth status 2>&1 | grep -c "'project'" >/dev/null || falla "la sesión de gh no tiene permiso de proyectos (gh auth refresh -s project)"
  cargar_config_factory
  local skills=(do-factory-siguiente-fase do-factory-decidir do-factory-dudas do-factory-cerrar
                do-factory-fusionar do-factory-conflictos)
  while IFS= read -r f; do skills+=("$(skill_de "$f")"); done < <(config_de '.factory.fases[]')
  for sk in "${skills[@]}"; do
    [[ -f ".claude/skills/$sk/SKILL.md" ]] || falla "no existe el skill $sk"
  done
  exigir_principal_limpia
  git fetch -q --prune origin || falla "git fetch falla"
  existe_ref "refs/remotes/origin/$RAMA" || falla "no existe origin/$RAMA"
  [[ -e /dev/kvm ]] || falla "KVM no está cargado (no existe /dev/kvm)"
  [[ -r /dev/kvm && -w /dev/kvm ]] || falla "el usuario no puede usar /dev/kvm (grupo kvm)"
  sandbox template exists "$PLANTILLA" || falla "no está cargada la plantilla $PLANTILLA (factory/sandbox/construir.sh)"
  factory/tablero.sh --comprobar >/dev/null || falla "el tablero no está bien: lanzar factory/tablero.sh"
  cargar_repo
  log "Arranque bien: rama $RAMA, plantilla $PLANTILLA, tablero $TABLERO"
}

# Con un solo bucle, todo lo que quede de una ejecución anterior es un resto de
# una caída: etiquetas, sandboxes e issues que todavía no están en el tablero.
limpiar_restos() {
  github label create "$ETIQUETA" D93F0B "Hay un agente de la fábrica trabajando en este issue ahora mismo"
  local n tarjetas
  for n in $(github issue ls --state all --label "$ETIQUETA" | cut -d' ' -f1); do
    github label rm "$n" "$ETIQUETA"; log "Limpieza: quitada la etiqueta del issue $n"
  done
  tarjetas="$(tarjetas)"
  limpiar_sandboxes "$tarjetas"
  anadir_al_tablero "$tarjetas"
}

# Los sandboxes issue-N se conservan si el issue sigue en el bucle (abierto, fuera
# de Humano, Respondido y Hecho) y no tienen cambios sin commit: así --una no obliga a crear
# uno nuevo en cada vuelta. Antes se sube su rama, por si tenía commits sin subir.
limpiar_sandboxes() {
  local tarjetas="$1" s n
  for s in $(sandbox sandbox ls | grep -E '^(issue|verificar|cierre)-' || true); do
    if [[ "$s" == issue-* ]]; then
      sandbox repo push "$s" "$s" >/dev/null 2>&1 || true
      n="${s#issue-}"
      if [[ "$(github issue state "$n" 2>/dev/null)" == "OPEN" ]] \
        && en_el_bucle "$tarjetas" "$n" \
        && sandbox repo is-clean "$s" >/dev/null 2>&1; then
        log "Limpieza: se conserva el sandbox $s"; continue
      fi
    fi
    sandbox sandbox rm "$s" >/dev/null 2>&1 || true; log "Limpieza: destruido el sandbox $s"
  done
}

# Los issues abiertos que no están en el tablero entran en Pendiente, con
# Agent-ready a No: los pone en Yes la persona.
anadir_al_tablero() {
  local tarjetas="$1" n
  for n in $(github issue ls | cut -d' ' -f1); do
    jq -e --argjson n "$n" 'select(.numero==$n)' <<<"$tarjetas" >/dev/null && continue
    anadir_tarjeta "$n"
    log "Issue $n añadido al tablero (Pendiente, Agent-ready No)"
  done
}

# --- Elegir el issue -------------------------------------------------------------
# Primero los issues en Respondido (la persona está esperando) y, si no hay, los
# que están en el bucle (fuera de Humano, Respondido y Hecho). En los dos casos,
# el abierto más antiguo con Agent-ready en Yes, de un autor con permiso de
# escritura y sin bloqueos abiertos. Escribe "N respuesta" o "N fase"; sale con 1
# si no hay ninguno.
elegir_issue() {
  local tarjetas n
  tarjetas="$(tarjetas)"
  if n="$(primero_que "$tarjetas" '.columna == "Respondido"')"; then echo "$n respuesta"; return 0; fi
  if n="$(primero_que "$tarjetas" '(.columna | IN("Humano", "Respondido", "Hecho") | not)')"; then echo "$n fase"; return 0; fi
  return 1
}

# primero_que TARJETAS FILTRO: el issue más antiguo que cumple los filtros de
# siempre y, además, el FILTRO de jq sobre su tarjeta.
primero_que() {
  local tarjetas="$1" filtro="$2" n autor
  while read -r n autor; do
    [[ -n "$n" ]] || continue
    jq -e --argjson n "$n" "select(.numero == \$n and .agent_ready == \"Yes\" and $filtro)" \
      <<<"$tarjetas" >/dev/null || continue
    if ! autor_de_confianza "$autor"; then
      log "Issue $n saltado: su autor ($autor) no tiene permiso de escritura en el repositorio" >&2; continue
    fi
    (( $(github issue blockers "$n") == 0 )) || continue
    echo "$n"; return 0
  done < <(github issue ls)
  return 1
}

# El repositorio es público: cualquiera puede abrir un issue y editar su cuerpo
# cuando quiera, también después de que la persona lo ponga en Agent-ready. Con
# permiso de escritura solo editan el cuerpo el autor y otros con escritura.
declare -A puede_escribir=()
autor_de_confianza() {
  local a="$1"
  if [[ -z "${puede_escribir[$a]+x}" ]]; then
    if github user can-write "$a"; then puede_escribir[$a]=1; else puede_escribir[$a]=0; fi
  fi
  (( puede_escribir[$a] ))
}

# Demasiadas vueltas seguidas en el mismo issue: se apunta como duda y a Humano.
parar_por_tope() {
  preparar_vuelta; carpeta="$(carpeta_issue)"
  apuntar_duda "$TOPE vueltas seguidas sin terminar" \
    "el bucle ha hecho $TOPE vueltas seguidas en este issue sin llegar a Terminado. Ver notas.md y los últimos informes." \
    "revisar las notas y los últimos informes: si se ve avance, seguir; si se repite lo mismo, cambiar el plan." \
    "Seguir otras $TOPE vueltas" "Cambiar el plan (lo explico en un comentario \`D-nn: ...\`)" "Cerrarlo sin fusionar"
  a_humano dudas "Tope de vueltas" "$(texto_tope)"
}

# --- Los pasos de la vuelta ------------------------------------------------------
# La rama issue-N (sigue a origin/issue-N) y su worktree, al día con GitHub.
# En --dry-run, un worktree temporal y suelto, sin crear ramas.
preparar_rama_y_worktree() {
  git fetch -q --prune origin
  if (( SECO )); then
    wt="$(mktemp -d)/wt"; local base="origin/$RAMA"
    existe_ref "refs/remotes/origin/issue-$N" && base="origin/issue-$N"
    git worktree add -q --detach "$wt" "$base"
  else
    if ! existe_ref "refs/heads/issue-$N"; then
      if existe_ref "refs/remotes/origin/issue-$N"; then git branch -q "issue-$N" "origin/issue-$N"
      else git branch -q --no-track "issue-$N" "origin/$RAMA"; empujar . "issue-$N"
           git fetch -q origin "issue-$N"; fi
    fi
    # La rama sigue a origin/issue-N, no a la de desarrollo (si no, git status confunde)
    git branch -q --set-upstream-to="origin/issue-$N" "issue-$N"
    [[ -d "$wt" ]] || git worktree add -q "$wt" "issue-$N"
    [[ -z "$(git -C "$wt" status --porcelain)" ]] || falla "el worktree $wt tiene cambios sin commit"
    git -C "$wt" merge -q --ff-only "origin/issue-$N" 2>/dev/null || true
  fi
  carpeta="$(carpeta_issue)"
}

# Trae la rama de desarrollo a issue-N. Sin conflictos, en el worktree del host
# (no hace falta sandbox); con conflictos, dentro del sandbox, con
# do-factory-fusionar. Si no se resuelve, el issue pasa a Humano y en_humano=1.
# (No se devuelve con un código de salida: una función que se llama dentro de un
# if o de un || corre sin set -e.)
traer_desarrollo() {
  en_humano=0
  if git merge-base --is-ancestor "origin/$RAMA" "issue-$N"; then return 0; fi
  if git merge-tree --write-tree "issue-$N" "origin/$RAMA" >/dev/null 2>&1; then
    git -C "$wt" merge -q --no-edit "origin/$RAMA" || falla "no se puede traer $RAMA al worktree"
    subir_rama_host
    log "Traída $RAMA, sin conflictos"
    return 0
  fi
  resolver_conflicto_en_sandbox
}

resolver_conflicto_en_sandbox() {
  asegurar_sandbox
  en_sandbox "git fetch -q origin $RAMA && git merge -q --no-edit origin/$RAMA" >/dev/null 2>&1 || true
  log "Conflicto al traer $RAMA: lanzando /do-factory-fusionar"
  skill_en_marcha="$sb"
  sandbox sandbox exec --timeout "$T_FUSIONAR" "$sb" claude -p "/do-factory-fusionar $carpeta" --dangerously-skip-permissions \
    < /dev/null > "$SES/$ts-$N-fusionar.txt" 2>&1 || true
  skill_en_marcha=""
  if en_sandbox "! git rev-parse -q --verify MERGE_HEAD >/dev/null && git merge-base --is-ancestor origin/$RAMA HEAD"; then
    log "Conflicto resuelto por do-factory-fusionar"
    sandbox repo push "$sb" "issue-$N" || falla "$(texto_push_fallido)"
    traer_rama_del_remoto || falla "no se puede traer origin/issue-$N al worktree"
    return 0
  fi
  en_sandbox "git merge --abort 2>/dev/null" >/dev/null 2>&1 || true
  sandbox repo push "$sb" "issue-$N" >/dev/null 2>&1 || true
  traer_rama_del_remoto || true
  a_humano conflictos "Conflicto: falta tu ayuda" "$(texto_conflicto)"
  en_humano=1
}

# do-factory-siguiente-fase, en el worktree del host, con permisos de solo lectura
# (salvo la carpeta de planes y los commits). Deja la fase en $fase y el motivo
# en $motivo; para el bucle si no devuelve la línea FASE.
decidir_fase() {
  actual="$(kanban item get "$REPO" "$N" Status)"; actual="${actual:-Pendiente}"
  log "siguiente-fase ($carpeta, ahora en $actual)"
  local salida="$SES/$ts-$N-siguiente-fase.txt" rc
  set +e
  (cd "$wt" && timeout "$T_SIGUIENTE" claude -p "/do-factory-siguiente-fase $carpeta $actual" --model sonnet \
    --permission-mode default --strict-mcp-config --tools "Read,Grep,Glob,Bash,Edit,Write,Agent,Skill" \
    --allowedTools "Read" "Grep" "Glob" "Agent" "Skill" "Edit(/agents_plans/**)" \
      "Bash(git log:*)" "Bash(git show:*)" "Bash(git diff:*)" "Bash(git status:*)" "Bash(git branch:*)" \
      "Bash(git add:*)" "Bash(git commit:*)" "Bash(gh issue view:*)" "Bash(gh api:*)" "Bash(gh repo view:*)" \
      "Bash(factory/planes-desfasados.sh:*)" < /dev/null > "$salida" 2>&1)
  rc=$?; set -e
  (( rc == 0 )) || falla "siguiente-fase ha salido con $rc (salida en $salida)"
  fase="$(grep -E '^FASE: ' "$salida" | tail -1 | sed 's/^FASE: //; s/[*` ]*$//' || true)"
  motivo="$(grep -E '^MOTIVO: ' "$salida" | tail -1 | sed 's/^MOTIVO: //' || true)"
  [[ -n "$fase" ]] || falla "siguiente-fase no ha devuelto línea FASE (salida en $salida)"
  log "FASE: $fase — $motivo"
}

# --- La vuelta de respuesta ------------------------------------------------------
# recoger_respuestas FICHERO: busca la ronda (el último comentario del dueño con
# la marca de Humano), comprueba que vale y escribe en FICHERO lo respondido
# (formatos.md, «Responder desde GitHub»). Deja el tipo en $tipo o, si la ronda
# no vale, el motivo en $no_cuadra. No interpreta las respuestas: eso es del skill.
# Solo lee GitHub: también se hace en --dry-run.
recoger_respuestas() {
  local f="$1" comentarios ronda marca n sha id e c a
  tipo=""; no_cuadra=""
  comentarios="$(github comment ls "$N" | jq -c '.body |= gsub("\r"; "")')"
  ronda="$(jq -sc --arg d "$DUENO" '[.[] | select(.author == $d and (.body | startswith("<!-- factory -->\n<!-- factory:humano:")))] | last // empty' <<<"$comentarios")"
  [[ -n "$ronda" ]] || { no_cuadra="no hay ningún comentario de Humano con marca de ronda"; return 0; }
  marca="$(jq -r '.body | split("\n")[1] | capture("^<!-- factory:humano:(?<t>[a-z][a-z-]*):(?<n>[0-9]+):(?<s>[0-9a-f]{40}) -->$") | "\(.t) \(.n) \(.s)"' <<<"$ronda" 2>/dev/null || true)"
  [[ -n "$marca" ]] || { no_cuadra="la marca de ronda del último comentario de Humano está mal formada"; return 0; }
  read -r tipo n sha <<<"$marca"
  id="$(jq -r .id <<<"$ronda")"
  if [[ "$n" != "$N" ]]; then no_cuadra="la ronda es del issue $n, no de este"
  elif [[ "$sha" != "$(git -C "$wt" rev-parse HEAD)" ]]; then
    no_cuadra="la rama issue-$N ha cambiado desde la ronda (era ${sha:0:7} y ahora es $(git -C "$wt" rev-parse --short HEAD))"
  elif [[ ! -f "$wt/.claude/skills/do-factory-$tipo/SKILL.md" ]]; then no_cuadra="no existe el skill do-factory-$tipo"
  fi
  [[ -z "$no_cuadra" ]] || return 0
  while read -r e; do
    [[ -n "$e" ]] || continue
    autor_de_confianza "$e" || { no_cuadra="el comentario de la ronda lo ha editado $e, que no tiene permiso de escritura"; return 0; }
  done < <(github comment editors "$id")

  mkdir -p "$(dirname "$f")"
  {
    printf -- '- tipo: %s\n- issue: %s\n- carpeta: %s\n- sha: %s\n- comentario: %s\n\n' \
      "$tipo" "$N" "$carpeta" "$sha" "$(jq -r .url <<<"$ronda")"
    printf '## Comentario de la ronda\n%s\n\n## Comentarios posteriores\n' "$(jq -r .body <<<"$ronda")"
    local hay=0
    while IFS= read -r c; do
      a="$(jq -r .author <<<"$c")"
      autor_de_confianza "$a" || continue
      printf '### %s · %s\n%s\n\n' "$(jq -r .date <<<"$c")" "$a" "$(jq -r .body <<<"$c")"; hay=1
    done < <(jq -c --arg d "$(jq -r .date <<<"$ronda")" \
               'select(.date > $d and (.body | startswith("<!-- factory -->") | not))' <<<"$comentarios")
    (( hay )) || echo "Ninguno."
  } > "$f"
}

# aplicar_respuestas FICHERO: do-factory-<tipo> --respuestas, en el worktree del
# host, con una lista cerrada de permisos. Para el bucle si la sesión falla o no
# devuelve la línea HUMANO.
aplicar_respuestas() {
  local f="$1" salida="$SES/$ts-$N-$tipo-respuestas.txt" rc linea
  log "Lanzando /do-factory-$tipo --respuestas"
  set +e
  (cd "$wt" && timeout "$T_RESPUESTA" claude -p "/do-factory-$tipo --respuestas $f" \
    --permission-mode default --strict-mcp-config --tools "Read,Grep,Glob,Bash,Edit,Write" \
    --allowedTools "Read" "Grep" "Glob" "Edit(/agents_plans/**)" "Edit(/.factory/**)" \
      "Bash(git log:*)" "Bash(git show:*)" "Bash(git diff:*)" "Bash(git status:*)" "Bash(git rev-parse:*)" \
      "Bash(git branch --show-current)" "Bash(git add:*)" "Bash(git commit:*)" \
      "Bash(git push origin issue-$N)" "Bash(git push -q origin issue-$N)" \
      "Bash(gh issue view $N:*)" "Bash(gh issue comment $N --body-file:*)" "Bash(gh repo view:*)" \
      "Bash(gh api repos/{owner}/{repo}/issues/$N/comments:*)" \
      "Bash(factory/tablero.sh --columna $N)" "Bash(factory/tablero.sh --mover $N Pendiente)" \
      "Bash(factory/tablero.sh --mover $N Humano)" \
      "Bash(factory/cerrar.sh $N)" "Bash(factory/cerrar.sh $N --descartar)" \
    < /dev/null > "$salida" 2>&1)
  rc=$?; set -e
  (( rc == 0 )) || falla "/do-factory-$tipo --respuestas ha salido con $rc (salida en $salida)"
  # shellcheck disable=SC2016  # las comillas invertidas son del markdown, no de bash
  linea="$(awk 'NF { l = $0 } END { print l }' "$salida" | sed 's/^[*` ]*//; s/[*` ]*$//')"
  [[ "$linea" =~ ^HUMANO:\ (Pendiente|Humano|Cerrado)$ ]] \
    || falla "/do-factory-$tipo --respuestas no ha terminado con la línea HUMANO (salida en $salida)"
  log "Vuelta de respuesta terminada: $linea"
}

informar_dry_run() {
  local skill; skill="$(skill_de "$fase")"
  log "--dry-run: lanzaría ${skill:+/$skill }para la fase $fase. Salida completa en $SES/$ts-$N-siguiente-fase.txt"
  git worktree remove --force "$wt"
}

# Terminado: la red de seguridad en un clon limpio. Si pasa, a Humano para que la
# persona lo revise y lo cierre; si falla, se queda en el bucle (la vuelta
# siguiente irá a Depurando con la salida).
verificar_y_entregar() {
  log "Terminado: red de seguridad sobre issue-$N"
  local vlog=".factory/issue-$N/verificar.log" corto; corto="$(git rev-parse --short "issue-$N")"
  if factory/verificar.sh "issue-$N" "$vlog" >/dev/null 2>&1; then
    comentar "$(texto_verificacion "$corto" bien)"
    a_humano cerrar "Terminado: falta tu revisión" "$(texto_terminado)"
  else
    comentar "$(texto_verificacion "$corto" falla "$vlog")"
    log "Terminado, pero la red de seguridad falla: sigue en el bucle"
  fi
}

# El skill de la fase, en el sandbox del issue: una unidad de trabajo.
trabajar_fase() {
  local skill rc t0
  skill="$(skill_de "$fase")"
  [[ -n "$skill" ]] || falla "siguiente-fase devuelve una fase que no existe: $fase"
  [[ "$fase" != "$actual" ]] && mover "$fase"
  asegurar_sandbox
  antes="$(sandbox sandbox exec "$sb" git rev-parse HEAD)"
  log "Lanzando /$skill"; t0=$(date +%s)
  set +e; skill_en_marcha="$sb"
  sandbox sandbox exec --timeout "$T_FASE" "$sb" claude -p "/$skill $carpeta \"${motivo//\"/\'}\"" --dangerously-skip-permissions \
    < /dev/null > "$SES/$ts-$N-$skill.txt" 2>&1
  rc=$?; skill_en_marcha=""; set -e
  log "/$skill terminó con $rc en $(( ($(date +%s)-t0)/60 )) min (salida en $SES/$ts-$N-$skill.txt)"
  (( rc == 0 )) || falla "/$skill ha fallado con $rc"
}

# Lo que haya dejado el skill: los cambios sin commit van a un commit aparte, y
# una vuelta sin commits deja uno vacío, para que siguiente-fase lo note.
# Después, push desde el sandbox y la rama al día en el worktree del host. Si el
# push falla, el bucle para: si siguiera, la vuelta siguiente decidiría sin ver
# lo que ha hecho esta.
recoger_vuelta() {
  en_sandbox "if [ -n \"\$(git status --porcelain)\" ]; then git add -A && git commit -q -m '[$fase] restos sin commit'; fi
if [ \"\$(git rev-list --count $antes..HEAD)\" -eq 0 ]; then git commit -q --allow-empty -m '[$fase] sin commits'; fi" \
    || falla "no se puede hacer el commit de los restos en el sandbox $sb"
  sandbox repo push "$sb" "issue-$N" || falla "$(texto_push_fallido)"
  traer_rama_del_remoto || falla "no se puede traer origin/issue-$N al worktree"
  log "Vuelta terminada: $(git -C "$wt" log --oneline -1)"
}

# --- Humano ----------------------------------------------------------------------
# a_humano TIPO TÍTULO TEXTO: pasa el issue a Humano con un comentario que
# menciona a la persona y abre una ronda (formatos.md, «Los comentarios de
# Humano»): TIPO es el sufijo del skill que aplicará las respuestas
# (do-factory-TIPO), y la ronda vale mientras HEAD de issue-N sea el de ahora,
# que ya está subido.
a_humano() {
  local tipo="$1" titulo="$2" texto="$3"
  comentar "<!-- factory -->
<!-- factory:humano:$tipo:$N:$(git -C "$wt" rev-parse HEAD) -->
### $titulo
@$DUENO, $texto"
  mover Humano; sandbox sandbox rm "$sb" >/dev/null 2>&1 || true
  log "a Humano: $titulo"
}

# apuntar_duda PREGUNTA CONTEXTO RECOMENDADA OPCIÓN...: apunta una duda en
# dudas.md (en el worktree), con commit y push. La primera opción es la
# recomendada; «Otra» se añade sola. «D-nn» en una opción se cambia por su número.
apuntar_duda() {
  local pregunta="$1" contexto="$2" recomendada="$3" f d o; shift 3
  f="$wt/$carpeta/dudas.md"; mkdir -p "$(dirname "$f")"
  [[ -f "$f" ]] || printf '# Dudas\n' > "$f"
  d="$(printf 'D-%02d' $(( $(grep -c '^## D-' "$f" || true) + 1 )))"
  {
    printf '\n## %s · %s\n- Estado: [ ]\n- Contexto: %s\n- Opciones:\n' "$d" "$pregunta" "$contexto"
    printf '  - [ ] %s (recomendada)\n' "${1//D-nn/$d}"; shift
    for o in "$@"; do printf '  - [ ] %s\n' "${o//D-nn/$d}"; done
    printf "  - [ ] Otra: la escribo en un comentario \`%s: ...\`\n" "$d"
    printf -- '- Respuesta recomendada: %s\n- Descartado: nada.\n- Abierto: lo tiene que decidir la persona.\n- Respuesta:\n' "$recomendada"
  } >> "$f"
  git -C "$wt" add "$carpeta/dudas.md"
  git -C "$wt" commit -q -m "[Humano] $pregunta"
  subir_rama_host
}

# --- El sandbox del issue --------------------------------------------------------
# Crea el sandbox si no existe y le lleva la rama issue-N del host. Solo se
# llama cuando hace falta: antes del skill de fase o para resolver un conflicto.
asegurar_sandbox() {
  if ! sandbox sandbox exists "$sb"; then
    sandbox sandbox create "$sb" "$PLANTILLA" . || falla "no se puede crear el sandbox $sb"
    sandbox repo identity "$sb" factory factory@localhost || falla "no se puede configurar git en el sandbox $sb"
    log "Creado el sandbox $sb"
  fi
  sandbox repo pull-branch "$sb" "issue-$N" || falla "no se puede llevar issue-$N al sandbox"
}

# =================================================================================
# Textos de los comentarios en el issue
# =================================================================================

texto_fase() {
  echo "<!-- factory -->
### Fase: $fase
- **Antes**: $actual
- **Motivo**: $motivo"
}

texto_dudas() {
  echo "hay dudas que solo puedes responder tú (en \`$carpeta/dudas.md\`). $(texto_como_responder "Otra" "con una línea \`D-nn: ...\` por duda")

$(dudas_abiertas)

$(texto_con_claude "cd $wt" "/do-factory-dudas $carpeta")"
}

texto_tope() {
  echo "la fábrica ha hecho $TOPE vueltas seguidas en este issue sin terminarlo. Lo he apuntado en \`$carpeta/dudas.md\`. $(texto_como_responder "Otra" "con una línea \`D-nn: ...\` por duda")

$(dudas_abiertas)

$(texto_con_claude "cd $wt" "/do-factory-dudas $carpeta")"
}

texto_conflicto() {
  echo "al traer \`$RAMA\` a \`issue-$N\` hay conflictos que la fábrica no ha sabido resolver (lo que ha visto está en \`notas.md\`). Esto no se puede responder desde GitHub: hay que resolverlo con Claude, en el worktree del issue:

\`\`\`
cd $wt
claude      # y dentro: /do-factory-conflictos $N
\`\`\`"
}

# El resumen lo genera el script (commits y diff --stat), sin otra sesión de Claude.
texto_terminado() {
  echo "la fábrica da este issue por terminado y todas las pruebas pasan en un clon limpio. Revísalo antes de fusionarlo en \`$RAMA\`: [la comparación $RAMA...issue-$N](https://github.com/$REPO/compare/$RAMA...issue-$N), o en el worktree del issue (\`$wt\`), donde puedes cambiar lo que quieras con commits en \`issue-$N\`.

**Commits**:
$(git log --reverse --format='- %h %s' "origin/$RAMA..issue-$N")

**Cambios**:
\`\`\`
$(git diff --stat=200 "origin/$RAMA...issue-$N")
\`\`\`

**Mensaje de la fusión**: \`feat(#$N): $(github issue title "$N")\`. Al cerrar, se trae \`$RAMA\`, se hace \`git merge --squash\`, se vuelven a pasar todas las pruebas antes del push y se cierra el issue.

- [ ] Acepto cerrar
- [ ] Que la fábrica siga (lo explico en un comentario)

$(texto_como_responder "Que la fábrica siga" "con lo que quieres que haga")

$(texto_con_claude "cd $PRINCIPAL      # la carpeta principal, en $RAMA" "/do-factory-cerrar $N")"
}

# texto_como_responder CASILLA QUÉ: cómo se responde desde GitHub. CASILLA es
# la que pide un comentario, y QUÉ, lo que lleva ese comentario.
texto_como_responder() {
  echo "Para responder desde GitHub: marca **una casilla por pregunta** en este comentario; si eliges «$1», escribe un comentario tuyo $2. Cuando acabes, **mueve la tarjeta a Respondido**."
}

# texto_con_claude CD ORDEN: la alternativa de responder con Claude.
texto_con_claude() {
  echo "O, si lo prefieres, con Claude:

\`\`\`
$1
claude      # y dentro: $2
\`\`\`"
}

# Las dudas con «Estado: [ ]» de dudas.md, sin sus líneas Estado ni Respuesta.
# A una duda sin Opciones (de antes del campo) se le ponen dos casillas.
dudas_abiertas() {
  awk '
    function fin() {
      if (b != "" && abierta) {
        if (!opciones) b = b otras(id)
        sub(/\n+$/, "", b); printf "%s\n\n", b
      }
      b = ""; abierta = 0; opciones = 0
    }
    function otras(d) { return "- Opciones:\n  - [ ] Respuesta recomendada\n  - [ ] Otra: la escribo en un comentario `" d ": ...`\n" }
    /^## D-/                    { fin(); b = $0 "\n"; id = $2; dentro = 1; next }
    !dentro                     { next }
    /^- Estado: \[ \]/          { abierta = 1; next }
    /^- (Estado|Respuesta):/    { next }
    /^- Opciones:/              { opciones = 1 }
    /^- Respuesta recomendada:/ { if (!opciones) { b = b otras(id); opciones = 1 } }
                                { b = b $0 "\n" }
    END                         { fin() }
  ' "$wt/$carpeta/dudas.md" 2>/dev/null || true
}

# La ronda no vale: lo que ha fallado y cómo seguir. Sin marca de ronda.
texto_no_recogida() {
  echo "<!-- factory -->
### Respuesta no recogida
@$DUENO, no he recogido tus respuestas: $no_cuadra. Si ya lo has resuelto con Claude, o la ronda ya no vale, mueve la tarjeta a **Pendiente**: la fábrica seguirá y, si hace falta, abrirá una ronda nueva."
}

# Para el log, no para el issue: el sandbox se conserva con sus commits, y al
# arrancar otra vez el bucle intenta subirlos antes de nada (limpiar_sandboxes).
texto_push_fallido() {
  echo "no se puede subir issue-$N desde el sandbox $sb (sus commits siguen en él; ver git -C $PRINCIPAL fetch sandbox-$sb, o arreglarlo y relanzar el bucle)"
}

# texto_verificacion <commit> bien|falla [<log>]
texto_verificacion() {
  echo "<!-- factory -->
### Verificación
- **Rama**: issue-$N en $1
- **Resultado**: $2"
  if [[ "$2" == falla ]]; then
    echo "- **Salida**:
\`\`\`
$(tail -40 "$3")
\`\`\`"
  fi
}

# =================================================================================
# 3. Bajo nivel
# =================================================================================

# --- Argumentos y configuración --------------------------------------------------
leer_argumentos() {
  SECO=0; UNA=0
  local a
  for a in "$@"; do
    case "$a" in
      --dry-run) SECO=1 ;;
      --una) UNA=1 ;;
      -h|--help|help) ayuda; exit 0 ;;
      *) ayuda >&2; exit 2 ;;
    esac
  done
  readonly SECO UNA
}

# La de lib/comun.sh y, además, factory.verificar (la usa la red de seguridad).
cargar_config_factory() {
  cargar_config
  [[ -n "$(config_de '.factory.verificar[]?')" ]] || falla "falta factory.verificar en agents.config.js"
}

# El skill de una fase de factory.fases: do-factory-fase-<fase en slug>
# («Creando tests» → do-factory-fase-creando-tests). Vacío si la fase no está en la lista.
skill_de() {
  jq -e --arg f "$1" '.factory.fases | index($f) != null' <<<"$CONFIG" >/dev/null || return 0
  echo "do-factory-fase-$(slug "$1")"
}

# Sin acentos, en minúsculas y con guiones.
slug() { iconv -f utf8 -t ascii//TRANSLIT <<<"$1" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g; s/^-|-$//g'; }

# Las variables de la vuelta del issue N.
preparar_vuelta() {
  sb="issue-$N"; wt="$(ruta_worktree "$N")"; ts="$(date +%Y%m%d-%H%M%S)"
}

# La carpeta de planes del issue: la que haya en el worktree o, si no hay, la que
# sale del título (sin acentos, en minúsculas y con guiones).
carpeta_issue() {
  local d
  for d in "$wt"/agents_plans/"$N"-*/; do
    [[ -d "$d" ]] && { d="${d%/}"; echo "agents_plans/${d##*/}"; return 0; }
  done
  echo "agents_plans/$N-$(slug "$(github issue title "$N")")"
}

# --- Log y parada ----------------------------------------------------------------
log() { local quien="factory"; [[ -n "$N" ]] && quien="issue-$N"; echo "$(date '+%F %T') [$quien] $*" | tee -a "$LOG"; }
# La falla de lib/comun.sh, pero que quede en el log.
falla() { log "SE PARA: $*"; exit 1; }

# Al salir (también con kill o Ctrl+C), matar todos los descendientes: si no, el subshell
# de siguiente-fase y su claude -p siguen vivos. Lo que corre dentro del sandbox no muere
# al matar sbx exec, así que si había un skill en marcha se para el sandbox.
al_salir() {
  matar_hijos $$
  [[ -n "$skill_en_marcha" ]] && sandbox sandbox stop "$skill_en_marcha" >/dev/null 2>&1
  quitar_etiqueta
}
matar_hijos() { local p; for p in $(pgrep -P "$1" 2>/dev/null); do matar_hijos "$p"; kill -TERM "$p" 2>/dev/null || true; done; }

# --- Efectos sobre GitHub (en --dry-run no hacen nada) ------------------------------
comentar() { (( SECO )) || github comment add "$N" <<<"$1"; }
mover() { (( SECO )) || kanban item set "$REPO" "$N" Status "$1"; }
marcar_trabajando() { (( SECO )) || github label add "$N" "$ETIQUETA"; }
quitar_etiqueta() {
  if [[ -n "$N" ]] && (( ! SECO )); then github label rm "$N" "$ETIQUETA" >/dev/null 2>&1 || true; fi
}

# --- El tablero ------------------------------------------------------------------
# Si el issue está en el tablero fuera de Humano, Respondido y Hecho.
en_el_bucle() { jq -e --argjson n "$2" 'select(.numero == $n and (.columna | IN("Humano", "Respondido", "Hecho") | not))' <<<"$1" >/dev/null; }

# --- Git en el host --------------------------------------------------------------
# Push de issue-N desde el worktree. Un fallo no para.
subir_rama_host() { empujar "$wt" "issue-$N"; }
# El worktree al día con origin/issue-N (lo que ha subido el sandbox).
traer_rama_del_remoto() { git fetch -q origin "issue-$N" && git -C "$wt" merge -q --ff-only "origin/issue-$N"; }

# --- El sandbox del issue (bajo nivel) ----------------------------------------------
en_sandbox() { sandbox sandbox exec "$sb" bash -c "$1"; }

# =================================================================================
# Mensajes de ayuda: en este bloque solo están los textos de ayuda
# =================================================================================
ayuda() {
  cat <<'FIN'
Uso: factory/factory.sh [--una | --dry-run]

El bucle de la fábrica: lleva los issues por sus fases, una vuelta tras otra.

  (sin opciones)  sin fin: cuando no hay issues, duerme 10 min
  --una           una sola vuelta y termina
  --dry-run       arranque y una vuelta hasta siguiente-fase, sin lanzar el
                  skill de fase ni tocar GitHub. En un issue en Respondido,
                  recoge las respuestas y dice qué skill lanzaría

Se lanza desde la carpeta principal, en la rama de desarrollo y sin cambios.
Un solo bucle a la vez. Ver factory/README.md.
FIN
}

# Todo en una línea: bash lee el script mientras lo ejecuta; así ya ha leído
# hasta el final antes de empezar.
main "$@"; exit
