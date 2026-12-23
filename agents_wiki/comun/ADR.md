---
type: decision
description: "Decisiones que afectan a todo el proyecto, empezando por cómo se usa OKF en la wiki"
tags: []
---

# Decisiones comunes

Cada decisión se explica con su **Contexto**, **Decisión**, **Alternativas descartadas** y **Consecuencias**. Si una decisión cambia, se reescribe aquí; este documento no es un histórico.

## ADR-01 · La wiki es el bundle de OKF y una ruta con `/` inicial parte de `agents_wiki/`

**Contexto:** OKF trata como una unidad la carpeta que identifica su `index.md` con `okf_version`, y resuelve las rutas con `/` inicial desde esa raíz. La wiki tiene que poder copiarse o moverse sin que se rompan sus enlaces, y no tiene que ver como suya la documentación que no se mantiene.

**Decisión:** el bundle es `agents_wiki/`, y lo identifica [index.md](../index.md). En un enlace o en un atributo del frontmatter, una ruta sin `/` inicial es relativa a la carpeta del fichero que la contiene, y una ruta con `/` inicial parte de `agents_wiki/` (`/comun/ADR.md`). Una ruta con esquema (`https:`) es una URL. La regla está en [OKF.md](../OKF.md#rutas).

**Alternativas descartadas:**
- `/` como raíz del repositorio: coincide con cómo se citan las rutas de código, pero se aparta de OKF, donde lo que está fuera del bundle es externo.
- Un bundle más grande que incluya también los planes: mezcla lo que se mantiene, la wiki, con lo que no se mantiene, y la wiki no menciona los planes.

**Consecuencias:** el código, `AGENTS.md`, los skills y los planes quedan fuera del bundle: se citan en el texto con su ruta desde la raíz del repositorio. Hay un solo `index.md` con frontmatter, el de la raíz, que es además la entrada que carga `AGENTS.md`.

## ADR-02 · El `subtype` es opcional y abierto, y nada depende de él

**Contexto:** dentro de un tipo hay clases de documento distintas, y OKF no tiene un atributo para decirlo. OKF tampoco quiere una taxonomía fija: los valores de `type` son libres y quien lee acepta los que no conoce.

**Decisión:** cualquier página puede llevar un `subtype`, una clave de extensión de OKF, con la clase de documento que es dentro de su `type` (`tecnico` con `subtype: desarrollo`). Es opcional y su vocabulario es abierto: lo elige quien escribe la página, y la wiki no lleva ninguna lista de subtipos. Ningún skill ni script decide nada por él. La regla está en [wiki-update.md](../wiki-update.md#frontmatter).

**Alternativas descartadas:**
- Una lista de subtipos por tipo en la tabla de tipos de la wiki: obliga a tocar la wiki cada vez que aparece una clase de documento nueva.

**Consecuencias:** una clase nueva de página no cambia la wiki ni los skills. Como `subtype` no lleva el prefijo `x-` que OKF recomienda para las claves propias, una versión futura de OKF podría definirlo con otro significado.

## ADR-03 · Un tema se abre por su `TEMA.md`, no por un `index.md` de carpeta

**Contexto:** un tema es una carpeta con todo lo de un asunto amplio. Sus páginas son internas: solo tienen sentido leídas después de la idea del tema, así que necesita una entrada que la explique y liste esas páginas. OKF resuelve las carpetas con un `index.md` que lista lo que hay en ellas.

**Decisión:** la entrada de un tema es su `TEMA.md`, con `type: tema`: explica la idea del tema y lista sus páginas con una frase de cada una. Las demás páginas del tema llevan el tag `noindex` y el `type` que les corresponde, y desde fuera del tema solo se enlaza su `TEMA.md`. Las reglas están en [wiki-update.md](../wiki-update.md#temas).

**Alternativas descartadas:**
- Un `index.md` en la carpeta con la lista, y la idea del tema en una página normal: la lista queda separada de la idea y pone a la vista las páginas internas, que no se leen sin ella.
- Renombrar `TEMA.md` a `index.md`: la idea del tema deja de ser un concepto, porque en OKF un `index.md` no lleva `type` ni `description`.

**Consecuencias:** `TEMA.md`, `type: tema` y `noindex` son convenciones propias, válidas en OKF porque sus tipos y tags son libres. `noindex` no impide encontrar una página interna buscando en la wiki: solo dice que no se enlaza desde fuera ni aparece en `index.md`.

## ADR-04 · Los puertos son fijos: 8080 el servidor y 4200 el cliente

**Contexto:** el `justfile` estándar permite cambiar los puertos con `BACK_PORT` y `FRONT_PORT` en un `.env`, pero el cliente lleva escrita la URL de la API (`cliente/src/app/api/api.ts`) y los controladores, el origen que admiten (`@CrossOrigin`).

**Decisión:** la app usa siempre 8080 y 4200. `just start` falla con un aviso si alguno está ocupado.

**Alternativas descartadas:**
- Que el cliente y el CORS respeten `BACK_PORT` y `FRONT_PORT`: obliga a cambiar código de la app solo para que conviva con otros proyectos en el mismo equipo.

**Consecuencias:** para arrancar la app hay que liberar antes esos puertos. Cambiarlos en el `.env` deja al cliente sin servidor.

## ADR-05 · Claude se lanza en GitHub Actions con `claude -p`, no con la action oficial

**Contexto:** `anthropics/claude-code-action` ya sabe lanzar Claude Code en un workflow.

**Decisión:** el workflow instala Claude Code y ejecuta `claude -p`, y el push lo hace otro job. La regla se aplica en [claude-en-github.md](claude-en-github.md).

**Alternativas descartadas:**
- `claude-code-action`: comprueba el permiso de quien lanza, pero no el del autor de un issue cuyo texto sea el prompt, y está pensada para crear sus propias ramas y comentarios.

**Consecuencias:** la comprobación de permisos y la subida de los cambios son código propio, en `.github/`, y hay que mantenerlos.

## ADR-06 · Un issue solo lanza a Claude si su autor y quien pone la etiqueta tienen escritura

**Contexto:** el repositorio es público y cualquiera puede crear un issue, cuyo texto es el prompt.

**Decisión:** la señal es la etiqueta `claude`, y el workflow consulta a GitHub el permiso de las dos personas antes de arrancar Claude. La regla se aplica en [claude-en-github.md](claude-en-github.md).

**Alternativas descartadas:**
- Fiarse solo de la etiqueta: un desconocido podría esconder instrucciones en el texto, por ejemplo en un comentario HTML, y que alguien la pusiera sin verlas.

**Consecuencias:** para atender el issue de un desconocido, alguien con escritura crea otro con sus palabras.

## ADR-07 · El progreso de un plan lo copia al issue un script, no Claude

**Contexto:** al aplicar un plan desde un issue se quiere ver en él qué tareas van hechas. Claude no recibe el `GITHUB_TOKEN`, y `/do-plan-aplicar` ya marca cada tarea en el fichero del plan.

**Decisión:** `.github/claude/progreso.py` corre a la vez que Claude, lee los checks de los ficheros y los copia a un comentario del issue. El token lo reciben solo los pasos que lo lanzan. La regla se aplica en [claude-en-github.md](claude-en-github.md).

**Alternativas descartadas:**
- Pedir a Claude en el prompt que cree y edite el comentario: hay que darle el token, gasta de la suscripción y puede olvidarse de marcar una tarea.

**Consecuencias:** el progreso depende del formato de los checks de `/do-plan-aplicar`: si cambia, hay que cambiar el script. El script y Claude comparten máquina y usuario, así que el token no está aislado de él; por eso solo puede leer el repositorio y escribir en issues.
