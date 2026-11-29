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
set -euo pipefail

seco=0; una=0
for a in "$@"; do
  case "$a" in
    --dry-run) seco=1 ;;
    --una) una=1 ;;
    *) echo "Uso: $0 [--una | --dry-run]" >&2; exit 2 ;;
  esac
done

raiz="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"
R="$(git -C "$raiz" worktree list --porcelain | awk 'NR==1 {print $2}')"   # carpeta principal
cd "$R"
ESTADO="$HOME/.local/state/factory"; SES="$ESTADO/sesiones"; mkdir -p "$SES"
LOG="$ESTADO/factory.log"
ETIQUETA="agente trabajando"
TOPE=30
N=""

log() { local quien="factory"; [[ -n "$N" ]] && quien="issue-$N"; echo "$(date '+%F %T') [$quien] $*" | tee -a "$LOG"; }
parar() { log "SE PARA: $*"; exit 1; }
config() { node --input-type=module -e 'const c=(await import(process.cwd()+"/agents.config.js")).default; console.log(JSON.stringify(c))'; }

# --- Arranque --------------------------------------------------------------------
log "Arranca el bucle$( ((seco)) && echo ' (--dry-run)')$( ((una)) && echo ' (--una)')"
for t in gh jq git node claude sbx flock timeout iconv; do
  command -v "$t" >/dev/null || parar "falta la herramienta $t"
done
gh auth status >/dev/null 2>&1 || parar "gh no tiene sesión (gh auth login)"
gh auth status 2>&1 | grep -c "'project'" >/dev/null || parar "la sesión de gh no tiene permiso de proyectos (gh auth refresh -s project)"
cfg="$(config)" || parar "no se puede leer agents.config.js"
rama="$(jq -r '.factory.rama // empty' <<<"$cfg")"; [[ -n "$rama" ]] || parar "falta factory.rama en agents.config.js"
plantilla="$(jq -r '.factory.plantilla // empty' <<<"$cfg")"; [[ -n "$plantilla" ]] || parar "falta factory.plantilla"
(( $(jq '.factory.verificar | length' <<<"$cfg") > 0 )) || parar "falta factory.verificar"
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
sbx template ls 2>/dev/null | awk '{print $1":"$2}' | grep -c "/${plantilla}$\|^${plantilla}$" >/dev/null \
  || parar "no está cargada la plantilla $plantilla (factory/sandbox/construir.sh)"
factory/tablero.sh --comprobar >/dev/null || parar "el tablero no está bien: lanzar factory/tablero.sh"
dueno="$(gh repo view --json owner --jq .owner.login)"
log "Arranque bien: rama $rama, plantilla $plantilla, tablero $(jq -r .factory.tablero <<<"$cfg")"

if (( ! seco )); then
  gh label create "$ETIQUETA" --color D93F0B --force \
    --description "Hay un agente de la fábrica trabajando en este issue ahora mismo" >/dev/null
  # Limpieza: con un solo bucle, toda etiqueta es un resto de una caída. Los sandboxes
  # issue-N se conservan si el issue sigue en el bucle (abierto, fuera de Humano y Hecho)
  # y no tienen cambios sin commit: así --una no obliga a crear uno nuevo en cada vuelta.
  for n in $(gh issue list --label "$ETIQUETA" --state all --json number --jq '.[].number'); do
    gh issue edit "$n" --remove-label "$ETIQUETA" >/dev/null; log "Limpieza: quitada la etiqueta del issue $n"
  done
  tablero_ini="$(factory/tablero.sh --listar)"
  for sb in $(sbx ls 2>/dev/null | awk 'NR>1 {print $1}' | grep -E '^(issue|verificar|cierre)-' || true); do
    if [[ "$sb" == issue-* ]]; then
      sbx exec "$sb" bash -c "cd '$R' && git push -q origin '$sb'" >/dev/null 2>&1 || true
      n="${sb#issue-}"
      if [[ "$(gh issue view "$n" --json state --jq .state 2>/dev/null)" == "OPEN" ]] \
        && jq -e --argjson n "$n" 'select(.numero==$n and .columna!="Humano" and .columna!="Hecho")' <<<"$tablero_ini" >/dev/null \
        && sbx exec "$sb" bash -c "cd '$R' && [ -z \"\$(git status --porcelain)\" ]" >/dev/null 2>&1; then
        log "Limpieza: se conserva el sandbox $sb"; continue
      fi
    fi
    sbx rm --force "$sb" >/dev/null 2>&1 || true; log "Limpieza: destruido el sandbox $sb"
  done
  for n in $(gh issue list --state open --json number --jq '.[].number'); do
    out="$(factory/tablero.sh --anadir "$n")"; [[ -z "$out" ]] || log "$out"
  done
