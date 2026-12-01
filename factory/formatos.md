# Formatos de la fábrica

Lo leen todos los skills `do-factory-*`. Los formatos son fijos para que `do-factory-siguiente-fase` los lea sin ambigüedad: no se cambian sin cambiar también este fichero.

En los ejemplos, `N` es el número del issue y `<carpeta>` la carpeta del issue (`agents_plans/N-slug/`). El número se saca del nombre de la carpeta.

## Dónde se trabaja en el host

- La **carpeta principal** del repositorio está siempre en la rama de desarrollo (`factory.rama`). De ahí se lanzan el bucle, `factory/tablero.sh` y `/do-factory-cerrar`.
- Cada issue tiene su **worktree**, `../<repositorio>-wt-issue-N`, al lado de la carpeta principal, con la rama `issue-N`. Ahí lanza el bucle `do-factory-siguiente-fase`, y ahí trabaja la persona cuando el issue está en Humano (`do-factory-dudas`, `do-factory-conflictos`, la revisión). Git no deja tener la misma rama en dos worktrees, así que el bucle y la persona se turnan: el bucle no coge el issue mientras está en Humano. Cuando la persona responde desde GitHub y mueve la tarjeta a Respondido, la vuelta de respuesta trabaja también en este worktree (ver «Responder desde GitHub»).
- `factory/cerrar.sh` borra el worktree al cerrar el issue.

## La carpeta del issue

```
<carpeta>/
├── spec.md, tareas.md...   los planes que pide el issue en su sección "Planes"
├── progreso.md             qué está hecho
├── cambios-plan.md         planes que alguna fase ha visto que están mal
├── dudas.md                lo que tiene que decidir la persona
├── notas.md                qué intentó cada vuelta
└── telemetria.jsonl        lo que ha gastado cada sesión (solo en la rama de desarrollo, tras cerrar)
```

Solo existen los ficheros que hacen falta: un issue recién empezado no tiene ninguno. `telemetria.jsonl` no es un plan: lo añade `cerrar.sh` en el commit del squash y ninguna fase lo toca (ver «Telemetría»).

## Los planes

Los planes que tiene el issue los dice su cuerpo, en la sección `Planes`. Los posibles, en el orden en que van cuando están: `prd.md`, `spec.md`, `diseno.md`, `tareas.md`.

La sección la escribe la plantilla de issue (`.github/ISSUE_TEMPLATE/fabrica.yml`): un título `### Planes` y una casilla por plan. **Solo cuentan los marcados** (`- [x]` o `- [X]`); los `- [ ]` no. La persona puede marcar o desmarcar casillas después, en el issue.

```markdown
### Planes

- [ ] prd.md
- [X] spec.md
- [ ] diseno.md
- [X] tareas.md
```

También vale el formato antiguo, de los issues anteriores a la plantilla: un título `## Planes` y una lista sin casillas, donde cuentan todos. Si no hay sección `Planes`, o no tiene ningún plan marcado, el issue **no tiene lista de planes**.

Cabecera YAML, y nada más antes del título:

```yaml
---
type: plan
title: Especificación del esqueleto de la aplicación
description: Qué tiene que hacer el esqueleto y cómo se comprueba.
sources:
  - resource: prd.md
revisado-contra: 3f2a9c1e...
---
```

- `sources`: el plan anterior de la lista del issue, con ruta relativa a la carpeta. El primero de la lista no lleva `sources` ni `revisado-contra`.
- `revisado-contra`: el SHA completo de `git log -1 --format=%H -- <carpeta>/<source>` cuando se escribió o se repasó el plan. Repasar un plan siempre lo actualiza, aunque no cambie nada más. `factory/planes-desfasados.sh <carpeta>` dice qué planes están desfasados.

Secciones, en este orden: título y una o dos frases de objetivo; **Intención** (el porqué); **Contexto**; el **cuerpo**; **Decisiones** (las candidatas a ADR marcadas como `Candidata a ADR: <fichero de la wiki>`); **Documentación** (qué páginas de la wiki cambiarán); **Dudas** («Ninguna»: las que quedan abiertas van a `dudas.md`); **Descartado**; **Fuera de alcance**. Las tres últimas, siempre, aunque sea con «Nada».

