---
type: plan
title: Especificación de la refactorización del cliente Angular
description: Cómo queda el cliente después de reordenarlo en la estructura de carpetas de clase y de añadirle los diálogos, y cómo se comprueba que lo que ve quien lo usa no cambia.
---

# Especificación de la refactorización del cliente Angular

El cliente Angular se reorganiza en la estructura de carpetas de clase y se le añaden el marco de los diálogos y un diálogo de confirmación, listos para usarse más adelante. Quien use la aplicación no debe notar ningún cambio.

## Intención

El issue no pide nada nuevo para quien usa la lista de tareas. Lo que pide es que el código del cliente siga la estructura de carpetas que se usa en los proyectos de Angular de clase, para que cada cosa tenga un sitio conocido. También pide que tenga ya los diálogos, para que el primer issue que necesite uno solo tenga que abrirlo. Por eso:

- todo lo que ya hace la aplicación se mantiene igual: rutas, inicio, lista y llamadas al servidor;
- lo nuevo (los diálogos) no lo usa todavía ninguna página.

Las dos fuentes que manda el issue, y que valen como parte de este plan:

- Estructura de carpetas: https://logongas.es/doku.php?id=clase:daw:diw:angular-estructura-carpetas
- Diálogos: https://logongas.es/doku.php?id=clase:daw:diw:angular-dialogos

## Contexto

- El cliente está en `cliente/`, con Angular 19 (`cliente/package.json`). No tiene Angular Material, y los estilos globales están en `cliente/src/styles.css` (CSS, no SASS).
- Todo está suelto en `cliente/src/app/`:
  - `raiz.component.*`: la raíz, con selector `app-root` y solo `<router-outlet />`. La arranca `main.ts`.
  - `app.routes.ts`: `''` → `InicioComponent`, `'tareas'` → `AppComponent` y `'**'` → `''`.
  - `inicio.component.*`: la página de inicio, que solo tiene el enlace «Lista de tareas» a `/tareas`. Su selector es `app-inicio`.
  - `app.component.*`: la página de la lista. Tiene la interfaz `Tarea` y hace ella misma, con `HttpClient`, todas las llamadas al servidor (`http://localhost:8080`): `GET /health`, `GET /tareas`, `POST /tareas`, `PATCH /tareas/{id}` y `DELETE /tareas/{id}`. Su selector también es `app-root`.
- El servidor tiene dos controllers: `HealthController` (`GET /health`) y `TareasController` (`/tareas`), en `servidor/src/main/java/com/example/servidor/`. El servidor no cambia en este issue.
- Lo que hace hoy el cliente lo fijan los planes de issues anteriores y lo comprueban tres ficheros de tests:
  - `cliente/src/app/app.routes.spec.ts`: las rutas (issue 20).
  - `cliente/src/app/inicio.component.spec.ts`: el inicio (issue 20).
  - `cliente/src/app/app.component.spec.ts`: la lista (issues 3 a 16).

  Los tres importan los componentes por su ruta y su nombre de clase actuales.
- La wiki no documenta el cliente. Las órdenes para compilarlo y probarlo están en `agents_wiki/comun/desarrollo.md`.

## Criterios de aceptación

### ESC-01 · Las rutas no cambian

- `/` muestra la página de inicio.
- `/tareas` muestra la lista de tareas.
- Cualquier otra URL (por ejemplo `/no-existe`) redirige a `/` y muestra el inicio.
- Pulsar el enlace del inicio lleva a `/tareas`.

Lo comprueba lo mismo que hoy comprueba `app.routes.spec.ts`.

### ESC-02 · La página de inicio no cambia

La página de inicio tiene un único elemento: un enlace `<a>` con el texto exacto «Lista de tareas», que apunta a `/tareas`. No tiene ningún otro texto.

Lo comprueba lo mismo que hoy comprueba `inicio.component.spec.ts`.

### ESC-03 · La lista de tareas no cambia

La página de la lista se ve y se comporta igual que antes de la refactorización:

