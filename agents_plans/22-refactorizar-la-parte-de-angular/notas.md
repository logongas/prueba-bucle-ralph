# Notas

## 2026-12-01 21:55 · Planeando · spec.md
- Intentado: escribir spec.md. Leídos el issue, la wiki (index, wiki-read, comun/desarrollo, comun/ADR, comun/producto) y el cliente actual (`cliente/src/app`: `raiz.component`, `inicio.component`, `app.component` con toda la lista y las llamadas HTTP, `app.routes.ts`, y sus specs, que citan los ESC y TAREA de issues anteriores).
- Pasó: el issue no describe la estructura ni los modales: remite a dos páginas, https://logongas.es/doku.php?id=clase:daw:diw:angular-estructura-carpetas y https://logongas.es/doku.php?id=clase:daw:diw:angular-dialogos. El cortafuegos del sandbox las bloquea (`curl` → 403 «Approval required for logongas.es:443»; WebFetch → 403). Sin ellas, los ESC de la estructura de carpetas y de los modales serían inventados, así que no se ha escrito ningún plan. Fallo de entorno.
- Probaría después: con `logongas.es` permitido en el sandbox `issue-22`, leer las dos páginas y escribir spec.md. Lo que ya se sabe del código: la refactorización debe mantener lo que ya comprueban los tests (rutas `/`, `/tareas`, `**` → `/`; inicio con el enlace «Lista de tareas»; la lista con todo su comportamiento), y `app.component.spec.ts`, `app.routes.spec.ts` e `inicio.component.spec.ts` importan los componentes por su ruta actual, así que mover ficheros obliga a mover o ajustar esos tests (decidir en spec/diseño quién lo hace, porque los tests son de la fase Creando tests).

## 2026-12-01 23:40 · Planeando · spec.md
- Intentado: leer las dos páginas de logongas.es que enlaza el issue y escribir spec.md.
- Pasó: con la red abierta, `curl` devuelve 200 en las dos páginas (`&do=export_raw`). spec.md escrito con ESC-01 a ESC-10:
  - ESC-01 a ESC-04: rutas, inicio, lista y llamadas al servidor, que no cambian.
  - ESC-05 y ESC-06: estructura de carpetas, nombres y selectores.
  - ESC-07 y ESC-08: `mlt-dialogo` y `DialogoConfirmar`.
  - ESC-09: ningún diálogo en uso.
  - ESC-10: build y tests en verde, con los tests movidos.

  Dos dudas resueltas con do-factory-decidir:
  - Diálogos: el marco y solo `DialogoConfirmar`. `DialogoMensaje` queda descartado.
  - Tests existentes: los mueve y ajusta Depurando, no Implementando.
- Probaría después: diseno.md. Ojo, la página de diálogos usa Angular Material con la sintaxis de la v20 (`matIconButton`, `matButton="filled"`), y el cliente está en Angular 19 sin Material ni SASS. diseno.md tiene que decidir:
  - si se sube a Angular 20 o se adapta la plantilla a Material 19 (pero `dialogo.*` se «copia tal cual»);
  - cómo se carga el icono `close` de `mat-icon`;
  - cómo entra `_dialog.scss` sin el resto de `src/styles/`.

  También tiene que decir dónde va la página de inicio (por ejemplo `features/inicio/paginas/inicio/`) y el nombre exacto de cada fichero.

## 2026-12-01 23:55 · Planeando · diseno.md
- Intentado: escribir diseno.md a partir de spec.md y de las dos páginas de logongas.es (descargadas con `&do=export_raw`).
- Pasó: diseno.md escrito, con la subida de versión, los estilos globales, el icono ×, el árbol de `src/app/`, los servicios de `api/`, las páginas y rutas, los diálogos y los ficheros de tests nuevos. Se comprobó con `npm pack` lo siguiente:
  - Material 19.2 no tiene `matIconButton` ni `matButton`. Material 20 y 21 sí.
  - Angular 22 pide Node ^22.22.3, y el sandbox tiene 22.22.1.
  - El builder de Karma sigue en build-angular 21.
  - `azure-blue.css` solo declara variables en `html`.

  Cuatro dudas resueltas con do-factory-decidir:
  - Angular 21 con Material 21 (clara).
  - El tema, `azure-blue.css` en angular.json (juez).
  - La fuente del icono, un `<link>` a Google Fonts en index.html (juez).
  - El inicio, en `shared/common/inicio/` (`features/inicio` cayó en la refutación).