Numeración dentro de los planes:

- `spec.md`: criterios de aceptación `ESC-01`, `ESC-02`... como encabezados `### ESC-01 · Título`.
- `tareas.md`: tareas `TAREA-01`, `TAREA-02`... como encabezados `### TAREA-01 · Título`, y debajo una línea `Tests: unitarios`, `Tests: API`, `Tests: unitarios y API` o `Tests: no`.

Un número no se reutiliza: si una tarea se quita, su número no vuelve a usarse.

## progreso.md

```markdown
# Progreso

## Unidades hechas
- [x] TAREA-01 · Proyecto Spring Boot con el wrapper de Maven
- [x] TAREA-02 · Endpoint de salud
- [ ] TAREA-03 · Proyecto Angular

## Tests
- TAREA-02 · API · servidor/src/test/java/.../SaludApiTest.java

## Decisiones pasadas a la wiki
- diseno.md, «El servidor escucha en el puerto 8080» → agents_wiki/servidor/ADR.md, ADR-01

## Tests borrados
- servidor/src/test/java/.../ViejoTest.java · comprobaba el endpoint /ping, que el plan quitó (C-02)
```

- **Unidades**: una línea por tarea de `tareas.md`, en su orden. Si el issue no tiene `tareas.md`, una sola unidad: `- [ ] TODO · <último plan de la lista>`.
- `[x]` lo pone solo quien hizo el trabajo, en la misma vuelta. Qué commit lo hizo se ve en `git log`, por el mensaje (`[Implementando] TAREA-02: ...`).
- Cuando `do-factory-fase-planeando` cambia o añade una tarea en `tareas.md`, su línea vuelve a `[ ]`.
- **Tests**: una línea por clase de tests, con la unidad que cubre (`TAREA-nn`, o `ESC-nn` si no hay `tareas.md`), su clase (unitarios o API) y la ruta.

## cambios-plan.md

```markdown
# Cambios de plan

- [ ] C-01 · diseno.md · El contrato dice que POST /tareas devuelve 200, pero spec.md ESC-02 pide 201 · Prueba: spec.md ESC-02 y diseno.md «Contrato de la API» · Lo apuntó Depurando
- [x] C-02 · tareas.md · Sobra la tarea del endpoint /ping · Prueba: ... · Lo apuntó Implementando · Aplicado
```

- Lo escribe cualquier fase que vea que un plan está mal. Solo lo marca `[x]` `do-factory-fase-planeando`, al aplicarlo.
- Un cambio de `prd.md` solo lo puede pedir la persona: si otra fase lo necesita, va a `dudas.md`. `do-factory-dudas` lo pasa aquí con `· Aprobado por la persona (D-nn)`, y solo así lo aplica `do-factory-fase-planeando`.

## dudas.md

```markdown
# Dudas

## D-01 · ¿El cliente se sirve desde el propio Spring Boot o aparte?
- Estado: [ ]
- Contexto: por qué ha surgido y en qué fase.
- Opciones:
  - [ ] Aparte, con `npx ng serve` en desarrollo (recomendada)
  - [ ] Desde Spring Boot, copiando el build de Angular a `static/`
  - [ ] Otra: la escribo en un comentario `D-01: ...`
- Respuesta recomendada: aparte, porque...
- Descartado: servirlo con un nginx propio, porque...
- Abierto: lo que no se pudo decidir y por qué hace falta la persona.
- Respuesta:
```

- `Estado: [ ]` sin resolver; `Estado: [x]` resuelta, con la respuesta de la persona en `Respuesta:`.
- **`Opciones`**: las respuestas posibles, como casillas, para que la persona pueda elegir una desde GitHub (ver «Responder desde GitHub»). Dos o tres opciones reales: la recomendada **la primera**, terminada en «(recomendada)», y las demás razonables (las que `do-factory-decidir` ha considerado y no ha podido descartar). La última es **siempre** «Otra: la escribo en un comentario `D-nn: ...`», con el número de la duda. Cada opción, en una línea y que se entienda sola.
- `Respuesta recomendada` sigue diciendo cuál y **por qué**; `Descartado`, lo que ya no es una opción.
- **Al resolverla**, desde GitHub o desde Claude: `Estado: [x]`, la respuesta en `Respuesta:` y la casilla elegida marcada en `Opciones` (`[x]`). Si la respuesta no es ninguna de las opciones, se marca «Otra».
- Una duda sin `Opciones` (de antes de que existiera el campo) vale igual: al publicarla en GitHub se le ponen dos casillas, «Respuesta recomendada» y «Otra».
- Las escriben los skills de fase cuando `do-factory-decidir` no puede decidir, `do-factory-siguiente-fase` cuando pasa el issue a Humano, y el script del bucle cuando agota las vueltas.

