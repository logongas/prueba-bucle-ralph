---
description: Catálogo de los datos que hay que sacar de cada issue para el panel del prototipo 5 y por dónde se puede sacar cada uno - la telemetría de la fábrica (coste de la IA, modelos, fases, tiempos), la conversación de Claude (el coste que se pierde en un timeout), el commit del squash con JGit (tamaño, tipo, preguntas) y la calidad del producto, solo Java (JaCoCo, la herramienta de CRAP de EducaFlowBuildTools, JavaParser, PMD CPD) - con las trampas de cada fuente.
sources:
  - resource: idea2.md
  - resource: prototipo-5-gestion.html
  - resource: datos-5.js
---

# Los datos del panel: qué hace falta de cada issue y de dónde sale

El panel es el de [`prototipo-5-gestion.html`](prototipo-5-gestion.html) (la idea, en [`idea2.md`](idea2.md)). Este documento solo dice **qué dato hace falta de cada issue** y **por dónde se puede sacar**: el fichero, el campo, la librería o la API. No dice cómo se programa ni quién lo hace.

Por ahora el software que se mide son ficheros **Java, XML, HTML y Markdown**, y las métricas de calidad son **solo de Java**.

Hay cuatro fuentes:

1. **La telemetría de la fábrica**: `agents_plans/<N>-<slug>/telemetria.jsonl`.
2. **La conversación de Claude** de cada sesión. Solo hace falta para el coste que la telemetría pierde.
3. **El commit del squash** del issue, `<tipo>(#N): <título>`.
4. **El código del producto** en ese commit, con sus tests pasados.

## 1 · Coste de la IA, modelos, fases y tiempos: la telemetría

Cada línea de `telemetria.jsonl` es una sesión de agente, una red de seguridad o el principio o el final de una vuelta. Su formato está en `software-factory/engine/internal/protocolos/telemetry/line.go`.

| Dato del issue | Para qué gráficas | De dónde sale |
| --- | --- | --- |
| **Coste** | coste de un issue, histograma, gasto por periodo, eficiencia | `coste_usd` de cada sesión, sumado |
| **Coste por modelo** | gasto por periodo y modelo, reparto por fase y modelo | `modelos[<modelo>].coste_usd` de cada sesión (ver la trampa 3) |
| **Coste por fase** | reparto del gasto por fase | `coste_usd` agrupado por la **etapa**, que se saca de `sesion` (ver la trampa 2) |
| **Horas de máquina** | KPI, plazo partido, histograma de máquina | `duracion_ms` de las sesiones y de las redes de seguridad (sin las de `dentro_de_sesion: true`) |
| **Horas de máquina por modelo y por fase** | plazo por periodo y modelo, horas por fase | `duracion_ms` por la etapa y por el modelo principal de la sesión (el de más coste en `modelos`); la red de seguridad no tiene modelo |
| **Vueltas de depuración** | eficiencia «depuración → coste» | `vuelta` distintas con `sesion: "do-factory-fase-depurando"` |
| **¿Preguntó a una persona?** | % de issues que preguntan | alguna línea con `fase: "Humano"` |
| **Espera a una persona** | plazo partido, tiempo en contestar una duda | el hueco entre el final de cada sesión con `fase: "Humano"` (`inicio_ms` + `duracion_ms`) y el `inicio_ms` de la línea siguiente del issue |
| **Inicio del issue** | plazo | `inicio_ms` de su primera línea; si hay líneas `sesion: "vuelta"`, el de la primera vuelta |
| **Fin del issue** | plazo, agrupar por periodo | la fecha del commit del squash (sección 3) o, si no se tiene, el final de la última línea |

El coste es `total_cost_usd` de Claude Code: **precio de lista**, no lo que se paga con una suscripción. Para el panel vale, porque lo que se compara es dónde se va el dinero y cómo evoluciona.

### Trampa 1: el coste que se pierde en un timeout

