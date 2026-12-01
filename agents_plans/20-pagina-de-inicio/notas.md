## 2026-12-01 · Planeando · tareas.md (nuevo)
- Intentado: escribir `tareas.md`, el único plan del issue. Las URLs, el texto del enlace, la URL inexistente y el reparto del código no los decía el issue: se resolvieron con `do-factory-decidir` (clasificador, tres razonadores, tres refutadores y juez).
- Pasó: plan escrito con dos tareas (InicioComponent; router con raíz nueva, `/` inicio, `/tareas` lista con AppComponent sin tocar, `**` a `/`). Sin dudas para la persona. Creado `progreso.md` con las dos tareas en `[ ]`. No se ha compilado ni probado nada.
- Probaría después: nada; sigue Implementando. Ojo: AppComponent no se mueve para que `app.component.spec.ts` siga compilando.

## 2026-12-01 16:03 · Implementando · TAREA-01 · Componente de la página de inicio
- Intentado: crear `InicioComponent` standalone (`cliente/src/app/inicio.component.ts`, selector `app-inicio`, importa `RouterLink`) con plantilla `inicio.component.html` que solo tiene `<a routerLink="/tareas">Lista de tareas</a>`. Sin estilos.
- Pasó: `cd cliente && npm run build` → bundle generado sin errores, pero no compila el componente porque aún no lo alcanza `main.ts`. Por eso también se pasó `npx ngc` con un tsconfig temporal que extiende `cliente/tsconfig.json` (strictTemplates) y solo incluye `inicio.component.ts` → exit 0. Wiki sin cambios (el plan dice que no documenta el cliente). No se han ejecutado tests.
- Probaría después: TAREA-02 (router y `RaizComponent`); con ella el build ya compila `InicioComponent`.

## 2026-12-01 16:04 · Implementando · TAREA-02 · Router: el inicio en «/» y la lista en «/tareas»
- Intentado: crear `cliente/src/app/app.routes.ts` (`''` → `InicioComponent`, `'tareas'` → `AppComponent`, `'**'` → `redirectTo: ''`), añadir `provideRouter(routes)` en `app.config.ts` sin quitar los otros providers, crear `RaizComponent` (`raiz.component.ts` y `.html` con solo `<router-outlet />`, selector `app-root`, importa `RouterOutlet`) y arrancarlo desde `main.ts`. `AppComponent` e `index.html` sin tocar.
- Pasó: `cd cliente && npm run build` → Application bundle generation complete, exit 0 (ahora sí compila `InicioComponent`). Tests existentes: `cd cliente && npx ng test --no-watch --browsers=ChromeHeadless` → 39 de 39 SUCCESS. Wiki sin cambios (el plan no documenta el cliente ni tiene candidatas a ADR).
- Probaría después: Creando tests para TAREA-01 y TAREA-02 (rutas `/`, `/tareas`, el enlace y `/no-existe` → `/`).

## 2026-12-01 16:07 · Creando tests · InicioComponent · TAREA-01
- Intentado: crear `cliente/src/app/inicio.component.spec.ts` (Jasmine/Karma, `provideRouter([])` para `RouterLink`) a partir de la tarea y la firma pública de `InicioComponent`, sin leer su plantilla: un único elemento y es un `<a>`, texto exacto «Lista de tareas», `href` `/tareas` y ningún otro texto en la página.
- Pasó: `cd cliente && npx ng test --no-watch --browsers=ChromeHeadless --include src/app/inicio.component.spec.ts` → 4 de 4 SUCCESS. Apuntada en `progreso.md`, «Tests».
- Probaría después: la clase de TAREA-02 (con las rutas de `app.routes.ts` y `RouterTestingHarness`: `/` muestra el enlace, `/tareas` la lista, pulsar el enlace lleva a `/tareas`, `/no-existe` acaba en `/`).

## 2026-12-01 16:09 · Creando tests · app.routes.spec.ts · TAREA-02
- Intentado: crear `cliente/src/app/app.routes.spec.ts` (Jasmine/Karma, `provideRouter(routes)` con las rutas de `app.routes.ts`, `RouterTestingHarness`, y `provideHttpClientTesting` porque la lista pide datos al crearse) desde la tarea y las firmas públicas (`routes`, `InicioComponent`, `AppComponent`), sin leer los cuerpos: `/` muestra `InicioComponent` con un único enlace «Lista de tareas» a `/tareas`; `/tareas` muestra `AppComponent`; pulsar el enlace lleva a `/tareas` con la lista; `/no-existe` acaba en `/` con el inicio.
- Pasó: `cd cliente && npx ng test --no-watch --browsers=ChromeHeadless --include src/app/app.routes.spec.ts` → 4 de 4 SUCCESS. Apuntada en `progreso.md`, «Tests». Con esta, todas las tareas que piden tests tienen su clase.
- Probaría después: Depurando, con la suite entera del cliente (`npx ng test --no-watch --browsers=ChromeHeadless`) y la verificación.

## 2026-12-01 16:12 · Depurando · nada que hacer
- Intentado: ejecutar todo tras 950cc71 y 0ffa626 (los tests de `inicio.component.spec.ts` y `app.routes.spec.ts`): `cd servidor && ./mvnw test`, `cd cliente && npm run build` y `cd cliente && npx ng test --no-watch --browsers=ChromeHeadless`.
- Pasó: servidor BUILD SUCCESS, 30 tests, 0 fallos. Cliente: build sin errores; Karma compila con los tests y 47 de 47 SUCCESS (39 de antes + 8 nuevos). No se ha tocado código ni tests; wiki sin cambios.
- Probaría después: nada; la fase Depurando queda terminada.