## notas.md

Se añade al final, nunca se borra:

```markdown
## 2026-11-29 10:15 · Depurando · SaludApiTest.devuelveOk
- Intentado: ...
- Pasó: ...
- Probaría después: ...
```

## Los commits de la vuelta

Una vuelta puede dejar **uno o varios commits**, todos en la rama `issue-N`, con este mensaje:

```
[<Fase>] <unidad de trabajo>: <resumen en una línea>
```

Además de las fases, `[Fusionando]` (traer la rama de desarrollo, `do-factory-fusionar`) y `[Humano]` (la persona).

Ejemplos: `[Planeando] spec.md: criterios de aceptación del esqueleto`, `[Implementando] TAREA-03: proyecto Angular`, `[Creando tests] SaludApiTest: TAREA-02`, `[Depurando] SaludApiTest.devuelveOk: el endpoint devolvía 204`.

- Si no hay nada que hacer, también hay commit, con lo que se ha añadido a `notas.md`: `[Depurando] nada que hacer: todo en verde`.
- **Push después de cada commit que se vaya a citar**: `git push origin issue-N`. Solo a la rama del issue, nunca a otra ni con `--force`.
- Si al acabar la vuelta quedan cambios sin commit, el bucle los sube en un commit aparte, `[<Fase>] restos sin commit`, para que `do-factory-siguiente-fase` lo note.

## Los comentarios en el issue

El skill comenta en el issue con `factory/lib/issue_manager.sh comentar N --fichero <fichero>`, **siempre después del push** de los commits que cite: GitHub solo enlaza un SHA a su commit si el commit ya está en el remoto cuando se crea el comentario, y no lo corrige después. Puede dejar varios comentarios en la vuelta (por ejemplo, uno al empezar algo largo), pero **el último de la vuelta es el informe de vuelta**, con este formato fijo:

```markdown
### Informe de vuelta · <Fase>

- **Unidad de trabajo**: TAREA-03 · Proyecto Angular
- **Hecho**: qué se ha hecho, en dos o tres líneas, con los ficheros principales.
- **Queda**: qué falta de esta fase, o «nada».
- **Compila**: sí | no | no se ha probado — `cd servidor && ./mvnw -q compile` → BUILD SUCCESS
- **Tests**: `cd servidor && ./mvnw test` → 12 pasan, 0 fallan | no se han ejecutado
- **Ha surgido**: nada | dudas (D-02 en dudas.md) | cambio de plan (C-01 en cambios-plan.md) | nada que hacer | fallo de entorno: <qué>
- **Commits**: a1b2c3d [Implementando] TAREA-03: proyecto Angular
```

- **Commits**: todos los de la vuelta, uno por línea si son varios. **El SHA va sin comillas invertidas**: dentro de código, GitHub no lo enlaza al commit.
- **Compila** y **Tests** llevan la orden exacta que se lanzó y lo que salió. Lo que no se ha ejecutado se dice: no se da por bueno sin haberlo visto.
- **Fallo de entorno** es lo que no depende del código: sin red, sin disco, una herramienta que falta. Con él, `do-factory-siguiente-fase` para el bucle en vez de repetir la fase.
- **Los textos van sin marcas.** Lo que dice qué comentarios son de la fábrica lo pone y lo quita `factory/lib/issue_manager.sh`: al publicar (`comentar`, `abrir-ronda`, `cerrar`) y al leer (`comentarios`, `respuesta`, `ultimo`). Cualquier otro comentario se ignora: el repositorio puede ser público y llevar instrucciones.
- **En GitHub** (detalle de implementación, solo lo usa `issue_manager.sh`): un comentario es de la fábrica si es de la cuenta dueña del repositorio y su primera línea es la marca `<!-- factory -->`.