- Título y servidor: el `<h1>` «Lista de tareas» y debajo el estado del servidor.
- Tarea nueva:
  - El campo tiene `placeholder` y `aria-label` «Escribe una tarea nueva».
  - «Añadir tarea» añade la tarea al recibir 201 y limpia el campo y el error.
  - Si el servidor da error, se muestra su `detail`.
- Lista vacía: con la lista vacía se ve «No hay tareas», sin contador.
- Con tareas:
  - Arriba, el contador «N/M tareas».
  - El botón «Borrar completadas», desactivado si no hay ninguna completada.
  - Cada tarea con su casilla, su texto y su botón «Borrar».
  - Debajo de la lista, «N pendientes».
- Marcar o desmarcar una tarea la cambia al recibir la respuesta del servidor, y si el servidor falla, la casilla vuelve a como estaba.
- Borrar una tarea la quita al recibir 204. «Borrar completadas» borra todas las completadas.

Lo comprueba lo mismo que hoy comprueba `app.component.spec.ts`.

### ESC-04 · Las llamadas al servidor no cambian

El cliente hace al servidor exactamente las mismas peticiones que antes, con los mismos métodos, URLs y cuerpos:

- `GET http://localhost:8080/health`
- `GET` y `POST http://localhost:8080/tareas`
- `PATCH` y `DELETE http://localhost:8080/tareas/{id}`

Lo único que cambia es desde dónde se hacen. Ninguna página ni componente usa `HttpClient` directamente. Lo usan los servicios de `api/`, y las URLs las monta `apiUrl()` a partir de `API_BASE_URL` (ESC-05).

### ESC-05 · El código está en la estructura de carpetas de clase

Dentro de `cliente/src/app/`, cada fichero está en la carpeta que le corresponde según la página de estructura de carpetas:

- **`api/`**
  - `api/api.ts`, con `API_BASE_URL`, `apiUrl()` y `mensajesError()`.
  - Una carpeta por controller del servidor, en kebab-case y sin `Controller`: `api/tareas/` y `api/health/`.
  - Cada carpeta lleva su servicio `<controller>-api.ts` y los `.model.ts` de lo que devuelve. La interfaz `Tarea` pasa a ser un modelo de `api/tareas/`.
- **`features/tarea/`** (la funcionalidad, en singular):
  - `paginas/tarea.routes.ts`, con la ruta de la lista.
  - La página de la lista en su carpeta, dentro de `paginas/`.
- **`shared/ui/componentes/dialogo/`**: el marco de los diálogos (ESC-07).
- **`shared/ui/dialogos/dialogo-confirmar/`**: el diálogo de confirmación (ESC-08).
- **En la raíz de `src/app/`** solo quedan el componente raíz, la configuración de la aplicación y las rutas de la aplicación, que incluyen las de `features/tarea/paginas/tarea.routes.ts`. Ningún otro componente queda suelto ahí.
- **Las carpetas vacías no se crean.** Si una carpeta no tiene nada (`core/`, `api/views/`, `features/tarea/dialogos/`, `features/tarea/componentes/`…), no existe.
- **Nombres:** los ficheros y las clases siguen la página, sin el sufijo `.component` / `Component`. Por ejemplo, `tarea-listado.ts` y `TareaListado`, o `dialogo-confirmar.ts` y `DialogoConfirmar`.

`diseno.md` dice dónde va la página de inicio y el nombre exacto de cada fichero y cada clase.

### ESC-06 · Selectores como dice la página

- Las páginas que crea el router (el inicio y la lista) y los diálogos no tienen selector.
- Los componentes con selector usan el prefijo `mlt-` (`mlt-dialogo`).
- El componente raíz conserva `app-root`, que es el que usa `cliente/src/index.html`.

### ESC-07 · El marco de los diálogos: `mlt-dialogo`

En `shared/ui/componentes/dialogo/` está el componente `Dialogo`, con selector `mlt-dialogo`, y la interfaz `ConfiguracionDialogo` (`titulo`, y opcionales `width` y `maxWidth`). Sus ficheros son los de la página de diálogos (`dialogo.ts`, `dialogo.html`, `dialogo.scss`), copiados sin cambios.