fi

# --- Funciones de una vuelta -----------------------------------------------------
comentar() { (( seco )) || gh issue comment "$N" --body "$1" >/dev/null; }
mover() { (( seco )) || factory/tablero.sh --mover "$N" "$1" >/dev/null; }
en_sb() { sbx exec "$sb" bash -c "cd '$R' && $1"; }
destruir_sb() { sbx ls | awk '{print $1}' | grep -cx "$sb" >/dev/null && sbx rm --force "$sb" >/dev/null 2>&1 || true; }
quitar_etiqueta() { [[ -n "$N" ]] && (( ! seco )) && gh issue edit "$N" --remove-label "$ETIQUETA" >/dev/null 2>&1 || true; }
# Al salir (también con kill o Ctrl+C), matar todos los descendientes: si no, el subshell
# de siguiente-fase y su claude -p siguen vivos. Lo que corre dentro del sandbox no muere
# al matar sbx exec, así que si había un skill en marcha se para el sandbox.
matar_hijos() { local p; for p in $(pgrep -P "$1" 2>/dev/null); do matar_hijos "$p"; kill -TERM "$p" 2>/dev/null || true; done; }
skill_en_marcha=""
al_salir() {
  matar_hijos $$
  [[ -n "$skill_en_marcha" ]] && sbx stop "$skill_en_marcha" >/dev/null 2>&1
  quitar_etiqueta
}
trap al_salir EXIT

# Si el autor del issue puede escribir en el repositorio. El repositorio es
# público: cualquiera puede abrir un issue y editar su cuerpo cuando quiera,
# también después de que la persona lo ponga en Agent-ready. Con permiso de
# escritura solo editan el cuerpo el autor y otros con escritura.
declare -A puede_escribir=()
autor_de_confianza() {
  local a="$1"
  if [[ -z "${puede_escribir[$a]+x}" ]]; then
    case "$(gh api "repos/{owner}/{repo}/collaborators/$a/permission" --jq .permission 2>/dev/null)" in
      admin|write) puede_escribir[$a]=1 ;;
      *) puede_escribir[$a]=0 ;;
    esac
  fi
  (( puede_escribir[$a] ))
}

# El issue abierto más antiguo con Agent-ready en Yes, de un autor con permiso
# de escritura, sin bloqueos abiertos y que no esté en Humano ni en Hecho.
elegir() {
  local tablero n autor
  tablero="$(factory/tablero.sh --listar)"
  while read -r n autor; do
    jq -e --argjson n "$n" 'select(.numero==$n and .agent_ready=="Yes" and .columna!="Humano" and .columna!="Hecho")' \
      <<<"$tablero" >/dev/null || continue
    if ! autor_de_confianza "$autor"; then
      log "Issue $n saltado: su autor ($autor) no tiene permiso de escritura en el repositorio" >&2; continue
    fi
    (( $(gh api "repos/{owner}/{repo}/issues/$n" --jq '.issue_dependencies_summary.blocked_by // 0') == 0 )) || continue
    echo "$n"; return 0
  done < <(gh issue list --state open --limit 500 --json number,author --jq '.[] | "\(.number) \(.author.login)"' | sort -n)
  return 1
}

