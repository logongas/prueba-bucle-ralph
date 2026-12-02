---
type: plan
title: Diseño de la refactorización del cliente Angular
description: Versión de Angular y Material, estilos globales, árbol de ficheros del cliente, servicios de api/, rutas y diálogos, con lo que cambia en cada fichero.
sources:
  - resource: spec.md
revisado-contra: 6dfb88d8ab53d8ca2f491bbdb7323a3fd50fbca3
---

# Diseño de la refactorización del cliente Angular

Cómo queda el cliente para cumplir [spec.md](spec.md) (ESC-01 a ESC-10). Explica cómo se sube de versión para poder usar los diálogos de la página de clase, dónde va cada fichero, qué ofrecen los servicios de `api/` y cómo se monta cada diálogo.

## Intención

[spec.md](spec.md) dice qué tiene que pasar: la estructura de carpetas de clase, los diálogos listos para usar y la aplicación igual que antes. Este plan fija los detalles que el spec deja abiertos, para que Implementando no tenga que decidir nada:

- **La versión.** La página de diálogos está escrita para Angular Material 20 o posterior, y su código se copia tal cual. El cliente está en Angular 19 y no tiene Material.
- **Dónde va cada cosa.** El sitio y el nombre de cada fichero y de cada clase, incluida la página de inicio.
- **Cómo hablan las páginas con el servidor.** Qué hacen los servicios de `api/`, sin cambiar ni una petición (ESC-04).
- **Qué hace falta para que Material funcione.** El tema, `_dialog.scss` y la fuente del icono ×, sin que cambie nada visible (ESC-09).

## Contexto

- El cliente de hoy y lo que comprueban sus tests están en [spec.md](spec.md), «Contexto». El código y las páginas de clase que sigue este plan son las fuentes de [spec.md](spec.md), «Intención».
- **Por qué Material 19 no sirve.** Con `npm pack` se ha comprobado lo siguiente:
  - En Material 19.2.19, `MatIconButton` solo tiene el selector `button[mat-icon-button]`, y `MatButton` no acepta `matButton`.
  - En Material 20 y 21 existen `button[matIconButton]` y `button[matButton]` (`matButton="filled"`).
  - Con Material 19, `dialogo.html` y `dialogo-confirmar.html` compilan, pero sus botones quedan sin directiva y sin estilo.
- **Qué versión se puede usar.**
  - Material 21.2 pide `@angular/core` ^21 y no depende de `@angular/animations`. `MatDialog` es `providedIn: 'root'`, así que no hay que declararlo en ningún provider.
  - Angular 21 acepta Node `^20.19 || ^22.12 || >=24`. El sandbox tiene Node 22.22.1.
  - Angular 22 pide Node `^22.22.3`, así que no se puede usar en el sandbox.
  - Angular 20 salió el 2025-05-28 y su soporte LTS ya ha acabado.
  - `@angular-devkit/build-angular` 21 sigue trayendo el builder de Karma, que es el que usa `npx ng test --no-watch --browsers=ChromeHeadless`.
- **Los estilos de Material.**
  - `@angular/material/prebuilt-themes/azure-blue.css` es una sola regla `html{…}` con variables `--mat-sys-*` (6,9 kB). No pinta ningún elemento.
  - Las variables `--mlt-sys-*` que usan `dialogo.scss`, `_dialog.scss` y las clases `l-flex…` de `dialogo-confirmar.html` son del sistema de diseño, que está fuera de alcance ([spec.md](spec.md), «Fuera de alcance»). Mientras no exista, esos valores no aplican y Material usa su valor por defecto (`--mat-sys-*`).
- **El icono ×.** `MatIcon` pinta `close` con la fuente de la clase `material-icons`. Sin esa fuente se ve la palabra «close».
- **El formato de los errores.** El servidor responde a los errores con Problem Details, y el mensaje va en `detail` (`agents_wiki/servidor/ADR.md`, ADR-04).

## Subida de versión

En `cliente/`, en este orden:

1. **Angular 20.** `npx ng update @angular/core@20 @angular/cli@20`.
2. **Angular 21.** `npx ng update @angular/core@21 @angular/cli@21`. `ng update` sube también TypeScript, a la versión que pide el compilador de la 21 (≥5.9 y <6.1).
3. **Material.** `npm install @angular/material@21 @angular/cdk@21`, con la misma versión menor que `@angular/core`.

Al hacerlo:

- **No se usa `ng add @angular/material`.** Añadiría Roboto, la clase `mat-typography` en el `<body>` y un tema propio, y la aplicación se vería distinta (ESC-09). Lo que sí hace falta se añade a mano (ver «Estilos globales» y «El icono ×»).
- **De las migraciones de `ng update` se aplican solo las obligatorias.** Las opcionales no se aplican: ni pasar a zoneless, ni cambiar el builder, ni pasar de Karma a Vitest. `app.config.ts` conserva `provideZoneChangeDetection({ eventCoalescing: true })`, y `angular.json` sigue con los builders de `@angular-devkit/build-angular`.
- **`package-lock.json` se regenera** y entra en el commit, porque `npm ci` lo necesita (ESC-10).

Las órdenes de compilar, probar y arrancar no cambian (`agents_wiki/comun/desarrollo.md`).

## Estilos globales

```
cliente/src/
├─ styles.scss                         antes styles.css (vacío)
└─ styles/
   └─ s02_vendor/
      └─ material/
         └─ _dialog.scss               copiado tal cual de la página de diálogos
```

- `src/styles.css` pasa a llamarse `src/styles.scss`. Su único contenido es:

  ```scss
  @use './styles/s02_vendor/material/dialog';
  ```

- `angular.json` tiene el mismo array `styles` en `build` y en `test`:

  ```json
  "styles": [
    "@angular/material/prebuilt-themes/azure-blue.css",
    "src/styles.scss"
  ]
  ```

- `_dialog.scss` es el de la página de diálogos, sección «Personalizar el contenedor de Material», sin cambios.
- No se crea nada más en `src/styles/`: el resto del sistema de diseño está fuera de alcance.

## El icono ×

En el `<head>` de `cliente/src/index.html`, justo después del `<link rel="icon" …>`, se añade:

```html
<link href="https://fonts.googleapis.com/icon?family=Material+Icons" rel="stylesheet">
```

- El resto de `index.html` no cambia: ni `<title>`, ni `lang`, ni `<app-root>`.
- El build de producción descarga esta hoja para incrustarla, así que `npm run build` necesita salir a `fonts.googleapis.com`. Desde el sandbox responde 200.
- Los tests de Karma no usan `index.html`, así que no dependen de esa descarga.

## Árbol de `src/app/`

Con los nombres de [spec.md](spec.md), ESC-05: sin `.component` ni `Component`. Solo se crean las carpetas que llevan algo.

```
cliente/src/
├─ main.ts                                    arranca Raiz desde './app/raiz'
└─ app/
   ├─ raiz.ts, raiz.html                      Raiz, selector app-root (antes raiz.component.*)
   ├─ app.config.ts                           sin cambios
   ├─ app.routes.ts, app.routes.spec.ts       rutas de la aplicación
   ├─ api/
   │  ├─ api.ts                               API_BASE_URL, apiUrl(), mensajesError()
   │  ├─ health/
   │  │  └─ health-api.ts                     HealthApi (HealthController)
   │  └─ tareas/
   │     ├─ tareas-api.ts                     TareasApi (TareasController)
   │     └─ tarea.model.ts                    Tarea
   ├─ shared/
   │  ├─ common/
   │  │  └─ inicio/
   │  │     ├─ inicio.ts, inicio.html          Inicio, sin selector (antes inicio.component.*)
   │  │     └─ inicio.spec.ts                  (antes inicio.component.spec.ts)
   │  └─ ui/
   │     ├─ componentes/
   │     │  └─ dialogo/
   │     │     └─ dialogo.ts, dialogo.html, dialogo.scss       Dialogo, mlt-dialogo; ConfiguracionDialogo
   │     └─ dialogos/
   │        └─ dialogo-confirmar/
   │           ├─ dialogo-confirmar.ts, dialogo-confirmar.html DialogoConfirmar, sin selector
   │           └─ dialogo-confirmar-service.ts                 DialogoConfirmarService
   └─ features/
      └─ tarea/
         └─ paginas/
            ├─ tarea.routes.ts                tareaRoutes
            └─ tarea-listado/
               ├─ tarea-listado.ts, tarea-listado.html, tarea-listado.scss   TareaListado, sin selector
               └─ tarea-listado.spec.ts       (antes app.component.spec.ts)
```