Una sesión que acaba por **timeout**, o sin el `result` de Claude (`sin JSON`, la VM muere…), queda con `coste_usd`, `tokens` y `modelos` a `null`. El dinero sí se gastó, y suele ser el más caro: una sesión de fase que llega al límite es de las más largas. En los datos reales hay una (issue 18, vuelta 11).

**De dónde se puede sacar: de la conversación de Claude**, que agent-sandbox recoge en la carpeta de trabajo de la fábrica:

- La sesión está en `issues/<N>/sesiones/<…>/salida/native/claude-projects/<proyecto>/<session_id>.jsonl`, y cada subagente en `<session_id>/subagents/agent-*.jsonl`.
- Cada línea `"type": "assistant"` trae `message.model` y `message.usage`, con `input_tokens`, `output_tokens`, `cache_read_input_tokens` y `cache_creation_input_tokens`.
- Un mismo mensaje ocupa varias líneas con el mismo `message.id`: se cuenta una vez por `message.id`.
- El coste de cada modelo = sus tokens × su precio de lista (entrada, salida, caché leída y caché escrita, en $ por millón). Los precios no están en ningún fichero: hace falta una tabla de precios por modelo.

**Sin comprobar:** que agent-sandbox (`lib/agent_sandbox/collect.py`) recoge `native/` también cuando mata al agente por el límite del host. El único timeout real del issue 18 duró un minuto, cuando el límite de una fase es de 2 horas: también está por mirar qué pasó.

### Trampa 2: `fase` no es la fase de trabajo

`fase` es la columna del tablero en esa vuelta. Además de `Planeando`, `Implementando`, `Creando tests` y `Depurando`, vale `Humano`, `Respondido`, `Terminado` y `Error`. Y en las sesiones `siguiente-fase` es **la fase a la que decide ir**: la que decide terminar lleva `Terminado`; la que decide preguntar, `Humano`.

Si se agrupa por `fase`, salen «fases» con coste que no son trabajo, y el coste de decidir se mezcla con el de trabajar. No es poco: en los datos reales, `siguiente-fase` gasta **10,33 $ de 52,83 $, el 20 %**.

La fase de verdad, la **etapa**, sale del campo `sesion`:

| `sesion` | Etapa |
| --- | --- |
| `do-factory-fase-<x>` | la fase de trabajo, la que dice `fase` |
| `siguiente-fase` | decidir la fase |
| `dudas-respuestas` | leer las respuestas a las dudas |
| `cerrar-respuestas` | leer la revisión final |
| `fusionar` | fusionar |
| `red de seguridad` | verificación (sin IA, solo tiempo) |

### Trampa 3: una sesión usa varios modelos

Casi todas las sesiones de fase llevan Haiku en los subagentes. El coste por modelo sale de `modelos`, no de asignar toda la sesión a su modelo principal, que es lo que hace el prototipo. Comprobado en los datos reales: `coste_usd` es la suma de `modelos[m].coste_usd`. El tiempo, en cambio, no se puede repartir entre modelos, porque los subagentes van en paralelo.

`modelos` viene en dos formatos: en los datos reales los tokens van sueltos (`{"coste_usd":…,"entrada":…}`), y en el código actual del motor van dentro de `tokens`.

### Trampa 4: las esperas

- **«Resto» del plazo** = plazo − máquina − espera a una persona: el tiempo en cola y entre vueltas.
- **La revisión final** también es tiempo de una persona: va desde la red de seguridad de `Terminado` hasta el `cerrar-respuestas` siguiente. Si no se separa, cae en «resto».
- Las líneas `sesion: "vuelta"` dan el principio y el final de cada vuelta, también lo que no es sesión (git, push, comentarios). Los datos más antiguos no las tienen.

## 2 · Del commit del squash: tipo, tamaño y preguntas, con JGit

Al cerrar, la fábrica junta el issue en un commit `<tipo>(#N): <título>` en la rama de desarrollo. Todo esto sale de ese commit sin la API de GitHub, así que se puede sacar también para los issues ya cerrados.

**Librería: JGit** (`org.eclipse.jgit:org.eclipse.jgit`).