- Probaría después: tareas.md. Orden sugerido:
  1. La subida a Angular 21 con la build y los tests en verde, antes de mover nada.
  2. Material, estilos e icono.
  3. `api/`.
  4. Mover y renombrar páginas y raíz, y las rutas.
  5. Los diálogos.

  Ojo: la línea `Tests:` de las tareas de `api/` y de los diálogos es «unitarios» (Karma). El build de producción descarga la hoja de Google Fonts.

## 2026-12-01 23:45 · Planeando · tareas.md
- Intentado: descomponer diseno.md en tareas y crear progreso.md.
- Pasó: tareas.md escrito con TAREA-01 a TAREA-07, en este orden:
  - 01, subir a Angular 21. 02, Material, estilos e icono. Las dos con `Tests: no`.
  - 03, `api/`, con `Tests: unitarios`.
  - 04, la lista usa `api/` sin moverse, y reexporta `Tarea` para que `app.component.spec.ts` siga compilando.
  - 05, mover y renombrar páginas, raíz y rutas. Desde aquí los tests de siempre no compilan hasta que Depurando los mueva.
  - 06, `mlt-dialogo`, y 07, `DialogoConfirmar`, con `Tests: unitarios`.

  progreso.md creado con las siete en `[ ]`. Ninguna duda nueva: separar 04 y 05 es solo orden de trabajo y no cambia nada visible.
- Probaría después: Implementando, TAREA-01. Tras TAREA-01 y TAREA-04 conviene pasar los tests de siempre, que todavía compilan. `npm run build` no compila lo que no importa nadie: `api/` en TAREA-03 y los diálogos.

## 2026-12-01 23:58 · Implementando · TAREA-01 · Subir el cliente a Angular 21
- Intentado: terminar la subida 20→21. La vuelta anterior (93867bd, Angular 20) dejó sin commit `package.json` y `package-lock.json` ya en 21 (`@angular/core` 21.2.26, `@angular/cli` 21.2.31, TypeScript 5.9.3, instalados en `node_modules`), sin informe ni notas: no constaba si se habían aplicado las migraciones.
- Pasó:
  - `npx ng update` a secas intenta bajar el CLI `latest` (22), que pide Node ≥22.22.3, y aborta con Node 22.22.1. Con `NG_DISABLE_VERSION_CHECK=1` usa el CLI local.
  - Migraciones obligatorias relanzadas con `NG_DISABLE_VERSION_CHECK=1 npx ng update @angular/core --migrate-only --from=20.3.0 --to=21.2.26 --allow-dirty` y lo mismo para `@angular/cli` (--to=21.2.31): todas «No changes made». No se aplican las opcionales (`router-current-navigation`, `use-application-builder`). `app.config.ts` sigue con `provideZoneChangeDetection` y `angular.json` con los builders de build-angular.
  - `cd cliente && npm run build` → bien. `npx ng test --no-watch --browsers=ChromeHeadless` → 47 de 47 SUCCESS.
  - Wiki: `agents_wiki/cliente/ADR.md` nuevo con ADR-01 (Angular 21), la línea de Node en `comun/desarrollo.md` y la sección «Cliente» en `index.md`.
- Probaría después: TAREA-02 (`npm install @angular/material@21 @angular/cdk@21`, misma menor que core: 21.2). Para cualquier `ng update`/`ng add` futuro en el sandbox, poner `NG_DISABLE_VERSION_CHECK=1`.