# Crea el sandbox del issue si no existe y le lleva la rama issue-N del host. Solo se
# llama cuando hace falta: antes del skill de fase o para resolver un conflicto.
asegurar_sb() {
  if ! sbx ls | awk '{print $1}' | grep -cx "$sb" >/dev/null; then
    sbx --no-input create --clone --name "$sb" -t "$plantilla" --pull never --no-progress claude . >/dev/null \
      || parar "no se puede crear el sandbox $sb"
    sbx exec "$sb" git config --global user.name factory
    sbx exec "$sb" git config --global user.email factory@localhost
    log "Creado el sandbox $sb"
  fi
  en_sb "git fetch -q /run/sandbox/source issue-$N && (git switch -q issue-$N 2>/dev/null || git switch -q -c issue-$N FETCH_HEAD) && git merge -q --ff-only FETCH_HEAD" \
    || parar "no se puede llevar issue-$N al sandbox"
}

# Pasa el issue a Humano con un comentario que menciona a la persona.
a_humano() {
  local titulo="$1" texto="$2"
  comentar "<!-- factory -->
### $titulo
@$dueno, $texto"
  mover Humano; destruir_sb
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
  git -C "$WT" push -q origin "issue-$N" 2>&1 | grep -v '^remote:' || true
}

vuelta() {
  sb="issue-$N"; WT="$(dirname "$R")/$(basename "$R")-wt-issue-$N"; ts="$(date +%Y%m%d-%H%M%S)"
  git fetch -q --prune origin

  # 1. Rama y worktree del issue (en --dry-run, un worktree temporal y suelto)
  if (( seco )); then
    WT="$(mktemp -d)/wt"; local base="origin/$rama"
    git show-ref -q --verify "refs/remotes/origin/issue-$N" && base="origin/issue-$N"
    git worktree add -q --detach "$WT" "$base"
  else
    if ! git show-ref -q --verify "refs/heads/issue-$N"; then
      if git show-ref -q --verify "refs/remotes/origin/issue-$N"; then git branch -q "issue-$N" "origin/issue-$N"
      else git branch -q --no-track "issue-$N" "origin/$rama"; git push -q origin "issue-$N" 2>&1 | grep -v '^remote:' || true
           git fetch -q origin "issue-$N"; fi
    fi
    # La rama sigue a origin/issue-N, no a la de desarrollo (si no, git status confunde)
    git branch -q --set-upstream-to="origin/issue-$N" "issue-$N"
    [[ -d "$WT" ]] || git worktree add -q "$WT" "issue-$N"
    [[ -z "$(git -C "$WT" status --porcelain)" ]] || parar "el worktree $WT tiene cambios sin commit"
    git -C "$WT" merge -q --ff-only "origin/issue-$N" 2>/dev/null || true
  fi

  carpeta="$(cd "$WT" && ls -d agents_plans/"$N"-*/ 2>/dev/null | head -1 || true)"; carpeta="${carpeta%/}"
  if [[ -z "$carpeta" ]]; then
    local titulo; titulo="$(gh issue view "$N" --json title --jq .title)"
    carpeta="agents_plans/$N-$(iconv -f utf8 -t ascii//TRANSLIT <<<"$titulo" | tr 'A-Z' 'a-z' | sed -E 's/[^a-z0-9]+/-/g; s/^-|-$//g')"
  fi

  # 2. Traer la rama de desarrollo. Sin conflictos, en el worktree del host (no hace
  #    falta sandbox); con conflictos, dentro del sandbox, con do-factory-fusionar.
  if (( ! seco )) && ! git merge-base --is-ancestor "origin/$rama" "issue-$N"; then
    if git merge-tree --write-tree "issue-$N" "origin/$rama" >/dev/null 2>&1; then
      git -C "$WT" merge -q --no-edit "origin/$rama" || parar "no se puede traer $rama al worktree"
      git -C "$WT" push -q origin "issue-$N" 2>&1 | grep -v '^remote:' || true
      log "Traída $rama, sin conflictos"
    else
      asegurar_sb
      en_sb "git fetch -q origin $rama && git merge -q --no-edit origin/$rama" >/dev/null 2>&1 || true
      log "Conflicto al traer $rama: lanzando /do-factory-fusionar"
      skill_en_marcha="$sb"
      sbx exec "$sb" timeout 3600 claude -p "/do-factory-fusionar $carpeta" --dangerously-skip-permissions \
        < /dev/null > "$SES/$ts-$N-fusionar.txt" 2>&1 || true
      skill_en_marcha=""
      if en_sb "! git rev-parse -q --verify MERGE_HEAD >/dev/null && git merge-base --is-ancestor origin/$rama HEAD"; then
        log "Conflicto resuelto por do-factory-fusionar"
      else
        en_sb "git merge --abort 2>/dev/null; git push -q origin issue-$N" >/dev/null 2>&1 || true
        git fetch -q origin "issue-$N"; git -C "$WT" merge -q --ff-only "origin/issue-$N" || true
        a_humano "Conflicto: falta tu ayuda" "al traer \`$rama\` a \`issue-$N\` hay conflictos que la fábrica no ha sabido resolver (lo que ha visto está en \`notas.md\`). En el worktree del issue:

\`\`\`
cd $WT
claude      # y dentro: /do-factory-conflictos $N
\`\`\`"
        return 0
      fi
      en_sb "git push -q origin issue-$N" 2>&1 | grep -v '^remote:' || true
      git fetch -q origin "issue-$N"; git -C "$WT" merge -q --ff-only "origin/issue-$N" || parar "no se puede traer origin/issue-$N al worktree"
    fi
  fi

  # 3. siguiente-fase, en el worktree
  local actual salida fase motivo skill rc t0 antes
  actual="$(factory/tablero.sh --columna "$N")"; actual="${actual:-Pendiente}"
  log "siguiente-fase ($carpeta, ahora en $actual)"
  salida="$SES/$ts-$N-siguiente-fase.txt"
  set +e
  (cd "$WT" && timeout 900 claude -p "/do-factory-siguiente-fase $carpeta $actual" --model sonnet \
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
  if (( seco )); then
    skill="$(jq -r --arg f "$fase" '.factory.fases[] | select(.nombre==$f) | .skill' <<<"$cfg")"
    log "--dry-run: lanzaría ${skill:+/$skill }para la fase $fase. Salida completa en $salida"
    git worktree remove --force "$WT"; return 0
  fi
  [[ "$fase" == "Error" ]] && parar "siguiente-fase devuelve Error: $motivo"
  git -C "$WT" push -q origin "issue-$N" 2>&1 | grep -v '^remote:' || true   # el commit de Humano, si lo hay

  comentar "<!-- factory -->
### Fase: $fase
- **Antes**: $actual
- **Motivo**: $motivo"

  case "$fase" in
    Humano)
      a_humano "Dudas: falta tu respuesta" "hay dudas que solo puedes responder tú (en \`$carpeta/dudas.md\`). En el worktree del issue:

\`\`\`
cd $WT
claude      # y dentro: /do-factory-dudas $carpeta
\`\`\`"
      return 0 ;;
    Terminado)
      log "Terminado: red de seguridad sobre issue-$N"
      local vlog=".factory/issue-$N/verificar.log" corto; corto="$(git rev-parse --short "issue-$N")"
      if factory/verificar.sh "issue-$N" "$vlog" >/dev/null 2>&1; then
        comentar "<!-- factory -->
### Verificación
- **Rama**: issue-$N en $corto
- **Resultado**: bien"
        a_humano "Terminado: falta tu revisión" "la fábrica da este issue por terminado y todas las pruebas pasan en un clon limpio. Antes de fusionarlo en \`$rama\`, revísalo en el worktree del issue y cambia lo que quieras, con commits en \`issue-$N\`:

\`\`\`
cd $WT
claude
\`\`\`

Cuando estés conforme, desde la carpeta principal (\`$R\`, en \`$rama\`):

\`\`\`
claude      # y dentro: /do-factory-cerrar $N
\`\`\`

Trae \`$rama\`, hace \`git merge --squash\` con el mensaje \`feat(#$N): $(gh issue view "$N" --json title --jq .title)\`, vuelve a pasar todas las pruebas antes del push y cierra el issue. Si prefieres que la fábrica siga trabajando, el mismo skill te ayuda a devolverlo."
      else
        comentar "<!-- factory -->
### Verificación
- **Rama**: issue-$N en $corto
- **Resultado**: falla
- **Salida**:
\`\`\`
$(tail -40 "$vlog")
\`\`\`"
        log "Terminado, pero la red de seguridad falla: sigue en el bucle"
      fi
      return 0 ;;
  esac
  skill="$(jq -r --arg f "$fase" '.factory.fases[] | select(.nombre==$f) | .skill' <<<"$cfg")"
  [[ -n "$skill" ]] || parar "siguiente-fase devuelve una fase que no existe: $fase"
  [[ "$fase" != "$actual" ]] && mover "$fase"

  # 4. El skill de la fase, en el sandbox
  asegurar_sb
  antes="$(sbx exec "$sb" git -C "$R" rev-parse HEAD)"
  log "Lanzando /$skill"; t0=$(date +%s)
  set +e; skill_en_marcha="$sb"
  timeout 7500 sbx exec "$sb" timeout 7200 claude -p "/$skill $carpeta \"${motivo//\"/\'}\"" --dangerously-skip-permissions \
    < /dev/null > "$SES/$ts-$N-$skill.txt" 2>&1
  rc=$?; skill_en_marcha=""; set -e
  (( rc == 124 )) && sbx stop "$sb" >/dev/null 2>&1 || true
  log "/$skill terminó con $rc en $(( ($(date +%s)-t0)/60 )) min (salida en $SES/$ts-$N-$skill.txt)"
  (( rc == 0 )) || parar "/$skill ha fallado con $rc"

  # 5. Restos sin commit, push y recoger en el host
  en_sb "if [ -n \"\$(git status --porcelain)\" ]; then git add -A && git commit -q -m '[$fase] restos sin commit'; fi
if [ \"\$(git rev-list --count $antes..HEAD)\" -eq 0 ]; then git commit -q --allow-empty -m '[$fase] sin commits'; fi
git push -q origin issue-$N 2>&1 | grep -v '^remote:' || true" || parar "no se puede subir issue-$N desde el sandbox"
  git fetch -q origin "issue-$N"; git -C "$WT" merge -q --ff-only "origin/issue-$N" || parar "no se puede traer origin/issue-$N al worktree"
  log "Vuelta terminada: $(git -C "$WT" log --oneline -1)"
}

# --- El bucle ----------------------------------------------------------------------
anterior=""; vueltas=0
while true; do
  N=""
  if ! N="$(elegir)"; then
    N=""
    if (( seco || una )); then log "Sin issues disponibles"; exit 0; fi
    log "Sin issues disponibles, duerme 10 min"; sleep 600; continue
  fi
  log "Issue elegido: $(gh issue view "$N" --json title --jq .title)"
  [[ "$N" == "$anterior" ]] || { vueltas=0; anterior="$N"; }
  vueltas=$((vueltas + 1))
  if (( vueltas > TOPE && ! seco )); then
    sb="issue-$N"; WT="$(dirname "$R")/$(basename "$R")-wt-issue-$N"
    carpeta="$(cd "$WT" && ls -d agents_plans/"$N"-*/ 2>/dev/null | head -1)"; carpeta="${carpeta%/}"
    apuntar_duda "$TOPE vueltas seguidas sin terminar" "el bucle ha hecho $TOPE vueltas seguidas en este issue sin llegar a Terminado. Ver notas.md y los últimos informes."
    a_humano "Tope de vueltas" "la fábrica ha hecho $TOPE vueltas seguidas en este issue sin terminarlo. Lo he apuntado en \`$carpeta/dudas.md\`. En el worktree del issue:

\`\`\`
cd $WT
claude      # y dentro: /do-factory-dudas $carpeta
\`\`\`"
    vueltas=0; continue
  fi
  (( seco )) || gh issue edit "$N" --add-label "$ETIQUETA" >/dev/null
  vuelta
  quitar_etiqueta
  (( seco || una )) && exit 0
done
