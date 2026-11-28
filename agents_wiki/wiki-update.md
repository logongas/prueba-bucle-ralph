---
type: esquema
description: "Reglas para escribir en la wiki: qué se documenta, nombres, frontmatter, temas, decisiones e índice"
tags: []
---

# Cómo se modifica la wiki

Cómo está organizada y cómo se lee está en [wiki-read.md](wiki-read.md), que hay que conocer antes de escribir. La fuente de todo lo que se escribe es el código del proyecto.

## Formato

La wiki sigue OKF (Open Knowledge Format): una carpeta de Markdown con frontmatter YAML en la que toda página lleva `type`, y `index.md` es el punto de entrada. Lo que se usa de OKF está en [OKF.md](OKF.md), que hay que conocer antes de escribir. Se escribe en castellano. Es Markdown estándar y no depende de ninguna herramienta.

## Qué se documenta

- Qué hace la aplicación, para quién y con qué conceptos del dominio.
- Cómo está construida: arquitectura de cada parte, cómo se comunican, modelo de datos, convenciones.
- Por qué es así: decisiones tomadas y alternativas descartadas.
- Cómo se compila, se prueba, se configura y se arranca, y cómo se trabaja (commits, issues).

**Fuera:**
- Lo que ya dice el código y se consulta en él.
- El histórico de cambios.
- Las instrucciones generales para agentes, que van en `AGENTS.md`.
- Los planes: **la wiki nunca enlaza ni menciona los planes**. Cuando un plan se aplica, lo que valga de él se reescribe en la wiki. Si la wiki apuntara a un plan, el agente leería como vigente un documento que nadie mantiene.

## Nombres

- Ficheros en minúsculas con `-` entre palabras, salvo siglas (`ADR.md`).
- `index.md` está reservado para el índice y `TEMA.md` para la entrada de un tema.
- Una carpeta por parte del proyecto: `comun/` para lo común y una por cada aplicación (por ejemplo `servidor/` y `cliente/`), cada una con su `ADR.md`.

## Frontmatter

Todas las páginas, salvo `index.md`, llevan:

```yaml
---
type: intencion | tecnico | decision | glossary | tema | esquema | sin-tipo
subtype: opcional, qué clase de documento es dentro de su type
description: Una frase que dice qué contiene la página
tags: []
---
```

- Sin `title`: el nombre de la página es su `# Título`, y es el texto de su enlace en `index.md`. Si cambia, se cambia también el índice.
- El `type` se elige con la tabla de tipos de [wiki-read.md](wiki-read.md#tipos). `tema` solo lo lleva un `TEMA.md`; `esquema` solo `wiki-read.md`, `wiki-update.md` y `OKF.md`; `glossary` solo las páginas de glosario; `sin-tipo` es para lo que aún no tiene tipo.
- `subtype` es opcional y abierto (ADR-02 de [comun/ADR.md](comun/ADR.md)). Se escribe en minúsculas, sin tildes ni ñ y con guiones.
- Una página puede llevar además `sources`, con los materiales de los que deriva (ver [OKF.md](OKF.md#sources)).
- Un valor que lleve `: ` va entre comillas, para que el frontmatter sea YAML válido.
- `description` es la misma frase que acompaña a la página en `index.md`. Si cambia una, se cambia la otra.
- El tag `noindex` marca una página que no se enlaza desde fuera de su tema ni aparece en `index.md`: lo llevan todos los `.md` de un tema salvo su `TEMA.md`.

## Cómo se añade o cambia una página

- Cuando algo cambia se reescribe la página que lo describe, sin entradas "antes era X, ahora es Y" ni nombres o rutas que ya no existen.
- Las rutas siguen la regla de OKF (ver [OKF.md](OKF.md#rutas) y ADR-01 de [comun/ADR.md](comun/ADR.md)).
- Se cita el código con rutas relativas a la raíz del repositorio, y con línea cuando ayuda. Lo que no se pueda comprobar en el código no se afirma.
- No se copian listas que ya están en el código: se dice dónde consultarlas.
- Una decisión nueva va en el fichero de decisiones de su tema o, si no es de ningún tema, en el `ADR.md` de su parte, y la regla que sale de ella se escribe también en la página que la aplica. Si solo está en el ADR, el agente que lee la página que la aplica no la ve.
- Si una página contradice al código, se corrige la página. Si contradice a otra página, se corrigen las dos para que digan lo mismo.

## Glosario

- Siempre hay uno en la parte común: [comun/glosario.md](comun/glosario.md).
- Un término por línea, en orden alfabético: el término en negrita, dos puntos y la definición en una o dos frases. Así se encuentra con `grep` sin abrir el fichero.
- El código usa el término del glosario. Si el agente necesita una palabra nueva para nombrar algo, la añade al glosario.
- Solo lo que no es del oficio: "endpoint" o "DTO" no entran.

## Temas

Un tema es una carpeta con todo lo necesario sobre un asunto amplio. Puede estar en cualquier carpeta de la wiki.

- Su única entrada es `TEMA.md`, con `type: tema` (ADR-03 de [comun/ADR.md](comun/ADR.md)).
- Lo primero del contenido de `TEMA.md` es un índice de todos los ficheros del tema, cada uno con una frase de lo que contiene.
- Es cerrado: desde fuera solo se enlaza su `TEMA.md`. Dentro, los ficheros pueden enlazarse entre sí.
- No contiene otros temas: no hay ningún `TEMA.md` en sus subcarpetas. Si crece mucho, se parte en varios temas.
- Todos sus `.md` salvo `TEMA.md` llevan el tag `noindex`, y cada uno el `type` que le corresponde.
- Sus decisiones van en su propio fichero de decisiones.
- Subcarpetas opcionales: `templates/`, `examples/`, `references/`, `scripts/` y `assets/`. Si algo se puede hacer con un script en vez de gastar tokens, se hace con un script.

## Decisiones

Un fichero de decisiones es el que lleva `type: decision`; lo habitual es que se llame `ADR.md`. Cada decisión es una sección con este formato:

```markdown
## ADR-01 · Título que dice la decisión

**Contexto:** qué problema había.
**Decisión:** qué se hace.
**Alternativas descartadas:** qué se probó o se pensó y por qué no.
**Consecuencias:** qué implica.
```

- El número es correlativo dentro del fichero (`ADR-01`, `ADR-02`…) y no se reutiliza. Una decisión nueva va al final con el número siguiente.
- El título dice la decisión, no el asunto: "Las tareas se guardan en memoria", no "Persistencia".
- Si una decisión cambia, se reescribe; si deja de valer, se quita. No se dejan dos decisiones que se contradigan ni se escribe "antes era…".
- La regla que sale de una decisión se escribe también en la página que la aplica.

## Índice

[index.md](index.md) es la entrada que carga `AGENTS.md`. Empieza con un resumen del proyecto y qué documenta la wiki, y después lista todas las páginas agrupadas por carpeta (de cada tema, solo su `TEMA.md`; nunca las que llevan el tag `noindex`), una por línea, con su `# Título` como texto del enlace y su `description`:

```
- [Título](carpeta/pagina.md) — description de la página
```

Al crear, mover o borrar una página, o al cambiar su `# Título` o su `description`, se actualiza `index.md`.