- Pinta una cabecera con el título que recibe y un botón × con `aria-label="Cerrar"`.
- Debajo pinta el contenido que se le pasa.
- Pulsar la × cierra el diálogo.

También se añade `_dialog.scss`, la personalización del contenedor de Material, en `src/styles/s02_vendor/material/`, como dice la página. Los diálogos se abren con `MatDialog` de Angular Material.

### ESC-08 · El diálogo de confirmación: `DialogoConfirmar`

En `shared/ui/dialogos/dialogo-confirmar/` están el componente `DialogoConfirmar` y su servicio `DialogoConfirmarService`, como en el ejemplo «Confirmar» de la página de diálogos:

- **Cómo se abre:** con `DialogoConfirmarService.open(configuracion: ConfiguracionDialogo, texto: string)`, que devuelve `Promise<boolean>`.
- **Qué muestra:** dentro de `mlt-dialogo`, con el título de la configuración, se ve el texto y dos botones, «Cancelar» y «Aceptar».
- **Qué devuelve:** `true` solo si se pulsa «Aceptar». «Cancelar», la ×, Escape o un clic en el fondo devuelven `false`.
- **Cómo se configura:**
  - Ancho de 480px y ancho máximo de 90vw, salvo que la configuración diga otra cosa.
  - `role` `alertdialog` y `aria-label` igual al título.
- **Desde dónde se abre:** el servicio es el único sitio desde el que se abre este diálogo. Quien lo use inyecta `DialogoConfirmarService`, nunca `MatDialog`.

### ESC-09 · Ninguna página usa todavía los diálogos

Ninguna página abre un diálogo. Comparada con la de antes del issue, la aplicación en el navegador se ve y se comporta igual (ESC-01 a ESC-04).

### ESC-10 · Compila y los tests de siempre pasan en su sitio nuevo

- Pasan las dos órdenes del cliente de `agents.config.js` (`factory.verificar`): `npm ci && npm run build` y `npx ng test --no-watch --browsers=ChromeHeadless`.
- Los tests que había antes siguen existiendo, junto al componente que prueban y con sus nuevas rutas y nombres de clase. Comprueban lo mismo que antes: no se ha quitado ni relajado ninguna comprobación.

## Decisiones

### El cliente sigue la estructura de carpetas y la forma de los diálogos de las páginas de clase

**Contexto:** el issue pide refactorizar el cliente siguiendo la página de estructura de carpetas y añadir los modales de la página de diálogos. Hasta ahora el cliente no tenía ninguna regla de dónde va cada cosa.

**Decisión:**

- Carpetas: `api/` (una carpeta por controller), `features/<funcionalidad>/paginas|dialogos|componentes` y `shared/ui|common`.
- Nombres: sin el sufijo `.component`.
- Selectores: páginas y diálogos sin selector, y `mlt-` en los componentes que lo llevan.
- Diálogos: cada uno es un componente de contenido dentro de `mlt-dialogo` más un servicio con `open(ConfiguracionDialogo, …)`, que es el único sitio desde el que se abre con `MatDialog`.

**Alternativas descartadas:**

- Mover los ficheros a carpetas por tipo (`components/`, `services/`): no es lo que pide el issue.

**Consecuencias:** todo componente, servicio o diálogo nuevo del cliente tiene un sitio fijo y un nombre que se deduce de la página.

Candidata a ADR: agents_wiki/cliente/ADR.md

### Se añaden el marco `mlt-dialogo` y solo `DialogoConfirmar`

**Contexto:** el issue dice «añadiendo los modales para su futuro uso», sin decir cuáles. La página de diálogos escribe dos completos, `DialogoMensaje` (el tutorial «Crear un diálogo nuevo») y `DialogoConfirmar` (el «Ejemplo: Confirmar»). El árbol de `shared/` de la página de estructura solo lista `dialogos/dialogo-confirmar/`. Lo resolvió `do-factory-decidir` en modo diseño: el clasificador no lo vio claro, se defendieron y refutaron las dos opciones, y solo sobrevivió esta.