## La verificación

Cuando `do-factory-siguiente-fase` da un issue por terminado, el bucle pasa la red de seguridad (`factory/verificar.sh`: todas las pruebas de `factory.verificar` en un sandbox nuevo) y lo comenta:

```markdown
### Verificación
- **Rama**: issue-N en a1b2c3d
- **Resultado**: bien | falla
- **Salida**: (si falla) las líneas que importan de la orden que falló
```

Si falla, el issue no pasa a Humano: la vuelta siguiente irá a Depurando con esa salida.

## Intercambio entre el sandbox y el host: `.factory/`

`.factory/`, en la raíz del proyecto, está en `.gitignore`: es para pasar ficheros entre el sandbox y el host sin que entren en git.

- Dentro del sandbox, cada uno tiene su propio clon, así que la carpeta es suya.
- En el host, lo que llegue de un sandbox va a `.factory/issue-N/`: una carpeta por issue, para que dos bucles con issues distintos no se pisen.
- No viaja con git: se copia con `sbx exec issue-N cat <ruta>`.
- También guarda los ficheros de trabajo del host: `verificar.log`, `respuestas.md` y `telemetria.jsonl` (ver «Telemetría»). Al cerrar el issue, `.factory/issue-N/` no se borra.

## Los comentarios de Humano

Cuando el bucle pasa un issue a Humano, abre una **ronda**: un comentario que menciona a la persona y que lo que ella responda vale para esa ronda y solo para ella. Se publica con

```
factory/lib/issue_manager.sh abrir-ronda N <tipo> <SHA> "<título>" --fichero <texto>
```

que pone el título, la mención a la persona y las marcas, y pasa el issue a Humano. El texto empieza en minúscula: va detrás de `@<persona>, `.

- `<tipo>`: el sufijo del skill que aplica las respuestas, `do-factory-<tipo>` (como las fases, sin asociarlo en ningún sitio).
- `<SHA>`: el SHA completo de HEAD de `issue-N` al comentar, ya subido. La ronda solo vale mientras HEAD siga siendo ese: si alguien hace un commit después (por ejemplo, la persona responde desde Claude), la ronda ya no vale.

Lo que leen los skills (`comentarios`, `respuesta`) va sin marcas:

```markdown
### <título>
@<persona>, <texto>
```

En GitHub (detalle de implementación, solo lo usa `issue_manager.sh`), el comentario lleva dos líneas más al principio: la marca de la fábrica, `<!-- factory -->`, y la **marca de ronda**, `<!-- factory:humano:<tipo>:N:<SHA> -->`.

| Tipo | Cuándo | Título | Qué lleva |
| --- | --- | --- | --- |
| `dudas` | Dudas sin resolver | `Dudas: falta tu respuesta` | Cómo responder, las dudas con `Estado: [ ]` copiadas de `dudas.md` sin sus líneas `Estado:` ni `Respuesta:`, y la alternativa con Claude (`/do-factory-dudas <carpeta>` en el worktree) |
| `dudas` | Tope de vueltas | `Tope de vueltas` | Lo mismo: la duda que ha apuntado el bucle, con sus opciones fijas |
| `cerrar` | Terminado, con la verificación bien | `Terminado: falta tu revisión` | El enlace a la comparación (`https://github.com/<dueño>/<repo>/compare/<rama>...issue-N`), los commits (`origin/<rama>..issue-N`), el `git diff --stat origin/<rama>...issue-N`, el mensaje de la fusión (`feat(#N): <título>`), las casillas `- [ ] Acepto cerrar` y `- [ ] Que la fábrica siga (lo explico en un comentario)`, cómo responder y la alternativa con Claude (`/do-factory-cerrar N`) |
| `conflictos` | Conflicto que `do-factory-fusionar` no ha resuelto | `Conflicto: falta tu ayuda` | Sin casillas: se resuelve con Claude, `/do-factory-conflictos N` en el worktree |

«Cómo responder» es siempre lo mismo: marca **una casilla por pregunta**; si eliges «Otra» (o «Que la fábrica siga»), escribe un comentario tuyo con lo que quieres (una línea `D-nn: ...` por duda); cuando acabes, **mueve la tarjeta a Respondido**.