Desaparecen `app.component.*`, `inicio.component.*` y `raiz.component.*`. Los `.spec.ts` que ya existían los mueve Depurando ([spec.md](spec.md), «Los tests existentes los mueve y ajusta Depurando»), y este árbol dice adónde van. Los tests nuevos van junto a lo que prueban (ver «Tests»).

## `api/`

### `api/api.ts`

```ts
export const API_BASE_URL = 'http://localhost:8080';

/** URL completa de una ruta del API. `ruta` empieza por '/': apiUrl('/tareas'). */
export function apiUrl(ruta: string): string;

/** Los mensajes de una respuesta de error: [detail] si el cuerpo trae un `detail` de texto; si no, []. */
export function mensajesError(error: HttpErrorResponse): string[];
```

### `api/tareas/tarea.model.ts`

```ts
export interface Tarea {
  id: number;
  texto: string;
  completada: boolean;
}
```

Es la misma interfaz que hoy está en `app.component.ts`.

### `api/tareas/tareas-api.ts`

`@Injectable({ providedIn: 'root' })`. Hace las peticiones con `HttpClient` y devuelve el `Observable`, sin suscribirse y sin tratar los errores: eso sigue en la página.

| Método | Petición | Devuelve |
| --- | --- | --- |
| `listar()` | `GET apiUrl('/tareas')` | `Observable<Tarea[]>` |
| `crear(texto: string)` | `POST apiUrl('/tareas')` con `{ texto }` | `Observable<Tarea>` |
| `cambiarCompletada(id: number, completada: boolean)` | `PATCH apiUrl('/tareas/' + id)` con `{ completada }` | `Observable<Tarea>` |
| `borrar(id: number)` | `DELETE apiUrl('/tareas/' + id)` con `observe: 'response'` | `Observable<HttpResponse<unknown>>` |

### `api/health/health-api.ts`

`@Injectable({ providedIn: 'root' })`.

| Método | Petición | Devuelve |
| --- | --- | --- |
| `estado()` | `GET apiUrl('/health')` con `responseType: 'text'` | `Observable<string>` |

No lleva `.model.ts`: devuelve texto.

Las URLs, los métodos y los cuerpos son exactamente los de hoy (ESC-04). Los tests que ya existen esperan `http://localhost:8080/tareas` y `http://localhost:8080/tareas/{id}`, y siguen valiendo.

## Páginas y rutas

### `TareaListado` (antes `AppComponent`)

La plantilla y el CSS pasan sin cambios: el CSS va a `tarea-listado.scss`, que es CSS válido. En el componente:

- **El decorador.** Pierde el `selector` y conserva `imports: [FormsModule]`.
- **Lo público no cambia.** Se mantienen los mismos nombres y el mismo comportamiento, porque el test movido los usa:
  - las propiedades `estadoServidor`, `textoNuevaTarea`, `mensajeError` y `tareas`;
  - los métodos `ngOnInit()`, `cambiarCompletada(tarea, event)`, `anadirTarea()`, `borrarCompletadas()` y `borrarTarea(tarea)`;
  - los getters `tareasPendientes` y `hayCompletadas`.
- **Las llamadas al servidor.** Inyecta `TareasApi` y `HealthApi` en vez de `HttpClient`, y cada `this.http.…` pasa a ser la llamada equivalente del servicio. Los `subscribe` y su lógica no cambian:
  - si el PATCH falla, la casilla vuelve a como estaba;
  - la tarea solo se quita si el DELETE devuelve 204;
  - `error: () => {}` en el borrado.
