#!/usr/bin/env bash
# El bucle de la fábrica: lleva los issues por sus fases, una vuelta tras otra.
# El uso, en ayuda() (al final) o con --help.
# Ver factory/README.md y factory/formatos.md. Un solo bucle a la vez.
#
# El script está en tres niveles, de arriba abajo:
#   1. Alto nivel: el algoritmo (main, bucle y vuelta).
#   2. Nivel medio: cada paso de la vuelta.
#   3. Bajo nivel: lo que solo usa este script (log, sesiones de Claude, git).
#      Lo que comparte con los otros scripts está en lib/comun.sh, y todo lo del
#      issue en GitHub (estado, comentarios, rondas, etiquetas) lo hace
#      lib/issue_manager.sh, con la función issue de lib/comun.sh. Qué issue
#      se coge (el filtro y el orden de preferencia) está en lib/elegir_issue.sh.
# Los textos de los comentarios en el issue están aparte, en «Textos».
#
# Códigos de salida: 0 bien (--run-once, --dry-run o sin issues), 1 se para, 2 uso incorrecto.
set -euo pipefail
shopt -s inherit_errexit

# shellcheck source=lib/comun.sh
source "$(dirname "$0")/lib/comun.sh"
# shellcheck source=lib/elegir_issue.sh
source "$(dirname "$0")/lib/elegir_issue.sh"

readonly TOPE=30          # vueltas seguidas en un issue antes de pasarlo a Humano
readonly ESPERA_DEF=5     # minutos que duerme cuando no hay issues (si no se dice --sleep)
readonly T_SIGUIENTE=900  # límite de siguiente-fase
readonly T_FUSIONAR=3600  # límite de do-factory-fusionar
readonly T_FASE=7200      # límite de un skill de fase (dentro del sandbox)
readonly T_RESPUESTA=1800 # límite de la sesión que aplica las respuestas (cerrar.sh tarda minutos)
readonly ESTADO="$HOME/.local/state/factory"
readonly SES="$ESTADO/sesiones"   # la salida de cada claude -p
readonly LOG="$ESTADO/factory.log"

# Globales. En MAYÚSCULAS, las que no cambian después del arranque: SECO, UNA,
# ESPERA (en minutos) y DRY (leer_argumentos; DRY es "--dry-run" para
# issue_manager.sh, o nada), las de lib/comun.sh (PRINCIPAL, CONFIG, RAMA,
# PLANTILLA, TABLERO, DUENO, REPO) y las de lib/elegir_issue.sh (FILTRO,
# FILTRO_TEXTO). En minúsculas, el estado de la vuelta:
#   N                     el issue en el que está ("" si ninguno)
#   clase                 "respuesta" si la vuelta es de respuesta y "fase" si no (elegir)
#   wt, sb, ts, carpeta   su worktree, su sandbox, la hora de la vuelta y su carpeta de planes
#   vuelta_n              el número de vuelta del issue, para la telemetría (preparar_vuelta)
#   actual, fase, motivo  la columna de antes, la fase que toca y por qué (decidir_fase)
#   antes                 el commit del sandbox antes del skill (trabajar_fase)
#   en_humano             1 si traer_desarrollo lo ha pasado a Humano
#   tipo, no_cuadra       la ronda de la vuelta de respuesta y, si no vale, por qué (recoger_respuestas)
#   skill_en_marcha       el sandbox con un skill corriendo, para pararlo al salir
#   ses_*                 la última sesión de Claude (lanzar_claude)
N=""; skill_en_marcha=""

# =================================================================================
# 1. Alto nivel
# =================================================================================

main() {
  leer_argumentos "$@"
  ir_a_principal
  mkdir -p "$SES"
  log "Arranca el bucle$( ((SECO)) && echo ' (--dry-run)')$( ((UNA)) && echo ' (--run-once)')$(
    [[ -n "$FILTRO_TEXTO" ]] && echo " (solo $FILTRO_TEXTO)")"
  comprobar_entorno
  (( SECO )) || limpiar_restos
  trap al_salir EXIT
  bucle
}

