#!/usr/bin/env bash
# El bucle de la fábrica: lleva los issues por sus fases, una vuelta tras otra.
#
#   factory/factory.sh            sin fin: cuando no hay issues, duerme 10 min
#   factory/factory.sh --una      una sola vuelta y termina
#   factory/factory.sh --dry-run  arranque y una vuelta hasta siguiente-fase,
#                                 sin lanzar el skill de fase ni tocar GitHub
#
# Se lanza desde la carpeta principal, en la rama de desarrollo y sin cambios.
# Ver factory/README.md y factory/formatos.md. Un solo bucle a la vez.
#
# El script está en tres niveles, de arriba abajo:
#   1. Alto nivel: el algoritmo (main, bucle y vuelta).
#   2. Nivel medio: cada paso de la vuelta.
#   3. Bajo nivel: log, efectos sobre GitHub, rutas, git y las herramientas de
#      util/ (github.sh, kanban.sh y sandbox.sh).
# Los textos de los comentarios en el issue están aparte, en «Textos».
set -euo pipefail

ETIQUETA="agente trabajando"
TOPE=30          # vueltas seguidas en un issue antes de pasarlo a Humano
ESPERA=600       # segundos que duerme cuando no hay issues
T_SIGUIENTE=900  # límite de siguiente-fase
T_FUSIONAR=3600  # límite de do-factory-fusionar
T_FASE=7200      # límite de un skill de fase (dentro del sandbox)

# =================================================================================
# 1. Alto nivel
# =================================================================================

main() {
  leer_argumentos "$@"
  preparar_rutas
  log "Arranca el bucle$( ((seco)) && echo ' (--dry-run)')$( ((una)) && echo ' (--una)')"
  comprobar_entorno
  (( seco )) || limpiar_restos
  trap al_salir EXIT
  bucle
}

bucle() {
  local anterior="" vueltas=0
  while true; do
    N=""
    if ! N="$(elegir_issue)"; then
      N=""
      if (( seco || una )); then log "Sin issues disponibles"; exit 0; fi
      log "Sin issues disponibles, duerme 10 min"; sleep "$ESPERA"; continue
    fi
    log "Issue elegido: $(github issue title "$N")"
    [[ "$N" == "$anterior" ]] || { vueltas=0; anterior="$N"; }
    vueltas=$((vueltas + 1))
    if (( vueltas > TOPE && ! seco )); then
      parar_por_tope; vueltas=0; continue
    fi
    marcar_trabajando
    vuelta
    quitar_etiqueta
    (( seco || una )) && exit 0
  done
}

# Una vuelta en el issue N: rama al día, rama de desarrollo traída, decidir la
# fase y hacer lo que toque.
vuelta() {
  preparar_vuelta
  preparar_rama_y_worktree
  if (( ! seco )); then
    traer_desarrollo
    (( en_humano )) && return 0                     # conflicto sin resolver: ya está en Humano
  fi
  decidir_fase
  if (( seco )); then informar_dry_run; return 0; fi
  [[ "$fase" == "Error" ]] && parar "siguiente-fase devuelve Error: $motivo"
  subir_rama_host                                   # el commit de Humano, si lo hay
  comentar "$(texto_fase)"
  case "$fase" in
    Humano)    a_humano "Dudas: falta tu respuesta" "$(texto_dudas)" ;;
    Terminado) verificar_y_entregar ;;
    *)         trabajar_fase; recoger_vuelta ;;
  esac
}

# =================================================================================
# 2. Nivel medio
# =================================================================================

