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