## 2026-12-01 23:59 · Implementando · TAREA-02 · Angular Material, estilos globales y fuente del icono
- Intentado: instalar Material y CDK 21 sin `ng add`, pasar a `styles.scss` con `_dialog.scss`, el tema en `angular.json` y el `<link>` de Material Icons.
- Pasó:
  - `npm install @angular/material@~21.2.0 @angular/cdk@~21.2.0` instaló 21.2.14 (misma menor que core 21.2.26). En `package.json` quedan como `^21.2.14`, igual que el resto de `@angular/*`.
  - `cliente/src/styles.css` → `styles.scss` (git mv) con solo `@use './styles/s02_vendor/material/dialog';`. `_dialog.scss` copiado tal cual de la página de diálogos (export raw de la sección «Personalizar el contenedor de Material»).
  - `angular.json`: `styles` de build y test con `azure-blue.css` y `src/styles.scss`. `index.html`: el `<link>` de Material Icons tras el del favicon.
  - `cd cliente && npm run build` → bien (styles 7,05 kB, con `--mat-dialog-container-shape` del override; la hoja de Material Icons incrustada en `index.html`). `npx ng test --no-watch --browsers=ChromeHeadless` → 47 de 47 SUCCESS.
  - Wiki: ADR-02 y ADR-03 en `cliente/ADR.md`; página nueva `cliente/arquitectura.md` (por ahora solo versión y estilos: las tareas siguientes le añaden el árbol, `api/` y los diálogos); nota de red en «Compilar el cliente» de `comun/desarrollo.md`; `index.md`.
- Probaría después: TAREA-03, los servicios de `api/`. `npm run build` no compila lo que no importa nadie, así que conviene comprobar `api/` también con `npx tsc -p tsconfig.app.json --noEmit` o con los tests.

## 2026-12-02 00:05 · Implementando · TAREA-03 · Los servicios de `api/`
- Intentado: crear `api/` como dice el diseño: `api/api.ts` (`API_BASE_URL`, `apiUrl()`, `mensajesError()`), `api/tareas/tarea.model.ts`, `api/tareas/tareas-api.ts` (`TareasApi`: `listar`, `crear`, `cambiarCompletada`, `borrar`) y `api/health/health-api.ts` (`HealthApi.estado`). `app.component.ts` no se toca.
- Pasó:
  - `cd cliente && npm run build` → bien (main 263,95 kB, igual que antes: nadie importa `api/` todavía, así que la build no lo compila).
  - Para comprobar `api/` de verdad: un tsconfig temporal que extiende `tsconfig.json` (strict) con `include: ["src/app/api/**/*.ts"]` y `npx tsc -p` → sin errores. El fichero temporal se borró.
  - `npx ng test --no-watch --browsers=ChromeHeadless` → 47 de 47 SUCCESS.
  - Los tests `api/tareas/tareas-api.spec.ts` y `api/health/health-api.spec.ts` que cita el motivo **no** se han escrito: según el skill de Implementando los escribe Creando tests sin ver el código.
  - `mensajesError()` devuelve `[detail]` solo si `error.error?.detail` es un string; si no, `[]`. Con `?? ''` en la página da lo mismo que el `err.error?.detail ?? ''` de hoy salvo si el servidor mandara un `detail` que no es texto, que no pasa (Problem Details siempre lo da como texto).
  - Wiki: sección «Las peticiones al servidor: `api/`» en `cliente/arquitectura.md` y su `description` (también en `index.md`). Sin ADR: el diseño no tiene candidatas para `api/`.
- Probaría después: TAREA-04 (la lista usa `TareasApi` y `HealthApi`, reexportando `Tarea` desde `app.component.ts`), y los tests de `api/` en Creando tests.

## 2026-12-02 00:01 · Implementando · TAREA-04 · La lista hace sus llamadas con `api/`
- Intentado: que `app.component.ts` (sin moverlo ni renombrarlo) use `TareasApi` y `HealthApi` en vez de `HttpClient`, como dice el diseño de `TareaListado`.
- Pasó:
  - `app.component.ts` inyecta `TareasApi` y `HealthApi`; cada `this.http.…` es ahora `healthApi.estado()`, `tareasApi.listar()`, `crear(texto)`, `cambiarCompletada(id, valor)` y `borrar(id)`, con los mismos `subscribe` y la misma lógica. El error al añadir sale de `mensajesError(err)[0] ?? ''`. `Tarea` se importa de `api/tareas/tarea.model` y se reexporta con `export type { Tarea } from …` para `app.component.spec.ts`. Plantilla, CSS y lo público, sin cambios.
  - Fuera de `api/` ya nadie usa `HttpClient` (solo `provideHttpClient()` en `app.config.ts`).
  - `cd cliente && npm run build` → bien (main 264,53 kB: ahora sí entra `api/`). `npx ng test --no-watch --browsers=ChromeHeadless` → 47 de 47 SUCCESS, sin tocar `app.component.spec.ts` (ESC-03 y ESC-04).
  - Wiki: en `cliente/arquitectura.md`, que ninguna página usa `HttpClient` y cómo se saca el mensaje de error. Sin ADR.