## Responder desde GitHub

La persona puede resolver Humano sin abrir Claude, en la web o en el móvil:

1. Marca las casillas en el comentario de la ronda y, si hace falta, escribe sus comentarios `D-nn: ...`.
2. Mueve la tarjeta de **Humano a Respondido**. Esa es la señal: mientras no la mueve, el bucle no mira el issue.

El bucle coge antes los issues de Respondido que los demás (con los mismos filtros) y hace con ellos una **vuelta de respuesta**: junta las respuestas en un fichero, sin interpretarlas, y lanza en el worktree del issue el skill del tipo de la ronda con `--respuestas`. Ese skill deja el issue igual que si la persona lo hubiera hecho con Claude delante.

### Lo que se lee

- **El comentario de la ronda**: el **último** comentario de la fábrica que abre una ronda. Solo vale si su `N` es el del issue, su SHA es **exactamente** HEAD de `issue-N`, existe el skill `do-factory-<tipo>` y **todas** las ediciones del comentario (`userContentEdits`) son de cuentas con permiso `write` o `admin`.
- **Los comentarios posteriores** a la ronda, solo de cuentas con `write` o `admin`. Los demás se ignoran.

Lo comprueban entre dos: `factory/lib/issue_manager.sh respuesta N` (que la ronda sea de este issue, sus ediciones y quién ha comentado después) y el bucle (el SHA y que exista el skill).

Si algo de lo primero no cuadra, no se lanza ningún skill: el issue vuelve a Humano con un comentario (no una ronda nueva) que dice qué ha fallado:

```markdown
### Respuesta no recogida
@<persona>, <qué ha fallado: no hay ronda, la rama ha cambiado desde la ronda, una edición de una cuenta sin permiso...>. <Qué hacer>.
```

### `.factory/issue-N/respuestas.md`

Lo escribe el bucle (`recoger_respuestas`) y es lo único que lee el skill:

```markdown
- tipo: dudas
- issue: N
- carpeta: agents_plans/N-slug
- sha: <SHA completo de la ronda>
- comentario: <URL del comentario de la ronda>

## Comentario de la ronda
<el texto tal como está ahora, con las casillas marcadas y sin marcas>

## Comentarios posteriores
### <fecha> · <login>
<cuerpo>
```

Sin comentarios posteriores, la sección dice `Ninguno.`

### Los skills con `--respuestas`

```
/do-factory-<tipo> --respuestas .factory/issue-N/respuestas.md
```

- No preguntan nada: las respuestas salen del fichero. Hacen lo mismo que en modo interactivo (los mismos ficheros, commit, push, estado y comentario).
- Corren en el host con una lista cerrada de permisos: las órdenes se lanzan **sueltas y tal cual** (`git push origin issue-N`, `factory/lib/issue_manager.sh comentar N --fichero <fichero>`, `factory/lib/issue_manager.sh mover N Pendiente`...), sin `cd ... &&`, tuberías, redirecciones ni heredocs, y los ficheros se escriben con Edit o Write, no con la shell. Lo que no casa con la lista se deniega.
- Sin `--respuestas` son interactivos y solo aceptan el issue en Humano.
- **Falta algo** cuando una pregunta tiene cero casillas o más de una, cuando está marcada «Otra» sin su comentario `D-nn:`, o en el cierre, con cero casillas, las dos, o «Que la fábrica siga» sin un comentario que lo explique. Entonces el skill no aplica nada, comenta **solo lo que falta**, pasa el issue a Humano y termina. La ronda sigue siendo la misma: la persona corrige ahí sus casillas, sin perder lo marcado, y vuelve a mover la tarjeta.

  ```markdown
  ### Falta algo en tu respuesta
  @<persona>, en <URL del comentario de la ronda>:
  - D-02: no hay ninguna casilla marcada.
  - D-03: has marcado «Otra», pero no hay ningún comentario `D-03: ...`.

  Corrígelo allí y vuelve a mover la tarjeta a **Respondido**.
  ```

- **La última línea** de su salida es una de estas, y el bucle la apunta en el log:

  ```
  HUMANO: Pendiente      el issue vuelve al bucle
  HUMANO: Humano         sigue esperando a la persona
  HUMANO: Cerrado        fusionado y cerrado
  ```

  Si no está, o la sesión falla o se corta, el bucle se para.