bucle() {
  local anterior="" vueltas=0 sin
  while true; do
    N=""
    asegurar_daemon
    sincronizar
    if ! elegir; then
      sin="Sin issues disponibles${FILTRO_TEXTO:+ (solo $FILTRO_TEXTO)}"
      if (( SECO || UNA )); then log "$sin"; exit 0; fi
      log "$sin, duerme $ESPERA min"; sleep "$(( ESPERA * 60 ))"; continue
    fi
    log "Issue elegido: $(issue titulo "$N")$([[ "$clase" == respuesta ]] && echo ' (Respondido)')"
    if [[ "$clase" == respuesta ]]; then              # no cuenta para el tope
      issue trabajando "$N" "${DRY[@]}"
      vuelta_respuesta
      issue libre "$N" "${DRY[@]}"
      (( SECO || UNA )) && exit 0
      continue
    fi
    [[ "$N" == "$anterior" ]] || { vueltas=0; anterior="$N"; }
    vueltas=$((vueltas + 1))
    if (( vueltas > TOPE && ! SECO )); then
      parar_por_tope; vueltas=0; continue
    fi
    issue trabajando "$N" "${DRY[@]}"
    vuelta
    issue libre "$N" "${DRY[@]}"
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
  issue comentar "$N" "${DRY[@]}" <<<"$(texto_fase)"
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
    issue comentar "$N" "${DRY[@]}" <<<"$(texto_no_recogida)"; issue mover "$N" Humano "${DRY[@]}"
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
  asegurar_daemon
  sandbox template exists "$PLANTILLA" || falla "no está cargada la plantilla $PLANTILLA (factory/sandbox/construir.sh)"
  factory/tablero.sh --comprobar >/dev/null || falla "el tablero no está bien: lanzar factory/tablero.sh"
  cargar_repo
  log "Arranque bien: rama $RAMA, plantilla $PLANTILLA, tablero $TABLERO"
}

# Con un solo bucle, todo lo que quede de una ejecución anterior es un resto de
# una caída: issues marcados con un agente trabajando y sandboxes. Los issues
# que todavía no tienen estado los coge sincronizar, en cada vuelta.
limpiar_restos() {
  local libres n
  issue preparar
  libres="$(issue liberar-todos)"
  for n in $libres; do log "Limpieza: el issue $n ya no está marcado con un agente trabajando"; done
  limpiar_sandboxes
}

# Los sandboxes issue-N se conservan si el issue sigue en el bucle (abierto, fuera
# de Backlog, Humano, Respondido y Hecho) y no tienen cambios sin commit: así --run-once no obliga a crear
# uno nuevo en cada vuelta. Antes se sube su rama, por si tenía commits sin subir.
limpiar_sandboxes() {
  local estados lista s n e
  lista="$(sandboxes_fabrica)" || falla "no se pueden listar los sandboxes de la fábrica"
  estados="$(issue estados)"
  for s in $lista; do
    if [[ "$s" == issue-* ]]; then
      sandbox repo push "$s" "$s" >/dev/null 2>&1 || true
      n="${s#issue-}"
      e="$(awk -v n="$n" '$1 == n { sub(/^[0-9]+ /, ""); print; exit }' <<<"$estados")"
      if [[ -n "$e" ]] && en_el_bucle "$e" \
        && issue abierto "$n" 2>/dev/null \
        && sandbox repo is-clean "$s" >/dev/null 2>&1; then
        log "Limpieza: se conserva el sandbox $s"; continue
      fi
    fi
    sandbox sandbox rm "$s" >/dev/null 2>&1 || true; log "Limpieza: destruido el sandbox $s"
  done
}

# --- En cada vuelta ----------------------------------------------------------------
# Los issues nuevos entran en Backlog y el issue status de GitHub se pone al día
# con lo que ha movido la persona (de Backlog a Pendiente, de Humano a
# Respondido). No para el bucle: si falla, se apunta y se sigue.
sincronizar() {
  local salida l rc=0
  salida="$(issue sincronizar "${DRY[@]}" 2>&1)" || rc=$?
  if [[ -n "$salida" ]]; then while IFS= read -r l; do log "$l"; done <<<"$salida"; fi
  (( rc == 0 )) || log "AVISO: issue sincronizar ha salido con $rc"
}