- Probaría después: TAREA-05 (mover con `git mv` y renombrar páginas, raíz y rutas). Al quitar el selector y la reexportación de `Tarea`, los `.spec.ts` viejos dejan de compilar: es lo previsto, los mueve Depurando.

## 2026-12-02 00:10 · Implementando · TAREA-05 · Páginas, raíz y rutas en la estructura de carpetas de clase
- Intentado: mover y renombrar con `git mv` la lista, el inicio y la raíz, y partir las rutas, como dice el diseño.
- Pasó:
  - `app.component.{ts,html,css}` → `features/tarea/paginas/tarea-listado/tarea-listado.{ts,html,scss}` (`TareaListado`, sin selector, ya sin reexportar `Tarea`); `inicio.component.{ts,html}` → `shared/common/inicio/inicio.{ts,html}` (`Inicio`, sin selector); `raiz.component.{ts,html}` → `raiz.{ts,html}` (`Raiz`, `app-root`). Nuevo `features/tarea/paginas/tarea.routes.ts` (`tareaRoutes`); `app.routes.ts` con `''` → `Inicio`, `...tareaRoutes`, `'**'` → `''`; `main.ts` arranca `Raiz`.
  - En `src/app/` quedan sueltos `raiz.*`, `app.config.ts`, `app.routes.ts` y los tres `.spec.ts` viejos, que **no se han tocado**.
  - `cd cliente && npm run build` → bien (main 264,55 kB).
  - `npx ng test --no-watch --browsers=ChromeHeadless` → no compila, como estaba previsto: `app.component.spec.ts`, `app.routes.spec.ts` e `inicio.component.spec.ts` importan `./app.component` e `./inicio.component`, que ya no existen. Los mueve y ajusta Depurando a `features/tarea/paginas/tarea-listado/tarea-listado.spec.ts`, `app.routes.spec.ts` (se queda) y `shared/common/inicio/inicio.spec.ts`.
  - Wiki: ADR-04 (estructura, nombres, selectores, rutas y forma de los diálogos) y ADR-05 (inicio en `shared/common/`) en `cliente/ADR.md`; sección «Dónde va cada cosa» en `cliente/arquitectura.md`; descripciones en `index.md`.
- Probaría después: TAREA-06 (`mlt-dialogo`) y TAREA-07 (`DialogoConfirmar`), que la build no compila porque no los importa nadie: comprobarlos con un tsconfig temporal o con sus tests. TAREA-07 añade a `arquitectura.md` cómo se crea y se abre un diálogo (ADR-04 ya tiene la regla).

## 2026-12-02 00:20 · Implementando · TAREA-06 · El marco de los diálogos: `mlt-dialogo`
- Intentado: crear `shared/ui/componentes/dialogo/dialogo.{ts,html,scss}` copiándolos tal cual de la página de diálogos (`&do=export_raw`), sección «El marco: mlt-dialogo».
- Pasó:
  - Los tres ficheros se sacaron con un script del texto descargado (lo que hay entre cada `<sxh …title:dialogo.X>` y su `</sxh>`), sin tocarlos. Ofrecen `Dialogo` (`mlt-dialogo`, input `titulo`) y `ConfiguracionDialogo`. No los importa nadie (ESC-09).
  - `cd cliente && npm run build` → bien (main 264,55 kB, igual que antes: la build no compila lo que no se importa).
  - Para comprobarlo de verdad: `npx ngc -p` con un tsconfig temporal que extiende `tsconfig.json` (strictTemplates) y solo `dialogo.ts` → sin errores, plantilla incluida. El tsconfig temporal se borró.
  - Tests no ejecutados: los `.spec.ts` viejos no compilan desde TAREA-05 (los mueve Depurando). `dialogo.spec.ts` no se ha escrito: es de Creando tests.
  - Wiki: `cliente/arquitectura.md`, el árbol con `shared/ui/componentes/dialogo/` y la sección «El marco de los diálogos: `mlt-dialogo`»; su `description` también en `index.md`. Sin ADR nuevo (las candidatas ya están en la wiki).