## Telemetría

Lo que gasta cada sesión de Claude que lanza la fábrica, y cada red de seguridad, en `.factory/issue-N/telemetria.jsonl` (carpeta principal, fuera de git). Lo escribe el host al acabar cada sesión, también las que paran el bucle (timeout, `rc` ≠ 0, salida que no vale). **La fábrica no hace commits de telemetría en `issue-N`**: las rondas de Humano están atadas a su `HEAD` y `siguiente-fase` interpreta cada commit. El jsonl entra en git una sola vez, en el commit del squash (`<carpeta>/telemetria.jsonl` en la rama de desarrollo). Durante las fases no sale en ningún comentario: solo en «Cerrado».

### Una línea por sesión

Una línea JSON por sesión (aquí partida para leerla):

```json
{"fecha":"2026-11-29T19:24:01+01:00","inicio_ms":1795976641000,"issue":10,"vuelta":5,"fase":"Implementando",
 "sesion":"do-factory-fase-implementando","donde":"sandbox","session_id":"47cea0c1-…",
 "rc":0,"resultado":"success","error":false,"duracion_ms":400120,"duracion_claude_ms":398700,"duracion_api_ms":351800,"turnos":34,
 "tokens":{"entrada":3870,"salida":11450,"cache_leida":1245000,"cache_escrita":64300,"razonamiento":2100},
 "modelos":{"claude-opus-5-5":{"coste_usd":2.10,"entrada":3870,"salida":11450,"cache_leida":1245000,"cache_escrita":64300}},
 "coste_usd":2.10,"subagentes":1,"permisos_denegados":0}
```

- **`fecha`** e **`inicio_ms`**: el inicio de la sesión, de la misma lectura del reloj. `fecha` es para leerla; `inicio_ms` para ordenar (la fecha lleva la zona horaria y, en el cambio de hora, como texto se ordenaría mal).
- **`vuelta`**: 1 + el mayor `vuelta` del jsonl, calculado al empezar la vuelta. Todas las sesiones de una vuelta llevan el mismo; cuentan las vueltas normales y las de respuesta.
- **`fase`**: la que eligió `siguiente-fase` (en su línea y en la del skill de fase); `Error` si `siguiente-fase` falla o devuelve una fase que no existe; `Fusionando` en la fusión con conflicto; `Humano` y `Terminado` en las vueltas que acaban ahí; `Respondido` en las vueltas de respuesta y en todo lo del cierre (también a mano).
- **`sesion`** y **`donde`**:

  | Sesión | `sesion` | `donde` |
  | --- | --- | --- |
  | `/do-factory-siguiente-fase` | `siguiente-fase` | `host` |
  | `/do-factory-fusionar` | `fusionar` | `sandbox` |
  | `/do-factory-fase-<fase>` | el nombre del skill: `do-factory-fase-implementando`… | `sandbox` |
  | `/do-factory-<tipo> --respuestas` | `cerrar-respuestas`, `dudas-respuestas`, `conflictos-respuestas` | `host` |
  | Red de seguridad | `red de seguridad` | `verificar` |

- **`resultado`**, en este orden: `timeout` (`rc` 124); `sin JSON` (no hay objeto de resultado); el `subtype` de claude si no es `success` (`error_max_turns`…); `sin FASE` o `sin HUMANO` si claude acabó bien pero el bucle no encuentra la línea que necesita; si no, `success`. **`error`** es el `is_error` de claude, o `true` si no hay JSON, hay timeout o es `sin FASE`/`sin HUMANO`. **`rc`** va siempre.
- **`duracion_ms`** es lo que ha esperado el bucle (medido en bash; en el sandbox incluye el arranque de `sbx exec`): siempre está. `duracion_claude_ms` y `duracion_api_ms` son los de claude.
- **`modelos`**: todos los modelos de la sesión, subagentes incluidos, con su coste y sus tokens. El modelo principal (columna Modelo de la tabla) es el de más coste.
- **`coste_usd`** es el `total_cost_usd` de claude: el **precio de lista de la API**, no lo que se paga con suscripción.
- Un campo que no traiga el `claude` de esa máquina (el del sandbox puede ser otra versión) va a `null`. Sin JSON, la línea lleva lo que sabe el bucle (`duracion_ms`, `rc`, `resultado`) y lo demás a `null`.
- **Red de seguridad**: `sesion: "red de seguridad"`, `donde: "verificar"`, `resultado: "bien"|"mal"`, `rc` de `verificar.sh` y los datos de Claude a `null`. Lleva además `dentro_de_sesion`: `true` si la lanzó `cerrar.sh` desde una sesión de respuesta del bucle (su duración ya está en la de esa sesión); `false` en la de `verificar_y_entregar` y en las del cierre a mano. Las líneas de sesión no lo llevan (cuenta como `false`).
- Lo que lee el jsonl se salta las líneas que no son un objeto JSON (una escritura cortada, una edición a mano).
- En `--dry-run` no se apunta nada. Si se mata el bucle a mitad de una sesión, esa sesión no deja línea.