**Decisión:** se añaden el marco `mlt-dialogo` (con `ConfiguracionDialogo` y `_dialog.scss`) y `DialogoConfirmar` con su servicio, en las carpetas del árbol de la página de estructura.

**Alternativas descartadas:**

- Marco, `DialogoMensaje` y `DialogoConfirmar`: `dialogo-mensaje/` no está en el árbol de `shared/` de la página de estructura. En la página de diálogos solo es el ejemplo con el que se explica cómo se crea un diálogo, así que añadirlo es añadir algo que el issue no pide.
- Solo el marco: no añade ningún modal, y el issue pide «los modales».

**Consecuencias:** quien necesite otro diálogo genérico lo crea en `shared/ui/dialogos/<nombre>/` siguiendo el mismo patrón.

### Los tests existentes los mueve y ajusta Depurando

**Contexto:** al mover y renombrar los componentes, `app.component.spec.ts`, `app.routes.spec.ts` e `inicio.component.spec.ts` dejan de compilar, porque importan las rutas y las clases de antes. Comprueban justo lo que ESC-01 a ESC-03 piden mantener. Lo resolvió `do-factory-decidir` en modo diseño (el clasificador lo vio claro).

**Decisión:**

- Implementando mueve y renombra el código y no toca los tests: su skill dice que los tests existentes «no se arreglan» en esa fase.
- Después, Depurando arregla los tests que no compilan:
  - mueve cada `.spec.ts` junto a su componente;
  - cambia solo los `import`, los nombres de clase y las rutas;
  - no quita ni relaja ninguna comprobación.

  Su skill dice que un test está desactualizado cuando un cambio pedido por los planes cambió lo que comprueba, y que se arregla sin debilitarlo.
- Creando tests escribe solo los tests nuevos que pidan las líneas `Tests:` de `tareas.md`.

**Alternativas descartadas:**

- Que Implementando mueva también los tests: va contra «no se arreglan» de su skill y contra «lo que no es de la fase no se toca» (`factory/contrato.md`).
- Que Creando tests reescriba los tests desde cero y borre los viejos: no es su cometido, y escribirlos sin leer el código perdería lo que ya comprueban las 751 líneas de `app.component.spec.ts`.

**Consecuencias:** entre Implementando y Depurando, la suite de Karma no compila. Es el flujo normal de la fábrica: la suite tiene que estar en verde antes de fusionar (ESC-10), no tras cada tarea.

## Documentación

- Nueva `agents_wiki/cliente/arquitectura.md` (`type: tecnico`): la estructura de carpetas del cliente, los nombres, los selectores y cómo se crea y se abre un diálogo, enlazando las dos páginas de clase.
- Nuevo `agents_wiki/cliente/ADR.md` (`type: decision`): la decisión candidata de arriba.
- `agents_wiki/index.md`: una sección «Cliente» con las dos páginas nuevas.
- `agents_wiki/comun/desarrollo.md`: solo si cambian las órdenes para instalar, compilar o probar el cliente (lo dirá `diseno.md`, por ejemplo si hay que subir de versión Angular para Angular Material).

## Dudas

Ninguna.

## Descartado

- `DialogoMensaje` (ver Decisiones).
- Usar ya `DialogoConfirmar` en alguna acción de la lista, por ejemplo al borrar: cambiaría lo que ve quien usa la aplicación, y el issue pide los modales «para su futuro uso».

## Fuera de alcance

- El servidor.
- Cualquier cambio visible en la aplicación: textos, aspecto, nuevas pantallas, menú o marco con cabecera y pie (`shared/common/main-layout`).
- El sistema de diseño (`src/styles/` con todo su SASS y los tokens `--mlt-sys-*`), que la página de estructura remite a otra página de clase que el issue no enlaza. Solo entra `_dialog.scss`, porque lo pide la página de diálogos. Hasta que exista el sistema de diseño, los tokens no tienen valor.
- `core/` (autenticación, guards, interceptores): no hay inicio de sesión (`agents_wiki/comun/producto.md`).
- El `<title>` y el `lang` de `cliente/src/index.html`.