| Dato del issue | Para qué gráficas | De dónde sale |
| --- | --- | --- |
| **Número, tipo y título** | tasa de defectos, issues a revisar | el asunto del commit (`RevCommit.getShortMessage()`), con `^(\w+)\(#(\d+)\): (.*)` |
| **Fecha de cierre** | agrupar por periodo, fin del plazo | `RevCommit.getCommitTime()` |
| **Líneas añadidas, modificadas y eliminadas** | líneas por periodo, tallas, «por cada 100 líneas» | `DiffFormatter.scan(padre, commit)` da un `DiffEntry` por fichero, y `DiffFormatter.toFileHeader(entry).toEditList()`, sus `Edit`: `INSERT` son añadidas, `DELETE` eliminadas, y en un `REPLACE` de *a* líneas por *b*, modificadas = mín(a, b) y la diferencia son añadidas o eliminadas. Es el criterio de `cloc --diff` |
| **Código o tests** | reparto entre código y tests, «tests en el cambio → cobertura» | la ruta del `DiffEntry`: tests son los `.java` de `src/test/java`; código, los `.java` de `src/main/java` y los `.xml` y `.html` |
| **Ficheros cambiados** | contexto | el número de `DiffEntry` que cuentan |
| **Preguntas a una persona** | preguntas por periodo, histograma de preguntas, «preguntas → plazo» | `agents_plans/<N>-<slug>/dudas.md` en el árbol del commit (`TreeWalk.forPath`): las dudas `## D-nn` distintas; 0 si no está |

- **Qué ficheros cuentan:** `.java`, `.xml` y `.html`, y nunca los de `agents_plans/` ni `agents_wiki/`, que van en el mismo commit pero no son producto. El Markdown no cuenta en el tamaño del issue, porque casi todo son planes y wiki.
- **En este repositorio el cliente es Angular** y el TypeScript no cuenta. Por ejemplo, `feat(#16)` cambió 1 línea de HTML y 105 de un `.spec.ts`, así que saldría con 1 línea y 0 de tests.
- **`dudas.md`** también tiene las dudas que se hace la propia fábrica, como la del `#4` («10 vueltas seguidas sin terminar»).

## 3 · La calidad del producto al cerrar: solo Java

Es una **foto del producto entero** en el commit del squash, no solo de lo que cambió el issue: el código de `src/main/java`.

**Decisión (2026-12-20): cada issue se valora por el cambio, no por la foto.** La foto apenas se mueve de un commit al siguiente (un commit cambia decenas de líneas de un producto de cien mil), así que el panel enseña, para cada indicador, **la diferencia con el commit anterior** (positiva o negativa) y, en un periodo, **la media de esas diferencias por issue**; también los histogramas, tramo a tramo. La foto se sigue guardando: hace falta para calcular el cambio y para la «calidad al empezar el issue» (deuda técnica → coste). En los JSON de `metricas/` el cambio va en `calidad_cambio` (lo añade `metricas/calidad_cambio.py`: la calidad del issue − la del anterior, campo a campo; `null` en el primer issue si tiene padre). La tasa de defectos no es del producto y sigue siendo el % de issues `fix` del periodo.