# --- Arranque --------------------------------------------------------------------
comprobar_entorno() {
  local t sk
  for t in gh jq git node claude sbx flock timeout iconv; do
    command -v "$t" >/dev/null || parar "falta la herramienta $t"
  done
  gh auth status >/dev/null 2>&1 || parar "gh no tiene sesión (gh auth login)"
  gh auth status 2>&1 | grep -c "'project'" >/dev/null || parar "la sesión de gh no tiene permiso de proyectos (gh auth refresh -s project)"
  cargar_config
  for sk in $(jq -r '.factory.fases[].skill' <<<"$cfg") do-factory-siguiente-fase do-factory-decidir \
            do-factory-dudas do-factory-cerrar do-factory-fusionar do-factory-conflictos; do
    [[ -f ".claude/skills/$sk/SKILL.md" ]] || parar "no existe el skill $sk"
  done
  [[ "$(git branch --show-current)" == "$rama" ]] || parar "la carpeta principal tiene que estar en $rama"
  [[ -z "$(git status --porcelain)" ]] || parar "la carpeta principal tiene cambios sin commit"
  git fetch -q --prune origin || parar "git fetch falla"
  git show-ref -q --verify "refs/remotes/origin/$rama" || parar "no existe origin/$rama"
  [[ -e /dev/kvm ]] || parar "KVM no está cargado (no existe /dev/kvm)"
  [[ -r /dev/kvm && -w /dev/kvm ]] || parar "el usuario no puede usar /dev/kvm (grupo kvm)"
  sandbox template exists "$plantilla" || parar "no está cargada la plantilla $plantilla (factory/sandbox/construir.sh)"
  factory/tablero.sh --comprobar >/dev/null || parar "el tablero no está bien: lanzar factory/tablero.sh"
  dueno="$(github repo owner)"; REPO="$dueno/$(github repo name)"
  log "Arranque bien: rama $rama, plantilla $plantilla, tablero $tablero"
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
# de Humano y Hecho) y no tienen cambios sin commit: así --una no obliga a crear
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
    kanban item add "$REPO" "$n" >/dev/null
    kanban item set "$REPO" "$n" Status Pendiente
    kanban item set "$REPO" "$n" Agent-ready No
    log "Issue $n añadido al tablero (Pendiente, Agent-ready No)"
  done
}

# --- Elegir el issue -------------------------------------------------------------
# El issue abierto más antiguo con Agent-ready en Yes, de un autor con permiso
# de escritura, sin bloqueos abiertos y que no esté en Humano ni en Hecho.
# Escribe su número; sale con 1 si no hay ninguno.
elegir_issue() {
  local tarjetas n autor
  tarjetas="$(tarjetas)"
  while read -r n autor; do
    [[ -n "$n" ]] || continue
    jq -e --argjson n "$n" 'select(.numero==$n and .agent_ready=="Yes" and .columna!="Humano" and .columna!="Hecho")' \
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
  apuntar_duda "$TOPE vueltas seguidas sin terminar" "el bucle ha hecho $TOPE vueltas seguidas en este issue sin llegar a Terminado. Ver notas.md y los últimos informes."
  a_humano "Tope de vueltas" "$(texto_tope)"
}

# --- Los pasos de la vuelta ------------------------------------------------------
# La rama issue-N (sigue a origin/issue-N) y su worktree, al día con GitHub.
# En --dry-run, un worktree temporal y suelto, sin crear ramas.
preparar_rama_y_worktree() {
  git fetch -q --prune origin
  if (( seco )); then
    WT="$(mktemp -d)/wt"; local base="origin/$rama"
    existe_ref "refs/remotes/origin/issue-$N" && base="origin/issue-$N"
    git worktree add -q --detach "$WT" "$base"
  else
    if ! existe_ref "refs/heads/issue-$N"; then
      if existe_ref "refs/remotes/origin/issue-$N"; then git branch -q "issue-$N" "origin/issue-$N"
      else git branch -q --no-track "issue-$N" "origin/$rama"; subir_rama_principal "issue-$N"
           git fetch -q origin "issue-$N"; fi
    fi
    # La rama sigue a origin/issue-N, no a la de desarrollo (si no, git status confunde)
    git branch -q --set-upstream-to="origin/issue-$N" "issue-$N"
    [[ -d "$WT" ]] || git worktree add -q "$WT" "issue-$N"
    [[ -z "$(git -C "$WT" status --porcelain)" ]] || parar "el worktree $WT tiene cambios sin commit"
    git -C "$WT" merge -q --ff-only "origin/issue-$N" 2>/dev/null || true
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
  if git merge-base --is-ancestor "origin/$rama" "issue-$N"; then return 0; fi
  if git merge-tree --write-tree "issue-$N" "origin/$rama" >/dev/null 2>&1; then
    git -C "$WT" merge -q --no-edit "origin/$rama" || parar "no se puede traer $rama al worktree"
    subir_rama_host
    log "Traída $rama, sin conflictos"
    return 0
  fi
  resolver_conflicto_en_sandbox
}