- Probaría después: TAREA-07 (`DialogoConfirmar` y `DialogoConfirmarService`), comprobándolos también con `ngc` y un tsconfig temporal; después Creando tests (`dialogo.spec.ts`) y Depurando (los `.spec.ts` viejos).

## 2026-12-02 00:30 · Implementando · TAREA-07 · El diálogo de confirmación: `DialogoConfirmar` y su servicio
- Intentado: crear `shared/ui/dialogos/dialogo-confirmar/dialogo-confirmar.{ts,html}` y `dialogo-confirmar-service.ts` copiándolos tal cual de la página de diálogos (`&do=export_raw`), sección «Ejemplo: Confirmar».
- Pasó:
  - Los tres ficheros se sacaron con `awk` del texto descargado (lo que hay entre cada `<sxh …title:dialogo-confirmar…>` y su `</sxh>`), sin tocarlos. Ofrecen `DialogoConfirmar` (sin selector), `DatosDialogoConfirmar` y `DialogoConfirmarService.open(configuracion, texto): Promise<boolean>` (480px / 90vw por defecto, `role: 'alertdialog'`, `autoFocus: 'dialog'`). Nadie los importa (ESC-09).
  - `cd cliente && npm run build` → bien (main 264,55 kB, igual que antes).
  - `npx ngc -p` con un tsconfig temporal que extiende `tsconfig.json` (strictTemplates) y solo `dialogo-confirmar-service.ts` → rc 0, sin errores (compila también `dialogo-confirmar.ts`, su plantilla y `dialogo.ts`). El tsconfig temporal se borró.
  - Tests no ejecutados: los `.spec.ts` viejos no compilan desde TAREA-05 (los mueve Depurando). `dialogo-confirmar.spec.ts` es de Creando tests.
  - Wiki: `cliente/arquitectura.md`, el árbol con `shared/ui/dialogos/dialogo-confirmar/` y la sección «Cómo se crea y se abre un diálogo» (componente de contenido + servicio, `DialogoConfirmar`); su `description` también en `index.md`. Sin ADR nuevo: las cinco candidatas ya estaban pasadas.
- Probaría después: todas las tareas están `[x]`. Creando tests (`tareas-api.spec.ts`, `health-api.spec.ts`, `dialogo.spec.ts`, `dialogo-confirmar.spec.ts`) y Depurando (mover y ajustar los tres `.spec.ts` viejos).

## 2026-12-02 00:10 · Creando tests · tareas-api.spec.ts · TAREA-03
- Intentado: escribir `cliente/src/app/api/tareas/tareas-api.spec.ts` solo con diseno.md («`api/`» y «Tests»), spec.md (ESC-04) y las firmas públicas de `TareasApi` (sin leer los cuerpos). Seis tests con `HttpTestingController`: método, URL exacta y cuerpo de `listar()`, `crear()`, `cambiarCompletada()` (true y false) y `borrar()` (con la `HttpResponse` completa, 204), y que nada se pide sin suscribirse.
- Pasó: `npx ng test --include=…` a secas no sirve: `tsconfig.spec.json` incluye todos los `.spec.ts` y los tres viejos no compilan desde TAREA-05. Para ejecutar la clase sola: un `tsconfig.solo.tmp.json` temporal en `cliente/` que extiende `tsconfig.spec.json` con `include` solo del spec, y `npx ng test --no-watch --browsers=ChromeHeadless --ts-config=tsconfig.solo.tmp.json --include=src/app/api/tareas/tareas-api.spec.ts` → 6 de 6 SUCCESS. El tsconfig temporal se borró. Apuntado en progreso.md, «Tests».
- Probaría después: `health-api.spec.ts` (TAREA-03), con el mismo truco del tsconfig temporal para ejecutarlo solo; luego `dialogo.spec.ts` (TAREA-06) y `dialogo-confirmar.spec.ts` (TAREA-07).