# --- Elegir el issue -------------------------------------------------------------
# elegir_issue de lib/elegir_issue.sh, con lo que cuenta por stderr en el log.
# Deja el issue en N y la clase de vuelta en clase; sale con ≠ 0 si no hay ninguno.
elegir() {
  local err eleccion rc=0 l
  err="$(mktemp)"
  eleccion="$(elegir_issue 2>"$err")" || rc=$?
  while IFS= read -r l; do log "$l"; done < "$err"; rm -f "$err"
  (( rc == 0 )) || return 1
  read -r N clase <<<"$eleccion"
}

# Demasiadas vueltas seguidas en el mismo issue: se apunta como duda y a Humano.
parar_por_tope() {
  preparar_vuelta
  carpeta="$(carpeta_issue "$wt")" || falla "no se puede calcular la carpeta de planes del issue"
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
  carpeta="$(carpeta_issue "$wt")" || falla "no se puede calcular la carpeta de planes del issue"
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
  lanzar_claude fusionar - sandbox sandbox exec --timeout "$T_FUSIONAR" "$sb" \
    claude -p "/do-factory-fusionar $carpeta" --model opus --dangerously-skip-permissions --output-format json
  skill_en_marcha=""
  log "do-factory-fusionar terminó con $ses_rc ($(ficheros_sesion))"
  apuntar_sesion Fusionando fusionar sandbox || true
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
  actual="$(issue estado "$N")"
  log "siguiente-fase ($carpeta, ahora en $actual)"
  lanzar_claude siguiente-fase "$wt" timeout "$T_SIGUIENTE" \
    claude -p "/do-factory-siguiente-fase $carpeta $actual" --model sonnet --output-format json \
    --permission-mode default --strict-mcp-config --tools "Read,Grep,Glob,Bash,Edit,Write,Agent,Skill" \
    --allowedTools "Read" "Grep" "Glob" "Agent" "Skill" "Edit(/agents_plans/**)" \
      "Bash(git log:*)" "Bash(git show:*)" "Bash(git diff:*)" "Bash(git status:*)" "Bash(git branch:*)" \
      "Bash(git add:*)" "Bash(git commit:*)" \
      "Bash(factory/lib/issue_manager.sh leer $N)" "Bash(factory/lib/issue_manager.sh comentarios $N)" \
      "Bash(factory/planes-desfasados.sh:*)"
  fase="$(grep -E '^FASE: ' "$ses_txt" 2>/dev/null | tail -1 | sed 's/^FASE: //; s/[*` ]*$//' || true)"
  motivo="$(grep -E '^MOTIVO: ' "$ses_txt" 2>/dev/null | tail -1 | sed 's/^MOTIVO: //' || true)"
  # La fase de su línea: la que ha elegido o, si ha fallado, Error
  local fase_linea="$fase" sin=""
  fase_conocida "$fase" || sin="sin FASE"
  if (( ses_rc != 0 )) || [[ -n "$sin" ]]; then fase_linea="Error"; fi
  (( SECO )) || apuntar_sesion "$fase_linea" siguiente-fase host "$sin" || true
  (( ses_rc == 0 )) || falla "siguiente-fase ha salido con $ses_rc ($(ficheros_sesion))"
  [[ -n "$fase" ]] || falla "siguiente-fase no ha devuelto línea FASE ($(ficheros_sesion))"
  log "FASE: $fase — $motivo"
}