resolver_conflicto_en_sandbox() {
  asegurar_sandbox
  en_sandbox "git fetch -q origin $rama && git merge -q --no-edit origin/$rama" >/dev/null 2>&1 || true
  log "Conflicto al traer $rama: lanzando /do-factory-fusionar"
  skill_en_marcha="$sb"
  sandbox sandbox exec --timeout "$T_FUSIONAR" "$sb" claude -p "/do-factory-fusionar $carpeta" --dangerously-skip-permissions \
    < /dev/null > "$SES/$ts-$N-fusionar.txt" 2>&1 || true
  skill_en_marcha=""
  if en_sandbox "! git rev-parse -q --verify MERGE_HEAD >/dev/null && git merge-base --is-ancestor origin/$rama HEAD"; then
    log "Conflicto resuelto por do-factory-fusionar"
    sandbox repo push "$sb" "issue-$N" || parar "$(texto_push_fallido)"
    traer_rama_del_remoto || parar "no se puede traer origin/issue-$N al worktree"
    return 0
  fi
  en_sandbox "git merge --abort 2>/dev/null" >/dev/null 2>&1 || true
  sandbox repo push "$sb" "issue-$N" >/dev/null 2>&1 || true
  traer_rama_del_remoto || true
  a_humano "Conflicto: falta tu ayuda" "$(texto_conflicto)"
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
  (cd "$WT" && timeout "$T_SIGUIENTE" claude -p "/do-factory-siguiente-fase $carpeta $actual" --model sonnet \
    --permission-mode default --strict-mcp-config --tools "Read,Grep,Glob,Bash,Edit,Write,Agent,Skill" \
    --allowedTools "Read" "Grep" "Glob" "Agent" "Skill" "Edit(/agents_plans/**)" \
      "Bash(git log:*)" "Bash(git show:*)" "Bash(git diff:*)" "Bash(git status:*)" "Bash(git branch:*)" \
      "Bash(git add:*)" "Bash(git commit:*)" "Bash(gh issue view:*)" "Bash(gh api:*)" "Bash(gh repo view:*)" \
      "Bash(factory/planes-desfasados.sh:*)" < /dev/null > "$salida" 2>&1)
  rc=$?; set -e
  (( rc == 0 )) || parar "siguiente-fase ha salido con $rc (salida en $salida)"
  fase="$(grep -E '^FASE: ' "$salida" | tail -1 | sed 's/^FASE: //; s/[*` ]*$//')"
  motivo="$(grep -E '^MOTIVO: ' "$salida" | tail -1 | sed 's/^MOTIVO: //')"
  [[ -n "$fase" ]] || parar "siguiente-fase no ha devuelto línea FASE (salida en $salida)"
  log "FASE: $fase — $motivo"
}

informar_dry_run() {
  local skill; skill="$(skill_de "$fase")"
  log "--dry-run: lanzaría ${skill:+/$skill }para la fase $fase. Salida completa en $SES/$ts-$N-siguiente-fase.txt"
  git worktree remove --force "$WT"
}