## 2026-12-02 00:15 · Creando tests · health-api.spec.ts · TAREA-03
- Intentado: escribir `cliente/src/app/api/health/health-api.spec.ts` solo con diseno.md («`api/health/health-api.ts`» y «Tests»), spec.md (ESC-04) y la firma pública de `HealthApi` (`estado(): Observable<string>`), sin leer el cuerpo. Tres tests con `HttpTestingController`: `estado()` hace `GET http://localhost:8080/health` sin cuerpo y con `responseType: 'text'`, devuelve el texto tal cual, y no pide nada sin suscribirse.
- Pasó: con el mismo tsconfig temporal (`tsconfig.solo.tmp.json`, que extiende `tsconfig.spec.json` e incluye solo este spec), `npx ng test --no-watch --browsers=ChromeHeadless --ts-config=tsconfig.solo.tmp.json --include=src/app/api/health/health-api.spec.ts` → 3 de 3 SUCCESS. La primera versión del test «sin suscribirse» usaba `expectNone` y Jasmine avisaba de que no tenía expectativas: ahora comprueba `http.match(...).length` igual a 0. El tsconfig temporal se borró. Apuntado en progreso.md, «Tests».
- Probaría después: `dialogo.spec.ts` (TAREA-06, ESC-07: título, botón «Cerrar» y contenido proyectado) y luego `dialogo-confirmar.spec.ts` (TAREA-07, ESC-08), con el mismo truco para ejecutarlos solos.

## 2026-12-02 00:20 · Creando tests · dialogo.spec.ts · TAREA-06
- Intentado: escribir `cliente/src/app/shared/ui/componentes/dialogo/dialogo.spec.ts` solo con spec.md (ESC-07), diseno.md («Diálogos» y «Tests») y las firmas públicas de `dialogo.ts` (selector `mlt-dialogo`, `titulo = input.required<string>()`), sin leer `dialogo.html` ni `dialogo.ts` entero. Un componente de prueba con `<mlt-dialogo titulo="…"><p>…</p></mlt-dialogo>` se abre con `MatDialog` (con `MATERIAL_ANIMATIONS` desactivadas), como se usará de verdad: seis tests (selector, título exacto, un solo botón `aria-label="Cerrar"`, contenido proyectado, contenido detrás del título y del botón, y que la × cierra el diálogo).
- Pasó: con el tsconfig temporal (`tsconfig.solo.tmp.json`, que extiende `tsconfig.spec.json` e incluye solo este spec), `npx ng test --no-watch --browsers=ChromeHeadless --ts-config=tsconfig.solo.tmp.json --include=src/app/shared/ui/componentes/dialogo/dialogo.spec.ts`. La primera versión comprobaba también que la × cierra con `undefined`, como dice diseno.md, y falló: «Expected '' to be undefined.». Un `mat-dialog-close` sin valor da `''` en Material. ESC-07 no pide el resultado (y ESC-08 se cumple igual, porque `''` no es `true`), así que el plan está mal: va a C-01 en cambios-plan.md, y el test comprueba solo que se cierra → 6 de 6 SUCCESS. El tsconfig temporal se borró. Apuntado en progreso.md, «Tests».
- Probaría después: `dialogo-confirmar.spec.ts` (TAREA-07, ESC-08); para la ×, comprobar que `open()` da `false` sin suponer `undefined` (C-01). Después, Depurando mueve los tres `.spec.ts` viejos, y Planeando aplica C-01.

## 2026-12-02 00:35 · Planeando · diseno.md (C-01)
- Intentado: aplicar C-01 en diseno.md, «Flujo de `DialogoConfirmarService.open()`», punto 4.
- Pasó: la × (el `mat-dialog-close` sin valor de `mlt-dialogo`) ahora da `''` (cadena vacía, como cierra Material 21), que se convierte en `false`; Escape y el clic en el fondo siguen dando `undefined`. ESC-08 no cambia. No había más menciones de `undefined` en los planes. C-01 marcado `[x] · Aplicado`. tareas.md repasado contra diseno.md: su línea `Tests:` de TAREA-07 («`false` con … la ×») sigue valiendo; solo cambia `revisado-contra`. `factory/planes-desfasados.sh` → `desfasados: 0`.
- Probaría después: Creando tests, `dialogo-confirmar.spec.ts` (TAREA-07, ESC-08), comprobando que la × da `false` sin suponer `undefined`; después Depurando con los tres `.spec.ts` viejos.