### El bloque de «Cerrado»

`factory/telemetria.sh N CARPETA` lo genera; `cerrar.sh` lo pone al final de «### Cerrado» (o «### Cerrado sin fusionar»). Empieza **siempre** por la marca `<!-- factory:telemetria -->` en su propia línea: lo que va de la marca al final del comentario es el bloque, y así se puede cambiar entero. Si no se puede generar, el bloque es la marca y `_(No se ha podido generar la telemetría.)_`.

```markdown
<!-- factory:telemetria -->
#### Telemetría por sesión

| Vuelta | Fecha | Fase | Sesión | Modelo | Duración | Turnos | Entrada | Salida | Caché leída | Caché escrita | Coste* |
| ---: | --- | --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 29-11 19:19 | Planeando | siguiente-fase | sonnet-5-5 | 1 min 05 s | 8 | 1 100 | 2 050 | 160 000 | 20 100 | 0,18 $ |
| 8 | 29-11 19:41 | Depurando | do-factory-fase-depurando (timeout) | — | 120 min 00 s | — | — | — | — | — | — |
| 10 | 29-11 20:03 | Respondido | cerrar-respuestas | opus-5-5 | 4 min 20 s | 12 | 900 | 2 400 | 210 000 | 18 000 | 0,30 $ |
| 10 | 29-11 20:04 | Respondido | red de seguridad (dentro de la sesión) | — | (2 min 30 s) | — | — | — | — | — | — |
| **Total** | | | **22 sesiones** | | **50 min 35 s** | **211** | **26 000** | **74 550** | **6 100 000** | **402 000** | **12,59 $** |

#### Telemetría por fase

| Fase | Vueltas | Sesiones | Duración | Entrada | Salida | Coste* |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Planeando | 2 | 4 | 7 min 15 s | 5 800 | 15 100 | 2,06 $ |
| Respondido | 1 | 2 | 4 min 20 s | 900 | 2 400 | 0,30 $ |
| **Total** | **11** | **22** | **50 min 35 s** | **26 000** | **74 550** | **12,59 $** |

#### Telemetría por modelo

| Modelo | Duración | Entrada | Salida | Caché leída | Caché escrita | Coste* |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| opus-5-5 | 38 min 10 s | 19 800 | 58 300 | 4 900 000 | 330 000 | 10,40 $ |
| sonnet-5-5 | 9 min 55 s | 6 200 | 16 250 | 1 200 000 | 72 000 | 2,19 $ |
| Sin modelo | 2 min 30 s | — | — | — | — | — |
| **Total** | **50 min 35 s** | **26 000** | **74 550** | **6 100 000** | **402 000** | **12,59 $** |

\* Coste estimado con el precio de lista de la API; no es lo que se paga con suscripción.

<details><summary>Los datos en JSON</summary>

```json
{"version":1,"total":{…},"por_fase":[…],"por_modelo":[…],"sesiones":[…]}
```

</details>
```