# Terminado: la red de seguridad en un clon limpio. Si pasa, a Humano para que la
# persona lo revise y lo cierre; si falla, se queda en el bucle (la vuelta
# siguiente irá a Depurando con la salida).
verificar_y_entregar() {
  log "Terminado: red de seguridad sobre issue-$N"
  local vlog=".factory/issue-$N/verificar.log" corto; corto="$(git rev-parse --short "issue-$N")"
  if factory/verificar.sh "issue-$N" "$vlog" >/dev/null 2>&1; then
    comentar "$(texto_verificacion "$corto" bien)"
    a_humano "Terminado: falta tu revisión" "$(texto_terminado)"
  else
    comentar "$(texto_verificacion "$corto" falla "$vlog")"
    log "Terminado, pero la red de seguridad falla: sigue en el bucle"
  fi
}

# El skill de la fase, en el sandbox del issue: una unidad de trabajo.
trabajar_fase() {
  local skill rc t0
  skill="$(skill_de "$fase")"
  [[ -n "$skill" ]] || parar "siguiente-fase devuelve una fase que no existe: $fase"
  [[ "$fase" != "$actual" ]] && mover "$fase"
  asegurar_sandbox
  antes="$(sandbox sandbox exec "$sb" git rev-parse HEAD)"
  log "Lanzando /$skill"; t0=$(date +%s)
  set +e; skill_en_marcha="$sb"
  sandbox sandbox exec --timeout "$T_FASE" "$sb" claude -p "/$skill $carpeta \"${motivo//\"/\'}\"" --dangerously-skip-permissions \
    < /dev/null > "$SES/$ts-$N-$skill.txt" 2>&1
  rc=$?; skill_en_marcha=""; set -e
  log "/$skill terminó con $rc en $(( ($(date +%s)-t0)/60 )) min (salida en $SES/$ts-$N-$skill.txt)"
  (( rc == 0 )) || parar "/$skill ha fallado con $rc"
}

