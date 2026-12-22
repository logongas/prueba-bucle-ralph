---
description: Pasar el proyecto a las recetas estándar de just, quitar la fábrica y crear y ejecutar un test e2e de Playwright, grabado en vídeo, que añade una tarea.
---

# Recetas estándar de just y primer test e2e con vídeo

Que la app se compile, arranque, pare y pruebe solo con las recetas estándar de `just`, sin restos de la forma anterior, y que tenga un test e2e de Playwright que se ejecuta y deja un vídeo.

## Intención

Hoy la app se compila y prueba con órdenes sueltas (la wiki), con `proyecto.sh` y con las órdenes `verificar` de `agents.config.js`. Las dos últimas son de la fábrica, una forma antigua de trabajar que desaparece. Los skills actuales (`k-just`, `do-test-e2e-*`) esperan el `justfile` estándar, que el proyecto no tiene, y tampoco hay tests e2e.

Al acabar: una sola forma de hacer las cosas (`just`), la fábrica fuera del repositorio, y un test que recorre la app como un usuario, con un vídeo que se puede ver. El orden que pide el usuario es escenario, guion y test, con `just` puesto antes.

## Contexto

- Rama `developer`, commit de partida `53eb20a`.
- **App**: `servidor/` (Spring Boot 3.4.5, Java 25, datos en memoria, `GET /health`) y `cliente/` (Angular 21, Karma). Sin base de datos.
- **Java**: el del equipo es el 21; el 25 está en `/opt/java/jdk-25.0.5+8`. Las recetas lo buscan.
- **Puertos escritos en el código**: la URL de la API en `cliente/src/app/api/api.ts` (8080) y el `@CrossOrigin` de los dos controladores (4200). El 22 de diciembre los ocupaba otro proyecto, `prueba2`; se paró a petición del usuario.
- **Probado en una copia temporal**: `build`, `start`, `stop`, `info`, `test-offline-fast` (servidor y 144 tests del cliente) y `test-online-slow` funcionan. Karma no recoge `cliente/e2e/`. A velocidad normal el vídeo duraba 1,7 s; con las acciones marcadas, 4,6 s. El código está en [`tareas/ficheros.md`](tareas/ficheros.md).
- **Pantalla**: el inicio tiene el enlace «Lista de tareas»; en `/tareas` están el campo «Escribe una tarea nueva», el botón «Añadir tarea» y una lista con una casilla sin nombre accesible, el texto y el botón «Borrar» de cada tarea. Como ESC-01 mira que la tarea no esté hecha, al depurar puede hacer falta un `aria-label` en la casilla (`tarea-listado.html`).
- La fábrica no la usa nada fuera de ella: `metricas/` solo cita los nombres de sus skills en datos inventados.
- Los skills leen `agents.config.json`, pero el proyecto tiene `agents.config.js`; los planes y la wiki coinciden con los valores por defecto.

## Fases

1. [Recetas estándar de just](tareas-001.md): la app se compila, arranca, para y prueba con `just`.
2. [Quitar la fábrica](tareas-002.md): fuera `factory/`, sus skills, su configuración y sus restos.
3. [Preparar Playwright y depurar el escenario](tareas-003.md): Playwright con vídeo y el guion de ESC-01.
4. [Crear y ejecutar el test](tareas-004.md): el test en verde y su vídeo en `.run/videos/`.

El escenario está en [`tareas/escenarios.md`](tareas/escenarios.md).

## Decisiones