| Dato del issue | Indicador del panel | Librería o herramienta | De dónde sale |
| --- | --- | --- | --- |
| **Cobertura de líneas**, del producto y de cada fichero | cobertura de código e histograma | **JaCoCo** (`jacoco.xml`) | contador `LINE` de `report` (el producto) y de cada `sourcefile` (cada fichero) |
| **Complejidad ciclomática** de cada método | complejidad media e histograma | **JaCoCo** | contador `COMPLEXITY` de cada `method` |
| **CRAP** de cada método | % de métodos con CRAP > 30 e histograma | **herramienta de CRAP** de `EducaFlowBuildTools` (paquete `com.educaflow.common.buildtools.crap`) | `JacocoReportReader` lee `jacoco.xml` y `MetricasMetodo.crap()` da CC² × (1 − cobertura de instrucciones)³ + CC. Por línea de órdenes, `crap.Main <jacocoXml> <destino> <umbral> <origen>` deja `crap.csv` con todos los métodos |
| **Líneas de cada método** | tamaño de función e histograma | **JavaParser** (`com.github.javaparser:javaparser-core`) | cada `MethodDeclaration` y `ConstructorDeclaration`: las líneas de su cuerpo que no están vacías ni son solo comentario |
| **Líneas de cada fichero** | tamaño de fichero e histograma | **JavaParser** | lo mismo con cada `.java` entero |
| **Duplicación** | duplicación de código | **PMD CPD** (`net.sourceforge.pmd:pmd-java`, `CpdAnalysis`) | los bloques repetidos de `src/main/java` (con el mínimo de 100 tokens de PMD): líneas repetidas, sin contar la primera aparición, / líneas de código |
| **Tamaño del producto** | tamaño del producto | **JavaParser** y `java.nio.file` | líneas de código Java (`src/main/java`) y de tests (`src/test/java`), y líneas no vacías de los `.md`, `.xml` y `.html`. No hace falta librería para contar líneas |

- **La complejidad sale de JaCoCo, no del código fuente,** porque es la misma con la que la herramienta de CRAP calcula el CRAP: así las dos no pueden discrepar.
- **`jacoco.xml` necesita pasar los tests.** El `servidor/pom.xml` de este repositorio no tiene JaCoCo, pero se puede lanzar sin tocarlo: `./mvnw org.jacoco:jacoco-maven-plugin:0.8.14:prepare-agent verify org.jacoco:jacoco-maven-plugin:0.8.14:report` deja `target/site/jacoco/jacoco.xml`. La 0.8.14 es la primera que soporta Java 25, el del servidor. Sirve también para los commits antiguos.
- **La tasa de defectos** no sale de esta foto, sino del tipo del commit (sección 2).
- Los **histogramas** tienen los tramos de [`datos-5.js`](datos-5.js).

## Lo que no hay que sacar: lo calcula el panel

Sale de los datos de arriba:

- **Talla** del issue: XS < 50 líneas, S < 200, M < 500, L < 1.500, XL más.
- **% de tests del cambio**: líneas de tests / líneas del issue.
- **Coste, máquina y plazo por cada 100 líneas**.
- **Calidad al empezar el issue** (para «deuda técnica → coste»): la foto del issue cerrado justo antes.
- **Cambio de cada indicador de calidad** (cobertura, complejidad, % de CRAP, tamaños, duplicación, líneas y sus histogramas): la foto del issue − la del anterior (`calidad_cambio` si la línea de cierre lo trae); en un periodo, la media por issue.
- **Si el issue empeoró la calidad**: el cambio de algún indicador empeora más que su umbral.
- **Tasa de defectos** del periodo: issues `fix` / issues cerrados.
- **Issues ineficientes** (Eficiencia): los que quedan más de 2 desviaciones típicas por encima de la recta en alguna dispersión de eficiencia (por debajo es salir mejor de lo normal y no cuenta).
- **Issues a revisar** (su propia página): puntuación de riesgo de cada issue. Métricas de riesgo del radar (líneas, vueltas de depuración, preguntas, complejidad al empezar, código sin tests, bajada de cobertura y subidas de complejidad, CRAP, tamaño de función y duplicación), sin las redundantes (de cada pareja con |r| > 0,8 queda la primera); cada una con sign(x)·log(1 + |x|) (menos el % de código sin tests) y pasada a sigmas con la mediana y la MAD de todo el histórico del proyecto; la puntuación es la media de esas sigmas, vuelta a pasar a sigmas. Se revisan los que pasan el corte del slider (2 σ de partida) y los que tienen una sola métrica a más de 3 σ.

## Dudas pendientes

1. **¿«Decidir la fase» va en su propia barra** o se suma a la fase de trabajo que decide?
2. **¿La revisión final de la persona** cuenta como espera a una persona o como «resto»?
3. **¿Las dudas que se hace la propia fábrica** cuentan como preguntas a una persona?
4. **¿El XML y el HTML cuentan como código** en el tamaño del issue, o solo los `.java`?