- **El error al añadir.** `this.mensajeError = mensajesError(err)[0] ?? ''`, que da lo mismo que el `err.error?.detail ?? ''` de hoy.
- **El tipo.** Importa `Tarea` de `api/tareas/tarea.model`.

### `Inicio` (antes `InicioComponent`)

Solo cambian el nombre, la carpeta y que no tiene selector. Conserva `imports: [RouterLink]` y la plantilla `<a routerLink="/tareas">Lista de tareas</a>`.

### `Raiz` (antes `RaizComponent`)

Solo cambian el nombre de la clase y de los ficheros. Conserva el selector `app-root` y `<router-outlet />`. `main.ts` hace `bootstrapApplication(Raiz, appConfig)`.

### Rutas

`features/tarea/paginas/tarea.routes.ts`:

```ts
export const tareaRoutes: Routes = [
  { path: 'tareas', component: TareaListado }
];
```

`app.routes.ts`:

```ts
export const routes: Routes = [
  { path: '', component: Inicio },
  ...tareaRoutes,
  { path: '**', redirectTo: '' }
];
```

Son las mismas rutas, en el mismo orden y con componentes que se cargan desde el principio, como hoy (ESC-01).

## Diálogos

Los ficheros salen de la página de diálogos ([spec.md](spec.md), «Intención») y se copian **tal cual**, con sus `import` relativos. Funcionan porque el árbol es el de la página.

| Fichero | Sección de la página |
| --- | --- |
| `shared/ui/componentes/dialogo/dialogo.ts` | «El marco: mlt-dialogo», `dialogo.ts` |
| `shared/ui/componentes/dialogo/dialogo.html` | «El marco: mlt-dialogo», `dialogo.html` |
| `shared/ui/componentes/dialogo/dialogo.scss` | «El marco: mlt-dialogo», `dialogo.scss` |
| `shared/ui/dialogos/dialogo-confirmar/dialogo-confirmar.ts` | «Ejemplo: Confirmar», `dialogo-confirmar.ts` |
| `shared/ui/dialogos/dialogo-confirmar/dialogo-confirmar.html` | «Ejemplo: Confirmar», `dialogo-confirmar.html` |
| `shared/ui/dialogos/dialogo-confirmar/dialogo-confirmar-service.ts` | «Ejemplo: Confirmar», `dialogo-confirmar-service.ts` |
| `src/styles/s02_vendor/material/_dialog.scss` | «Personalizar el contenedor de Material» |

Lo que ofrecen:

```ts
// dialogo.ts
export interface ConfiguracionDialogo { titulo: string; width?: string; maxWidth?: string; }
@Component({ selector: 'mlt-dialogo', … }) export class Dialogo { readonly titulo = input.required<string>(); }

// dialogo-confirmar.ts
export interface DatosDialogoConfirmar { titulo: string; texto: string; }
export class DialogoConfirmar { readonly data = inject<DatosDialogoConfirmar>(MAT_DIALOG_DATA); }

// dialogo-confirmar-service.ts
@Injectable({ providedIn: 'root' })
export class DialogoConfirmarService {
  open(configuracion: ConfiguracionDialogo, texto: string): Promise<boolean>;
}
```

### Flujo de `DialogoConfirmarService.open()`

1. Monta `data = { titulo: configuracion.titulo, texto }`.
2. Llama a `MatDialog.open(DialogoConfirmar, …)` con estas opciones:
   - `data`;
   - `width`: `configuracion.width`, o `'480px'` si no viene;
   - `maxWidth`: `configuracion.maxWidth`, o `'90vw'` si no viene;
   - `ariaLabel`: el título;
   - `role: 'alertdialog'`;
   - `autoFocus: 'dialog'`.
3. `DialogoConfirmar` pinta `<mlt-dialogo [titulo]>` con el texto y los botones «Cancelar» (`[mat-dialog-close]="false"`) y «Aceptar» (`[mat-dialog-close]="true"`).
4. Cuando se cierra, espera a `afterClosed()` y devuelve `true` solo si el resultado es `true`. Se pueden dar cuatro casos:
   - «Aceptar» da `true`;
   - «Cancelar» da `false`;
   - la ×, que es el `mat-dialog-close` sin valor de `mlt-dialogo`, da `''` (cadena vacía: así cierra Material 21 un `mat-dialog-close` sin valor), que se convierte en `false`;
   - Escape o un clic en el fondo dan `undefined`, que también se convierte en `false` (ESC-08).