- **Las recetas son las de la plantilla de `k-just`**, con sus nombres y sin añadir otras. Se implementan las que tienen contenido; `test-offline-slow`, `test-offline-long-running`, `test-online-fast` y `test-online-long-running` se quedan con `sin_implementar`, porque no hay tests de esos tipos.
- **Puertos fijos**, 8080 y 4200: no se cambia el código de la app para hacerlos configurables. **Candidata a ADR** (`agents_wiki/comun/ADR.md`).
- **Se quita toda la fábrica en este plan**: va a desaparecer, y quitar solo `verificar` la dejaría rota.
- **Se borran los restos de sus pruebas**: los `.txt` de `e2e/` y las clases `E2eRoto*.java`.
- **Un solo escenario**, añadir una tarea, con recarga. El test borra al acabar la tarea que crea.
- **Los e2e van en `cliente/e2e/`**, con `cliente/playwright.config.ts`.
- **El vídeo se graba siempre**, con cursor, nombre de cada acción y 0,8 s por acción, y queda en `.run/videos/` (solo el de la última ejecución), sin commitear.
- **Se quita Angular 22 de las alternativas descartadas** del ADR-01 del cliente: su motivo era el Node del sandbox de la fábrica.
- **Se aplica en `developer`**.

## Documentación

- **Fase 1**
  - `agents_wiki/comun/desarrollo.md`: las órdenes sueltas se sustituyen por las recetas de `just`: qué hace cada una implementada, cuáles no lo están, JDK 25, puertos fijos (ADR-04) y logs en `.run/`. Se mantienen la versión de Node y que el build necesita red. Nueva `description`: «Cómo se compila, se prueba y se arranca el proyecto con las recetas de just», igual en `index.md`.
  - `agents_wiki/comun/ADR.md`, nuevo:

    > ## ADR-04 · Los puertos son fijos: 8080 el servidor y 4200 el cliente
    >
    > **Contexto:** el `justfile` estándar permite cambiar los puertos con `BACK_PORT` y `FRONT_PORT` en un `.env`, pero el cliente lleva escrita la URL de la API (`cliente/src/app/api/api.ts`) y los controladores, el origen que admiten (`@CrossOrigin`).
    >
    > **Decisión:** la app usa siempre 8080 y 4200. `just start` falla con un aviso si alguno está ocupado.
    >
    > **Alternativas descartadas:**
    > - Que el cliente y el CORS respeten `BACK_PORT` y `FRONT_PORT`: obliga a cambiar código de la app solo para que conviva con otros proyectos en el mismo equipo.
    >
    > **Consecuencias:** para arrancar la app hay que liberar antes esos puertos. Cambiarlos en el `.env` deja al cliente sin servidor.
- **Fase 2**
  - `agents_wiki/index.md` y `agents_wiki/comun/producto.md`: dejan de decir que es el banco de pruebas de la fábrica; es una aplicación de prueba, pequeña a propósito.
  - `agents_wiki/comun/desarrollo.md`: si queda, se quita la frase del sandbox de la fábrica.
  - `agents_wiki/cliente/ADR.md`, ADR-01: se quita la alternativa «Angular 22».
- **Fase 3**
  - `agents_wiki/comun/desarrollo.md`: sección de tests e2e: carpeta, config, `npx playwright install chromium` la primera vez, `just test-online-slow` y vídeos en `.run/videos/`.
- **Fase 4**: nada nuevo; revisar que lo escrito sigue siendo cierto.

## Dudas pendientes

Nada.

## Descartado

- **Puertos configurables**: el usuario prefiere dejarlos fijos y liberar los puertos.
- **Conservar `proyecto.sh` y `verificar`, o pasarlos a `just`**: son de la forma antigua de trabajar.
- **Ciclo completo en un test, o varios escenarios**: se eligió uno solo, añadir una tarea.
- **Vídeo a velocidad normal, o solo si se pide**: va demasiado rápido para verlo; se quiere siempre.
- **Vídeo en git junto al test**: cada ejecución cambiaría un binario.
- **`e2e/` en la raíz con su `package.json`**: más dependencias que mantener.
- **Hacerlo sobre `master`, o en un issue con su worktree**: se trabaja en `developer`.

## Fuera de alcance

- Los párrafos «Prueba 2026…» de la página de inicio: hay tests unitarios que los comprueban.
- `metricas/` y los planes anteriores de `agents_plans/`.
- Lo de la fábrica que está fuera del repositorio: tablero de GitHub, issues, ramas `issue-*` de origin, sandboxes e imágenes.
- Las cuatro recetas sin implementar.