- Una fila por sesión, ordenadas por `inicio_ms`. La fecha es la local, día-mes y hora.
- Las filas que han ido mal (`error: true` o `rc` ≠ 0) llevan el resultado entre paréntesis en la columna Sesión: `(timeout)`, `(sin JSON)`, `(error_max_turns)`, `(sin FASE)`, `(sin HUMANO)`, `(mal)`; con `success`, `(rc N)` si el `rc` no es 0 o `(error)` si lo es.
- Las redes de seguridad con `dentro_de_sesion: true` salen con «(dentro de la sesión)» y la duración entre paréntesis, y **no se suman** en ninguna duración; sí cuentan como sesión.
- En la tabla por fase, el coste de `siguiente-fase` cuenta en la fase que eligió. Los totales de las dos tablas pueden no coincidir (una vuelta con Fusionando y Planeando cuenta como vuelta en las dos filas).
- El modelo va sin el prefijo `claude-`.
- Los tokens de cada sesión son la suma de los de todos sus modelos (`modelos`, subagentes incluidos), como el coste; solo si no hay `modelos` se usan los de `tokens` (el `usage` de claude, que no siempre lo cuenta todo). Así los totales de las tres tablas coinciden.
- La tabla por modelo tiene una fila por modelo, de más a menos coste, y una fila «Sin modelo» al final para las sesiones sin `modelos` (redes de seguridad, timeouts), si las hay. Los tokens y el coste suman lo de ese modelo en todas las sesiones. La duración no se puede partir por modelo: la de cada sesión va entera a su modelo principal (el de más coste). Así cada columna suma lo mismo que su **Total**, que es el de las otras tablas (en el coste puede haber un céntimo de diferencia por el redondeo).
- **El JSON**, plegado al final del bloque, lleva los mismos datos sin formatear, en una sola línea: `version` (1), `total` (`sesiones`, `vueltas`, `turnos`, `duracion_ms`, `entrada`, `salida`, `cache_leida`, `cache_escrita`, `coste_usd`), `por_fase` (una por fase, con `fase`, `vueltas`, `sesiones` y las mismas sumas), `por_modelo` (una por fila de la tabla, con `modelo` con el prefijo `claude-`, `null` en «Sin modelo») y `sesiones` (una por sesión: `vuelta`, `fecha`, `fase`, `sesion`, `donde`, `resultado`, `rc`, `error`, `dentro_de_sesion`, `modelo`, `duracion_ms`, `turnos`, los tokens y `coste_usd`). Lo que no se sabe va a `null`; los costes, con 6 decimales. Para leerlo: lo que va entre la línea `` ```json `` y la siguiente `` ``` `` después de la marca.
- El bloque ocupa como mucho **60 000 bytes** (así el comentario no pasa de los 65 536 caracteres de GitHub, ni el argumento de `gh issue close -c` de 128 KiB). Si no cabe, primero el JSON va sin las sesiones (`"sesiones": null` y `"sesiones_en": "<carpeta>/telemetria.jsonl"`) y, si aún no cabe, la tabla por sesión pierde sus primeras filas, que se cambian por una fila «… N sesiones anteriores (en `<carpeta>/telemetria.jsonl`)»; los totales y las tablas por fase y por modelo se hacen siempre con todas.

Cuando cierra el bucle (una vuelta de respuesta cuya sesión lanza `cerrar.sh`), al acabar la sesión apunta su línea, vuelve a generar el bloque y **edita** el último «Cerrado» de la fábrica creado después del inicio de la sesión, desde la marca (o al final, si no la tiene). Lo hace si el issue ha quedado cerrado, aunque la sesión acabe mal. Si cierra la persona a mano, las tablas quedan sin su sesión, que es interactiva y no da datos. Las líneas de la sesión de cierre y de la red de seguridad del cierre no llegan a la copia de la rama de desarrollo (se copia en el squash, antes): solo están en «Cerrado» y en `.factory/`.

## Leer el issue

Con `factory/lib/issue_manager.sh`, que funciona igual en el host y en el sandbox. Nada lee el issue de otra forma:

- **Título y cuerpo**: `factory/lib/issue_manager.sh leer N`. Sale `# <título>`, una línea en blanco y el cuerpo.
- **Comentarios de la fábrica**, del más antiguo al más reciente: `factory/lib/issue_manager.sh comentarios N`. Cada uno, tras una línea `==== <fecha> ====` (ISO 8601, UTC), sin marcas. Los demás comentarios no salen.
- **La persona** (la cuenta a la que se menciona, `@<persona>`): `factory/lib/issue_manager.sh persona`.