Ninguna página inyecta `DialogoConfirmarService` (ESC-09). Como el servicio no se usa, el build lo deja fuera del bundle inicial.

## Tests

Los tests los escribe Creando tests, como pidan las líneas `Tests:` de `tareas.md`. Todos son de Karma (unitarios) y van junto a lo que prueban:

| Fichero | Qué prueba |
| --- | --- |
| `api/tareas/tareas-api.spec.ts` | Método, URL y cuerpo de cada método, con `HttpTestingController` (ESC-04) |
| `api/health/health-api.spec.ts` | `GET http://localhost:8080/health` como texto (ESC-04) |
| `shared/ui/componentes/dialogo/dialogo.spec.ts` | Título, botón «Cerrar» y contenido proyectado (ESC-07) |
| `shared/ui/dialogos/dialogo-confirmar/dialogo-confirmar.spec.ts` | `open()` devuelve `true` o `false` según cómo se cierre, y abre con `alertdialog`, el `aria-label` y los anchos (ESC-08) |

Los tres `.spec.ts` que ya existían los mueve Depurando (ver «Árbol de `src/app/`»).

## Decisiones

### El cliente sube a Angular 21 y añade Angular Material 21

**Contexto:** la página de diálogos dice que `dialogo.*` «se copian tal cual» ([spec.md](spec.md), ESC-07), y sus plantillas usan `matIconButton` y `matButton="filled"`, que solo existen desde Material 20. El cliente está en Angular 19. Lo resolvió `do-factory-decidir` en modo diseño (el clasificador lo vio claro).

**Decisión:** subir con `ng update` de 19 a 20 y de 20 a 21, un salto cada vez, y añadir `@angular/material` y `@angular/cdk` 21 con `npm install`, sin `ng add`.

**Alternativas descartadas:**

- Angular 20: cumple, pero su soporte LTS ya ha acabado, y la 21 cuesta un salto más de `ng update`.
- Angular 22: pide Node ≥22.22.3, y el sandbox tiene 22.22.1.
- Quedarse en Angular 19 con Material 19 y adaptar las plantillas (`mat-icon-button`, `mat-flat-button`): incumple «se copian tal cual».

**Consecuencias:**

- El cliente pasa a TypeScript 5.9 y necesita Node `^20.19`, `^22.12` o `>=24`.
- El código que se copie de las páginas de clase escritas para Material 20 o posterior funciona sin adaptarlo.

Candidata a ADR: agents_wiki/cliente/ADR.md

### El tema de Material es el precompilado `azure-blue.css`, en `angular.json`

**Contexto:** Material necesita sus variables `--mat-sys-*` para que el diálogo tenga fondo, color y tipografía. El sistema de diseño de clase, que traerá su propia parte de Material, está fuera de alcance. Lo resolvió `do-factory-decidir` en modo diseño: las dos opciones sobrevivieron a la refutación y el juez eligió la más fácil de deshacer y la más simple.

**Decisión:**

- `@angular/material/prebuilt-themes/azure-blue.css` va en el array `styles` de `angular.json` (build y test), antes de `src/styles.scss`.
- `src/styles.scss` solo hace `@use` de `_dialog.scss`.

**Alternativas descartadas:**

- `@include mat.theme((color: mat.$azure-palette, typography: Roboto, density: 0))` en `styles.scss`: obliga a elegir ya paleta, tipografía y densidad, que son decisiones del sistema de diseño.
- Mantener `styles.css` y meter `_dialog.scss` directamente en `angular.json`: la página de estructura dice que el SASS global se referencia desde `styles.scss`.

**Consecuencias:**

- No cambia nada visible, porque el tema solo declara variables.
- Cuando llegue el sistema de diseño, su tema sustituye esta entrada de `angular.json`.
- Hasta entonces, los diálogos se ven con los colores de `azure-blue`, sin el relleno ni la tipografía de los `--mlt-sys-*`, y los botones de `DialogoConfirmar` no van alineados a la derecha (sus clases `l-flex…` aún no existen).

