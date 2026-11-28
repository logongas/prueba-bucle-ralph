---
type: esquema
description: "Lo básico de OKF que sigue la wiki: bundle, frontmatter, sources, rutas e índice"
tags: []
sources:
  - resource: https://okf.md/spec/
    title: Especificación de OKF
---

# Lo que se usa de OKF

La wiki sigue [OKF (Open Knowledge Format)](https://okf.md/spec/), versión 0.3: una carpeta de Markdown con frontmatter YAML que se lee sin ninguna herramienta. Aquí está solo lo que se usa de él y cómo; lo demás se consulta en la especificación. Lo propio de la wiki (sus tipos, temas y decisiones) está en [wiki-read.md](wiki-read.md) y [wiki-update.md](wiki-update.md).

## Bundle

- El **bundle** es `agents_wiki/`: esa carpeta es su raíz, y la identifica su [index.md](index.md), que es el único `index.md` con frontmatter (`okf_version`, `title`, `description`).
- Lo que está fuera de `agents_wiki/` (el código, `AGENTS.md`, los skills, los planes) no forma parte del bundle.
- Un **concepto** es un `.md` con frontmatter y un `type`. Un `.md` sin `type` no es un concepto y no molesta.
- `index.md` y `log.md` son nombres reservados en cualquier carpeta: no se usan para una página.
- Lo que empieza por `.` (`.obsidian/`) no forma parte del bundle.

## Frontmatter

El frontmatter va entre dos líneas `---` al principio del fichero y tiene que ser YAML válido: un valor que lleve `: ` o empiece por un carácter especial va entre comillas.

| Atributo | De OKF | Qué es |
|----------|--------|--------|
| `type` | Sí, el único obligatorio | Qué clase de documento es. Sus valores son libres: OKF no tiene una lista y quien lee acepta los que no conoce |
| `description` | Sí | Una frase que resume el documento; es la que se copia en `index.md` |
| `tags` | Sí | Lista de etiquetas transversales |
| `sources` | Sí | De dónde sale el documento (ver [Sources](#sources)) |
| `subtype` | No, es una clave de extensión | Qué clase de documento es dentro de su `type`. Opcional y de valores libres |

- Las páginas no llevan `title`: su nombre es su `# Título`. Solo lo lleva el `index.md` de la raíz, porque OKF lo pide para el bundle.
- OKF permite añadir claves propias y obliga a quien edita un fichero a conservar las que no conoce. No se usan `resource`, `generated`, `verified`, `status`, `superseded_by` ni `stale_after`.

## Sources

`sources` dice de qué materiales deriva un documento, sean de dentro o de fuera del bundle. Lo puede llevar cualquier página. Es una lista con una entrada por fuente:

```yaml
sources:
  - resource: arquitectura.md
  - resource: /comun/ADR.md
  - resource: https://angular.dev/guide/signals
    title: Guía de signals de Angular
```

- `resource` es obligatorio en cada entrada: una ruta (ver [Rutas](#rutas)) o una URL. `title` es opcional.
- Cuando un `resource` apunta a otro documento del bundle, quien lee puede seguir a su vez los `sources` de ese documento.

## Rutas

Un enlace de Markdown y un atributo que contiene una ruta (`sources[].resource`) se resuelven igual:

| Cómo empieza | Desde dónde se resuelve | Ejemplo |
|--------------|-------------------------|---------|
| Con un esquema | Es una URL | `https://okf.md/spec/` |
| Con `/` | Desde la raíz del bundle, `agents_wiki/` | `/comun/ADR.md` |
| Con cualquier otra cosa | Desde la carpeta del fichero que la contiene | `../comun/ADR.md` |

- Las dos formas de dentro del bundle valen; se usa la que quede más corta y clara.
- Solo `[texto](destino)` es un enlace. Los `[[wikilinks]]` no lo son.
- Lo que está fuera de `agents_wiki/` es externo al bundle: se cita en el texto con su ruta desde la raíz del repositorio (`servidor/src/...`), no con una ruta con `/`.

## Índice

Un `index.md` lista lo que hay en su carpeta, una entrada por línea con la `description` del documento, para elegir qué leer sin abrir nada. Solo el de la raíz del bundle lleva frontmatter.