# --- La vuelta de respuesta ------------------------------------------------------
# recoger_respuestas FICHERO: la ronda vigente y lo respondido después, según
# issue_manager.sh (que la ronda sea de este issue y que la hayan editado solo
# cuentas con permiso). Aquí se comprueba lo de la fábrica: que su SHA sea HEAD
# de issue-N y que exista el skill de su tipo. Escribe en FICHERO lo respondido
# (formatos.md, «Responder desde GitHub») y deja el tipo en $tipo o, si la ronda
# no vale, el motivo en $no_cuadra. No interpreta las respuestas: eso es del
# skill. Solo lee GitHub: también se hace en --dry-run.
recoger_respuestas() {
  local f="$1" json rc=0 sha
  tipo=""; no_cuadra=""
  json="$(issue respuesta "$N")" || rc=$?
  if (( rc == 1 )); then no_cuadra="$json"; return 0; fi
  (( rc == 0 )) || falla "no se puede leer la ronda del issue (issue respuesta sale con $rc)"
  tipo="$(jq -r .tipo <<<"$json")"; sha="$(jq -r .sha <<<"$json")"
  if [[ "$sha" != "$(git -C "$wt" rev-parse HEAD)" ]]; then
    no_cuadra="la rama issue-$N ha cambiado desde la ronda (era ${sha:0:7} y ahora es $(git -C "$wt" rev-parse --short HEAD))"
  elif [[ ! -f "$wt/.claude/skills/do-factory-$tipo/SKILL.md" ]]; then no_cuadra="no existe el skill do-factory-$tipo"
  fi
  [[ -z "$no_cuadra" ]] || return 0

  mkdir -p "$(dirname "$f")"
  {
    printf -- '- tipo: %s\n- issue: %s\n- carpeta: %s\n- sha: %s\n- comentario: %s\n\n' \
      "$tipo" "$N" "$carpeta" "$sha" "$(jq -r .url <<<"$json")"
    printf '## Comentario de la ronda\n%s\n\n## Comentarios posteriores\n' "$(jq -r .texto <<<"$json")"
    if jq -e '.comentarios | length > 0' <<<"$json" >/dev/null; then
      jq -r '.comentarios[] | "### \(.fecha) · \(.autor)\n\(.texto)\n"' <<<"$json"
    else
      echo "Ninguno."
    fi
  } > "$f"
}

# aplicar_respuestas FICHERO: do-factory-<tipo> --respuestas, en el worktree del
# host, con una lista cerrada de permisos. Para el bucle si la sesión falla o no
# devuelve la línea HUMANO.
aplicar_respuestas() {
  local f="$1" linea sin="" abierto=0 IM=factory/lib/issue_manager.sh
  log "Lanzando /do-factory-$tipo --respuestas"
  # FACTORY_VUELTA llega al Bash de la sesión: cerrar.sh la usa para su telemetría
  lanzar_claude "$tipo-respuestas" "$wt" env FACTORY_VUELTA="$vuelta_n" timeout "$T_RESPUESTA" \
    claude -p "/do-factory-$tipo --respuestas $f" --model opus --output-format json \
    --permission-mode default --strict-mcp-config --tools "Read,Grep,Glob,Bash,Edit,Write" \
    --allowedTools "Read" "Grep" "Glob" "Edit(/agents_plans/**)" "Edit(/.factory/**)" \
      "Bash(git log:*)" "Bash(git show:*)" "Bash(git diff:*)" "Bash(git status:*)" "Bash(git rev-parse:*)" \
      "Bash(git branch --show-current)" "Bash(git add:*)" "Bash(git commit:*)" \
      "Bash(git push origin issue-$N)" "Bash(git push -q origin issue-$N)" \
      "Bash($IM leer $N)" "Bash($IM comentarios $N)" "Bash($IM persona)" "Bash($IM estado $N)" \
      "Bash($IM mover $N Pendiente)" "Bash($IM mover $N Humano)" \
      "Bash($IM comentar $N --fichero:*)" "Bash($IM abrir-ronda $N conflictos:*)" \
      "Bash(factory/cerrar.sh $N)" "Bash(factory/cerrar.sh $N --descartar)"
  # shellcheck disable=SC2016  # las comillas invertidas son del markdown, no de bash
  linea="$(awk 'NF { l = $0 } END { print l }' "$ses_txt" 2>/dev/null | sed 's/^[*` ]*//; s/[*` ]*$//' || true)"
  [[ "$linea" =~ ^HUMANO:\ (Pendiente|Humano|Cerrado)$ ]] || sin="sin HUMANO"
  apuntar_sesion Respondido "$tipo-respuestas" host "$sin" || true
  # Si el issue ha quedado cerrado, «Cerrado» se completa con esta sesión, aunque
  # la sesión haya acabado mal (cerrar.sh le borra la carpeta en la que corre).
  issue abierto "$N" 2>/dev/null || abierto=$?
  if (( abierto > 1 )); then
    log "telemetría: no se puede leer el estado del issue; no se completa «Cerrado»"
  elif (( abierto == 1 )); then
    [[ "$linea" == "HUMANO: Cerrado" ]] \
      || log "AVISO: el issue está cerrado, pero la sesión no ha terminado con HUMANO: Cerrado (${linea:-sin línea})"
    completar_cerrado || log "telemetría: no se ha podido completar «Cerrado» con la sesión de respuesta"
  fi
  (( ses_rc == 0 )) || falla "/do-factory-$tipo --respuestas ha salido con $ses_rc ($(ficheros_sesion))"
  [[ -z "$sin" ]] || falla "/do-factory-$tipo --respuestas no ha terminado con la línea HUMANO ($(ficheros_sesion))"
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
  local vlog=".factory/issue-$N/verificar.log" corto ini fin rc=0; corto="$(git rev-parse --short "issue-$N")"
  ini="$(ahora_ms)" || ini=""
  factory/verificar.sh "issue-$N" "$vlog" >/dev/null 2>&1 || rc=$?
  fin="$(ahora_ms)" || fin=""
  if [[ -n "$ini" && -n "$fin" ]]; then
    apuntar_red "$N" "$vuelta_n" Terminado "$ini" "$((fin - ini))" "$rc" false \
      || log "telemetría: no se ha podido apuntar la red de seguridad"
  else
    log "telemetría: no se ha podido medir la red de seguridad"
  fi
  if (( rc == 0 )); then
    issue comentar "$N" "${DRY[@]}" <<<"$(texto_verificacion "$corto" bien)"
    a_humano cerrar "Terminado: falta tu revisión" "$(texto_terminado)"
  else
    issue comentar "$N" "${DRY[@]}" <<<"$(texto_verificacion "$corto" falla "$vlog")"
    log "Terminado, pero la red de seguridad falla: sigue en el bucle"
  fi
}