Candidata a ADR: agents_wiki/cliente/ADR.md

### La fuente del icono se carga de Google Fonts, en `index.html`

**Contexto:** `mlt-dialogo` pinta la × con `<mat-icon>close</mat-icon>`. Sin la fuente `material-icons` se ve la palabra «close», y [spec.md](spec.md), ESC-07, pide un botón ×. Lo resolvió `do-factory-decidir` en modo diseño: no cargarla quedó descartado, las otras dos opciones sobrevivieron y el juez eligió la más fácil de deshacer y la más simple.

**Decisión:** un `<link>` a `https://fonts.googleapis.com/icon?family=Material+Icons` en el `<head>` de `index.html`, como hace `ng add @angular/material`.

**Alternativas descartadas:**

- El paquete npm `material-icons` importado desde los estilos: añade una dependencia y copia a `dist` unos 1,86 MB de fuentes (diez ficheros) para usar uno de 128 kB. Para deshacerlo hay que tocar `package.json`, el lockfile y el `import`.
- No cargarla: la × se vería como «close».

**Consecuencias:**

- El build de producción y el navegador tienen que poder llegar a `fonts.googleapis.com`. Sin red, la × se ve como «close», pero el botón sigue funcionando y su `aria-label` es «Cerrar».
- Las páginas actuales no descargan la fuente, porque ninguna usa iconos.

Candidata a ADR: agents_wiki/cliente/ADR.md

### La página de inicio va a `shared/common/inicio/`

**Contexto:** [spec.md](spec.md), ESC-05, deja a este plan dónde va el inicio. La página de estructura reserva `features/<funcionalidad>/` para «una funcionalidad del menú», y `shared/common/<nombre>/` para una «pieza propia de esta app que no es funcionalidad (marco, login)». La aplicación no tiene menú, y el inicio solo es un enlace a la lista. Lo resolvió `do-factory-decidir` en modo diseño: solo sobrevivió esta opción.

**Decisión:** `shared/common/inicio/inicio.ts` (`Inicio`, sin selector), con la ruta `''` puesta directamente en `app.routes.ts`.

**Alternativas descartadas:**

- `features/inicio/paginas/inicio/` con `inicio.routes.ts`: el inicio no es una funcionalidad del menú, que es lo que la página pide para `features/`.

**Consecuencias:**

- `features/` solo tiene funcionalidades con su propia opción de menú.
- Si algún día el inicio pasa a ser una opción del menú, se mueve a `features/`.
- Cuando llegue el marco (`main-layout`), irá al lado, en `shared/common/`.

Candidata a ADR: agents_wiki/cliente/ADR.md

## Documentación

Lo que ya dice [spec.md](spec.md), «Documentación», con este detalle:

- **`agents_wiki/cliente/arquitectura.md`**: el árbol de este plan, Angular 21 con Material 21, los estilos globales (el tema precompilado y `_dialog.scss`), la fuente de iconos, y cómo se crea y se abre un diálogo.
- **`agents_wiki/cliente/ADR.md`**: las decisiones candidatas de [spec.md](spec.md) y de este plan.
- **`agents_wiki/comun/desarrollo.md`**: no cambia, porque las órdenes son las mismas.

## Dudas

Ninguna.

## Descartado

- `ng add @angular/material`: cambia el aspecto de la aplicación (Roboto y `mat-typography` en el `<body>`).
- Las migraciones opcionales de `ng update` (zoneless, cambiar el builder, Vitest): no las pide el issue y cambian cómo se compila o se prueba.
- Que los servicios de `api/` se suscriban o traten los errores: obligaría a cambiar la lógica de la página, que tiene que quedar igual (ESC-03).
- Lo descartado en las Decisiones de arriba y en [spec.md](spec.md).

## Fuera de alcance

Lo de [spec.md](spec.md), y además:

- Dar valor a los `--mlt-sys-*` o a las clases `l-flex…`, que son del sistema de diseño.
- Cargar Roboto.