## 2026-12-02 00:45 · Creando tests · dialogo-confirmar.spec.ts · TAREA-07
- Intentado: escribir `cliente/src/app/shared/ui/dialogos/dialogo-confirmar/dialogo-confirmar.spec.ts` solo con spec.md (ESC-08), diseno.md («Diálogos», «Flujo de `DialogoConfirmarService.open()`» tras C-01, y «Tests») y las firmas públicas (`DialogoConfirmarService.open(configuracion, texto): Promise<boolean>`), sin leer los cuerpos ni las plantillas. Caja negra: se llama a `open()` con el `MatDialog` real (`MATERIAL_ANIMATIONS` desactivadas) y se mira el contenedor del overlay. Nueve tests: título, texto y botones; `true` con «Aceptar»; `false` con «Cancelar», la × (`aria-label="Cerrar"`, sin suponer `undefined`, C-01), Escape (keydown en el contenedor) y clic en el fondo; `role="alertdialog"` y `aria-label` del título en el contenedor; `width` 480px y `maxWidth` 90vw del panel por defecto, y los de la configuración si vienen.
- Pasó: con el tsconfig temporal (`tsconfig.solo.tmp.json`, que extiende `tsconfig.spec.json` e incluye solo este spec), `npx ng test --no-watch --browsers=ChromeHeadless --ts-config=tsconfig.solo.tmp.json --include=src/app/shared/ui/dialogos/dialogo-confirmar/dialogo-confirmar.spec.ts` → 9 de 9 SUCCESS a la primera. El tsconfig temporal se borró. Apuntado en progreso.md, «Tests». Con esto, todas las tareas con `Tests:` tienen su clase.
- Probaría después: Depurando: mover los tres `.spec.ts` viejos a su sitio de la estructura nueva y pasar la suite completa (`cd cliente && npx ng test --no-watch --browsers=ChromeHeadless`).

## 2026-12-02 00:20 · Depurando · compilación de los tests
- Intentado: pasar la suite completa del cliente, que no se había ejecutado entera desde TAREA-05.
- Pasó:
  - Antes del arreglo, `cd cliente && npm run build` → bien; `npx ng test --no-watch --browsers=ChromeHeadless` → no compila: TS2307 en `app.component.spec.ts:5`, `app.routes.spec.ts:8-9` e `inicio.component.spec.ts:4` (importan `./app.component` e `./inicio.component`), y tres TS7006 derivados en `app.component.spec.ts` (317, 318, 332), porque `component.tareas` queda `any` sin el import.
  - Causa (do-factory-decidir, modo causa, el clasificador lo vio claro): los tests están desactualizados por un cambio deliberado de los planes, TAREA-05 (mover y renombrar a `TareaListado` e `Inicio`, sin reexportar `Tarea`), que ya preveía que Depurando los movería (spec.md, «Los tests existentes los mueve y ajusta Depurando»; diseno.md, «Árbol de `src/app/`»). Descartados: el código (la build pasa y su estructura es la del plan) y un plan (los tres planes coinciden y lo anticipan).
  - Arreglo: `git mv` de `app.component.spec.ts` → `features/tarea/paginas/tarea-listado/tarea-listado.spec.ts` y de `inicio.component.spec.ts` → `shared/common/inicio/inicio.spec.ts`; `app.routes.spec.ts` se queda. Solo cambian los `import` (`Tarea` ahora de `api/tareas/tarea.model`), `AppComponent` → `TareaListado`, `InicioComponent` → `Inicio` (también en los textos de `describe`/`it` y comentarios) y `app.component.html` → `tarea-listado.html` en dos comentarios. Mismo número de `it(` y de `expect(` que antes en los tres (39/88, 4/15, 4/7): no se ha quitado ni relajado nada.
  - Después: `cd cliente && npm run build` → bien; `npx ng test --no-watch --browsers=ChromeHeadless` → 71 de 71 SUCCESS (47 de siempre + 24 nuevos). `cd servidor && ./mvnw verify` → 30 tests, 0 fallos, BUILD SUCCESS.
  - Wiki: no nombra los tests, sin cambios. progreso.md, «Tests»: añadidos los tres movidos.
- Probaría después: nada en Depurando. Falta la red de seguridad (`factory.verificar`, con `npm ci`) y la revisión.