# El skill de la fase, en el sandbox del issue: una unidad de trabajo.
trabajar_fase() {
  local skill
  skill="$(skill_de "$fase")"
  [[ -n "$skill" ]] || falla "siguiente-fase devuelve una fase que no existe: $fase"
  [[ "$fase" != "$actual" ]] && issue mover "$N" "$fase" "${DRY[@]}"
  asegurar_sandbox
  antes="$(sandbox sandbox exec "$sb" git rev-parse HEAD)"
  log "Lanzando /$skill"
  skill_en_marcha="$sb"
  lanzar_claude "$skill" - sandbox sandbox exec --timeout "$T_FASE" "$sb" \
    claude -p "/$skill $carpeta \"${motivo//\"/\'}\"" --dangerously-skip-permissions --model opus --output-format json
  skill_en_marcha=""
  log "/$skill terminó con $ses_rc en $(( ${ses_duracion_ms:-0} / 60000 )) min ($(ficheros_sesion))"
  apuntar_sesion "$fase" "$skill" sandbox || true
  (( ses_rc == 0 )) || falla "/$skill ha fallado con $ses_rc"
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
# a_humano TIPO TÍTULO TEXTO: abre una ronda de Humano (formatos.md, «Los
# comentarios de Humano»), que pasa el issue a Humano, y borra el sandbox. TIPO
# es el sufijo del skill que aplicará las respuestas (do-factory-TIPO), y la
# ronda vale mientras HEAD de issue-N sea el de ahora, que ya está subido.
a_humano() {
  local tipo="$1" titulo="$2" texto="$3"
  issue abrir-ronda "$N" "$tipo" "$(git -C "$wt" rev-parse HEAD)" "$titulo" "${DRY[@]}" <<<"$texto"
  sandbox sandbox rm "$sb" >/dev/null 2>&1 || true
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

# --- El daemon de sbx --------------------------------------------------------------
# Cuando sbx se actualiza, todas sus órdenes fallan hasta reiniciar el daemon. Se
# reinicia aquí, al empezar cada vuelta, cuando ningún sandbox de la fábrica está
# trabajando. Para todos los sandboxes, también los que no son de la fábrica; los
# issue-N que se conservan arrancan solos con el siguiente sbx exec.
asegurar_daemon() {
  local r rc=0
  if (( SECO )); then
    sandbox daemon check || rc=$?
    (( rc == 1 )) && log "(--dry-run) sbx se ha actualizado: haría falta reiniciar su daemon"
    (( rc <= 1 )) || falla "el daemon de sbx no funciona"
    return 0
  fi
  r="$(sandbox daemon ensure)" || falla "el daemon de sbx no funciona"
  [[ "$r" == restarted ]] && log "sbx se ha actualizado: reiniciado su daemon (se han parado todos los sandboxes)"
  return 0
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
  echo "### Fase: $fase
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

**Mensaje de la fusión**: \`feat(#$N): $(issue titulo "$N")\`. Al cerrar, se trae \`$RAMA\`, se hace \`git merge --squash\`, se vuelven a pasar todas las pruebas antes del push y se cierra el issue.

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
  echo "### Respuesta no recogida
@$DUENO, no he recogido tus respuestas: $no_cuadra. Si ya lo has resuelto con Claude, o la ronda ya no vale, mueve la tarjeta a **Pendiente**: la fábrica seguirá y, si hace falta, abrirá una ronda nueva."
}

# Para el log, no para el issue: el sandbox se conserva con sus commits, y al
# arrancar otra vez el bucle intenta subirlos antes de nada (limpiar_sandboxes).
texto_push_fallido() {
  echo "no se puede subir issue-$N desde el sandbox $sb (sus commits siguen en él; ver git -C $PRINCIPAL fetch sandbox-$sb, o arreglarlo y relanzar el bucle)"
}

# texto_verificacion <commit> bien|falla [<log>]
texto_verificacion() {
  echo "### Verificación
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
  SECO=0; UNA=0; DRY=(); ESPERA="$ESPERA_DEF"
  while (( $# )); do
    case "$1" in
      --dry-run) SECO=1; DRY=(--dry-run); shift ;;
      --run-once) UNA=1; shift ;;
      --sleep)
        if [[ ! "${2:-}" =~ ^[0-9]+$ ]] || (( 10#$2 == 0 )); then
          uso "--sleep necesita los minutos (un número mayor que 0)"
        fi
        ESPERA=$(( 10#$2 )); shift 2 ;;
      -i|--issue-filter)
        [[ -n "${2:-}" ]] || uso "$1 necesita un número de issue o una cuenta de GitHub"
        leer_filtro "$2" || uso "$1: no es un número de issue ni una cuenta de GitHub: $2"
        shift 2 ;;
      -h|--help|help) ayuda; exit 0 ;;
      *) uso "opción desconocida: $1" ;;
    esac
  done
  readonly SECO UNA DRY ESPERA FILTRO FILTRO_TEXTO
}
uso() { echo "factory.sh: $*" >&2; ayuda >&2; exit 2; }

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

# Si FASE es una que puede devolver siguiente-fase: una de factory.fases, Humano,
# Terminado o Error.
fase_conocida() { [[ "$1" =~ ^(Humano|Terminado|Error)$ || -n "$1" && -n "$(skill_de "$1")" ]]; }

# Las variables de la vuelta del issue N. El número de vuelta se calcula una
# sola vez: todas las sesiones de la vuelta llevan el mismo.
preparar_vuelta() {
  sb="issue-$N"; wt="$(ruta_worktree "$N")"; ts="$(date +%Y%m%d-%H%M%S)"
  vuelta_n="$(siguiente_vuelta "$N")" || vuelta_n=1
  [[ "$vuelta_n" =~ ^[0-9]+$ ]] || vuelta_n=1
}

# --- Las sesiones de Claude y su telemetría --------------------------------------
# lanzar_claude NOMBRE DIR ORDEN...: lanza ORDEN... (entera: timeout o sandbox
# exec, claude -p y --output-format json) en DIR ("-": sin cambiar de carpeta),
# con stdout en $SES/$ts-$N-NOMBRE.json y stderr en .err. Del último objeto
# type == "result" de stdout (suelto o en un array), su .result va al .txt; si no
# hay, el .json entero. Deja en globales:
#   ses_rc                         el código de salida (124: timeout)
#   ses_inicio, ses_inicio_ms      la fecha de inicio y sus milisegundos (de la misma lectura del reloj)
#   ses_duracion_ms                lo que ha esperado el bucle
#   ses_json, ses_err, ses_txt     los ficheros
#   ses_obj                        el objeto "result" ("" si no hay)
# Nunca para el bucle. Se llama sin $(...) (se perderían las globales) y sin ||.
lanzar_claude() {
  local nombre="$1" dir="$2" fin=""; shift 2
  ses_rc=0; ses_inicio=""; ses_inicio_ms=""; ses_duracion_ms=""; ses_obj=""
  ses_json="$SES/$ts-$N-$nombre.json"; ses_err="$SES/$ts-$N-$nombre.err"; ses_txt="$SES/$ts-$N-$nombre.txt"
  ses_inicio_ms="$(ahora_ms)" || ses_inicio_ms=""
  if [[ -n "$ses_inicio_ms" ]]; then ses_inicio="$(fecha_de_ms "$ses_inicio_ms")" || ses_inicio=""; fi
  # Con "-" no hay cd: cd - iría a $OLDPWD. Con DIR, && como antes: si el cd
  # falla, no se lanza nada (en la subshell no actúa set -e, está antes de un ||).
  if [[ "$dir" == - ]]; then
    "$@" < /dev/null > "$ses_json" 2> "$ses_err" || ses_rc=$?
  else
    (cd "$dir" && "$@") < /dev/null > "$ses_json" 2> "$ses_err" || ses_rc=$?
  fi
  fin="$(ahora_ms)" || fin=""
  if [[ -n "$ses_inicio_ms" && -n "$ses_inicio" && -n "$fin" ]]; then
    ses_duracion_ms=$(( fin - ses_inicio_ms ))
  else
    ses_inicio_ms=""                                # apuntar_sesion no apuntará nada
  fi
  ses_obj="$(jq -cR 'fromjson? | (if type == "array" then .[] else . end) | objects | select(.type == "result")' \
    < "$ses_json" 2>/dev/null | tail -1)" || ses_obj=""
  if [[ -n "$ses_obj" ]]; then
    jq -r '.result // empty' <<<"$ses_obj" > "$ses_txt" 2>/dev/null || true
  else
    cat "$ses_json" > "$ses_txt" 2>/dev/null || true
  fi
}

# Los ficheros de la última sesión, para los mensajes.
ficheros_sesion() {
  local s="salida en $ses_txt y $ses_json"
  if [[ -s "$ses_err" ]]; then s+=", errores en $ses_err"; fi
  echo "$s"
}

# apuntar_sesion FASE SESION DONDE [SALIDA]: la línea de la última sesión en el
# jsonl del issue (formatos.md, «Telemetría»). SALIDA es lo que ha visto quien
# parsea ("sin FASE", "sin HUMANO"; vacío si la salida vale): solo cuenta si el
# subtype es success. Nunca para el bucle: se llama con || true y cada paso que
# falla se apunta en el log.
apuntar_sesion() {
  local fase="$1" sesion="$2" donde="$3" salida="${4:-}" linea
  [[ -n "$ses_inicio_ms" ]] || { log "telemetría: no se apunta $sesion: no se ha podido medir"; return 0; }
  # El objeto, por stdin: vacío no vale para --argjson, y puede ser grande
  linea="$(jq -c --argjson issue "$N" --argjson vuelta "$vuelta_n" --arg fase "$fase" --arg sesion "$sesion" \
      --arg donde "$donde" --arg fecha "$ses_inicio" --argjson inicio "$ses_inicio_ms" \
      --argjson dur "$ses_duracion_ms" --argjson rc "$ses_rc" --arg salida "$salida" '
    (if type == "object" then . else null end) as $o
    | ($o.subtype // null) as $st
    | (if $rc == 124 then "timeout"
       elif $o == null then "sin JSON"
       elif $st != "success" then ($st // "sin subtype")
       elif $salida != "" then $salida
       else "success" end) as $res
    | {fecha: $fecha, inicio_ms: $inicio, issue: $issue, vuelta: $vuelta, fase: $fase,
       sesion: $sesion, donde: $donde, session_id: ($o.session_id // null),
       rc: $rc, resultado: $res,
       error: ($o == null or $res == "timeout" or ($salida != "" and $res == $salida) or $o.is_error == true),
       duracion_ms: $dur, duracion_claude_ms: ($o.duration_ms // null), duracion_api_ms: ($o.duration_api_ms // null),
       turnos: ($o.num_turns // null),
       tokens: (if $o == null then null else
         {entrada: ($o.usage.input_tokens // null), salida: ($o.usage.output_tokens // null),
          cache_leida: ($o.usage.cache_read_input_tokens // null),
          cache_escrita: ($o.usage.cache_creation_input_tokens // null),
          razonamiento: ($o.usage.output_tokens_details.thinking_tokens // null)} end),
       modelos: (if ($o.modelUsage | type) == "object" then
         ($o.modelUsage | map_values({coste_usd: (.costUSD // null), entrada: (.inputTokens // null),
           salida: (.outputTokens // null), cache_leida: (.cacheReadInputTokens // null),
           cache_escrita: (.cacheCreationInputTokens // null)})) else null end),
       coste_usd: ($o.total_cost_usd // null),
       subagentes: ($o.subagent_stats.spawned // null),
       permisos_denegados: (if ($o.permission_denials | type) == "array" then ($o.permission_denials | length) else null end)}
  ' <<<"${ses_obj:-null}")" || { log "telemetría: no se puede armar la línea de $sesion"; return 0; }
  anadir_linea "$N" "$linea" || { log "telemetría: no se puede escribir la línea de $sesion"; return 0; }
}

# Después de una sesión de respuesta que ha cerrado el issue: vuelve a generar
# el bloque de telemetría (ya con esa sesión) y lo cambia en el comentario
# «Cerrado» que ha publicado cerrar.sh. Se llama con ||, así que cada paso se
# comprueba a mano: si algo falla, el comentario se queda como estaba.
completar_cerrado() {
  local c id texto bloque nuevo
  [[ -n "$ses_inicio" ]] || return 1
  c="$(issue ultimo "$N" Cerrado --desde "$ses_inicio")" \
    || { log "telemetría: no hay un comentario «Cerrado» de esta sesión"; return 1; }
  id="$(jq -r '.id' <<<"$c")" || return 1
  [[ "$id" =~ ^[0-9]+$ ]] || return 1
  texto="$(jq -r '.texto' <<<"$c")" || return 1
  bloque="$(factory/telemetria.sh "$N" "$carpeta")" || return 1
  [[ "$bloque" == "<!-- factory:telemetria -->"* ]] || return 1
  # Desde la marca hasta el final, el bloque nuevo; sin marca, al final
  nuevo="$(jq -rn --arg t "$texto" --arg b "$bloque" '($t | split("<!-- factory:telemetria -->")[0] | sub("\\s+$"; "")) + "\n\n" + $b')" \
    || return 1
  [[ "$nuevo" == "### Cerrado"* && "$nuevo" == *"<!-- factory:telemetria -->"* ]] || return 1
  issue editar "$id" <<<"$nuevo" || return 1
  log "telemetría: «Cerrado» completado con la sesión de respuesta"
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
  if [[ -n "$N" ]]; then issue libre "$N" "${DRY[@]}" >/dev/null 2>&1 || true; fi
}
matar_hijos() { local p; for p in $(pgrep -P "$1" 2>/dev/null); do matar_hijos "$p"; kill -TERM "$p" 2>/dev/null || true; done; }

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
Uso: factory/factory.sh [--run-once | --dry-run] [--sleep MIN] [-i|--issue-filter N|LOGIN]

El bucle de la fábrica: lleva los issues por sus fases, una vuelta tras otra.

  (sin opciones)  sin fin: cuando no hay issues, duerme 5 min
  --run-once      una sola vuelta y termina
  --dry-run       arranque y una vuelta hasta siguiente-fase, sin lanzar el
                  skill de fase ni tocar GitHub. En un issue en Respondido,
                  recoge las respuestas y dice qué skill lanzaría
  --sleep MIN     los minutos que duerme cuando no hay issues (por defecto, 5)
  -i, --issue-filter N|LOGIN
                  solo coge el issue N, o (si no es un número) los issues cuyo
                  autor es la cuenta de GitHub LOGIN. Los demás requisitos
                  (fuera de Backlog, autor con permiso, sin bloqueos) siguen

Se lanza desde la carpeta principal, en la rama de desarrollo y sin cambios.
Un solo bucle a la vez. Ver factory/README.md.
FIN
}

# Todo en una línea: bash lee el script mientras lo ejecuta; así ya ha leído
# hasta el final antes de empezar.
main "$@"; exit