# Lo que haya dejado el skill: los cambios sin commit van a un commit aparte, y
# una vuelta sin commits deja uno vacío, para que siguiente-fase lo note.
# Después, push desde el sandbox y la rama al día en el worktree del host. Si el
# push falla, el bucle para: si siguiera, la vuelta siguiente decidiría sin ver
# lo que ha hecho esta.
recoger_vuelta() {
  en_sandbox "if [ -n \"\$(git status --porcelain)\" ]; then git add -A && git commit -q -m '[$fase] restos sin commit'; fi
if [ \"\$(git rev-list --count $antes..HEAD)\" -eq 0 ]; then git commit -q --allow-empty -m '[$fase] sin commits'; fi" \
    || parar "no se puede hacer el commit de los restos en el sandbox $sb"
  sandbox repo push "$sb" "issue-$N" || parar "$(texto_push_fallido)"
  traer_rama_del_remoto || parar "no se puede traer origin/issue-$N al worktree"
  log "Vuelta terminada: $(git -C "$WT" log --oneline -1)"
}

# --- Humano ----------------------------------------------------------------------
# Pasa el issue a Humano con un comentario que menciona a la persona.
a_humano() {
  local titulo="$1" texto="$2"
  comentar "<!-- factory -->
### $titulo
@$dueno, $texto"
  mover Humano; sandbox sandbox rm "$sb" >/dev/null 2>&1 || true
  log "a Humano: $titulo"
}

# Apunta una duda en dudas.md (en el worktree), con commit y push.
apuntar_duda() {
  local pregunta="$1" contexto="$2" f n
  f="$WT/$carpeta/dudas.md"; mkdir -p "$(dirname "$f")"
  [[ -f "$f" ]] || printf '# Dudas\n' > "$f"
  n=$(( $(grep -c '^## D-' "$f" || true) + 1 ))
  printf '\n## D-%02d · %s\n- Estado: [ ]\n- Contexto: %s\n- Respuesta recomendada: revisar las notas y los últimos informes, y decidir si se sigue, se cambia el plan o se cierra.\n- Descartado: nada.\n- Abierto: lo tiene que decidir la persona.\n- Respuesta:\n' \
    "$n" "$pregunta" "$contexto" >> "$f"
  git -C "$WT" add "$carpeta/dudas.md"
  git -C "$WT" commit -q -m "[Humano] $pregunta"
  subir_rama_host
}

# --- El sandbox del issue --------------------------------------------------------
# Crea el sandbox si no existe y le lleva la rama issue-N del host. Solo se
# llama cuando hace falta: antes del skill de fase o para resolver un conflicto.
asegurar_sandbox() {
  if ! sandbox sandbox exists "$sb"; then
    sandbox sandbox create "$sb" "$plantilla" . || parar "no se puede crear el sandbox $sb"
    sandbox repo identity "$sb" factory factory@localhost || parar "no se puede configurar git en el sandbox $sb"
    log "Creado el sandbox $sb"
  fi
  sandbox repo pull-branch "$sb" "issue-$N" || parar "no se puede llevar issue-$N al sandbox"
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
  echo "hay dudas que solo puedes responder tú (en \`$carpeta/dudas.md\`). En el worktree del issue:

\`\`\`
cd $WT
claude      # y dentro: /do-factory-dudas $carpeta
\`\`\`"
}

texto_tope() {
  echo "la fábrica ha hecho $TOPE vueltas seguidas en este issue sin terminarlo. Lo he apuntado en \`$carpeta/dudas.md\`. En el worktree del issue:

\`\`\`
cd $WT
claude      # y dentro: /do-factory-dudas $carpeta
\`\`\`"
}

texto_conflicto() {
  echo "al traer \`$rama\` a \`issue-$N\` hay conflictos que la fábrica no ha sabido resolver (lo que ha visto está en \`notas.md\`). En el worktree del issue:

\`\`\`
cd $WT
claude      # y dentro: /do-factory-conflictos $N
\`\`\`"
}

texto_terminado() {
  echo "la fábrica da este issue por terminado y todas las pruebas pasan en un clon limpio. Antes de fusionarlo en \`$rama\`, revísalo en el worktree del issue y cambia lo que quieras, con commits en \`issue-$N\`:

\`\`\`
cd $WT
claude
\`\`\`

Cuando estés conforme, desde la carpeta principal (\`$R\`, en \`$rama\`):

\`\`\`
claude      # y dentro: /do-factory-cerrar $N
\`\`\`

Trae \`$rama\`, hace \`git merge --squash\` con el mensaje \`feat(#$N): $(github issue title "$N")\`, vuelve a pasar todas las pruebas antes del push y cierra el issue. Si prefieres que la fábrica siga trabajando, el mismo skill te ayuda a devolverlo."
}

# Para el log, no para el issue: el sandbox se conserva con sus commits, y al
# arrancar otra vez el bucle intenta subirlos antes de nada (limpiar_sandboxes).
texto_push_fallido() {
  echo "no se puede subir issue-$N desde el sandbox $sb (sus commits siguen en él; ver git -C $R fetch sandbox-$sb, o arreglarlo y relanzar el bucle)"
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

# --- Argumentos, rutas y configuración --------------------------------------------
leer_argumentos() {
  seco=0; una=0
  local a
  for a in "$@"; do
    case "$a" in
      --dry-run) seco=1 ;;
      --una) una=1 ;;
      -h|--help|help) ayuda; exit 0 ;;
      *) ayuda >&2; exit 2 ;;
    esac
  done
}

preparar_rutas() {
  local raiz; raiz="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
  R="$(git -C "$raiz" worktree list --porcelain | awk 'NR==1 {print $2}')"   # carpeta principal
  cd "$R"
  U="$R/factory/util"
  ESTADO="$HOME/.local/state/factory"; SES="$ESTADO/sesiones"; mkdir -p "$SES"
  LOG="$ESTADO/factory.log"
  N=""; skill_en_marcha=""
}

cargar_config() {
  cfg="$(node --input-type=module -e 'const c=(await import(process.cwd()+"/agents.config.js")).default; console.log(JSON.stringify(c))')" \
    || parar "no se puede leer agents.config.js"
  rama="$(jq -r '.factory.rama // empty' <<<"$cfg")"; [[ -n "$rama" ]] || parar "falta factory.rama en agents.config.js"
  plantilla="$(jq -r '.factory.plantilla // empty' <<<"$cfg")"; [[ -n "$plantilla" ]] || parar "falta factory.plantilla"
  (( $(jq '.factory.verificar | length' <<<"$cfg") > 0 )) || parar "falta factory.verificar"
  tablero="$(jq -r '.factory.tablero // empty' <<<"$cfg")"
}

skill_de() { jq -r --arg f "$1" '.factory.fases[] | select(.nombre==$f) | .skill' <<<"$cfg"; }

# Las variables de la vuelta del issue N.
preparar_vuelta() {
  sb="issue-$N"; WT="$(dirname "$R")/$(basename "$R")-wt-issue-$N"; ts="$(date +%Y%m%d-%H%M%S)"
}

# La carpeta de planes del issue: la que haya en el worktree o, si no hay, la que
# sale del título (sin acentos, en minúsculas y con guiones).
carpeta_issue() {
  local c=""
  [[ -d "$WT" ]] && c="$(cd "$WT" && ls -d agents_plans/"$N"-*/ 2>/dev/null | head -1 || true)"
  c="${c%/}"
  if [[ -z "$c" ]]; then
    c="agents_plans/$N-$(github issue title "$N" | iconv -f utf8 -t ascii//TRANSLIT | tr 'A-Z' 'a-z' | sed -E 's/[^a-z0-9]+/-/g; s/^-|-$//g')"
  fi
  echo "$c"
}

# --- Log y parada ----------------------------------------------------------------
log() { local quien="factory"; [[ -n "$N" ]] && quien="issue-$N"; echo "$(date '+%F %T') [$quien] $*" | tee -a "$LOG"; }
parar() { log "SE PARA: $*"; exit 1; }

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
comentar() { (( seco )) || github comment add "$N" <<<"$1"; }
mover() { (( seco )) || kanban item set "$REPO" "$N" Status "$1"; }
marcar_trabajando() { (( seco )) || github label add "$N" "$ETIQUETA"; }
quitar_etiqueta() { [[ -n "$N" ]] && (( ! seco )) && github label rm "$N" "$ETIQUETA" >/dev/null 2>&1 || true; }

# --- El tablero ------------------------------------------------------------------
# Una línea JSON por issue del tablero: {"numero":N,"columna":"...","agent_ready":"..."}
tarjetas() {
  kanban item ls "$REPO" Status Agent-ready \
    | jq -c '{numero: .number, columna: .fields.Status, agent_ready: .fields["Agent-ready"]}'
}
# Si el issue está en el tablero fuera de Humano y de Hecho.
en_el_bucle() { jq -e --argjson n "$2" 'select(.numero==$n and .columna!="Humano" and .columna!="Hecho")' <<<"$1" >/dev/null; }

# --- Git en el host --------------------------------------------------------------
existe_ref() { git show-ref -q --verify "$1"; }
# Push de issue-N desde el worktree, sin las líneas "remote:". Un fallo no para.
subir_rama_host() { git -C "$WT" push -q origin "issue-$N" 2>&1 | grep -v '^remote:' || true; }
subir_rama_principal() { git push -q origin "$1" 2>&1 | grep -v '^remote:' || true; }
# El worktree al día con origin/issue-N (lo que ha subido el sandbox).
traer_rama_del_remoto() { git fetch -q origin "issue-$N" && git -C "$WT" merge -q --ff-only "origin/issue-$N"; }

# --- Las herramientas de util/ -----------------------------------------------------
github() { "$U/github.sh" "$@"; }
kanban() { KANBAN_OWNER="$dueno" KANBAN_NUMBER="$tablero" "$U/kanban.sh" "$@"; }
sandbox() { "$U/sandbox.sh" "$@"; }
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
                  skill de fase ni tocar GitHub

Se lanza desde la carpeta principal, en la rama de desarrollo y sin cambios.
Un solo bucle a la vez. Ver factory/README.md.
FIN
}

# Todo en una línea: bash lee el script mientras lo ejecuta, y así ya ha leído
# hasta el final antes de empezar.
main "$@"; exit
