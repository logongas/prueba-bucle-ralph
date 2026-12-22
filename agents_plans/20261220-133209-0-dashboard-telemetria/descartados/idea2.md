---
description: Segunda versión del panel de la fábrica, pensado para un responsable que decide sin saber estadística - dinero, velocidad, tamaño del issue, eficiencia (coste y tiempo por tamaño) y calidad del producto, con los datos nuevos que tendrá que guardar la fábrica y el prototipo 5.
sources:
  - resource: ideas.md
---

# Panel de la fábrica, versión 2: un panel para decidir

Rehace el enfoque de [`ideas.md`](ideas.md): el panel no es un laboratorio de estadística, es el **cuadro de mando de una fábrica de software** para quien la dirige. Su prototipo es `prototipo-5-gestion.html` (con `datos.js` y `datos-5.js`).

## Intención

Tras ver los cuatro prototipos, el usuario se ha dado cuenta de que la app **no es para alguien que sabe de datos, sino para un responsable** (jefe de proyecto, dirección) que tiene que decidir y no sabe casi estadística: un histograma sí, pero no un KDE, una EWMA o una curtosis. Y como la app es **educativa**, lo que vean los alumnos tiene que ser **lo más importante de un panel de control de una factoría de software**, no todo lo que se puede calcular.

Así que lo primero es preguntarse **qué quiere saber de verdad esa persona**. Una empresa quiere dos cosas: **gastar menos** e **ir más rápido**, sin que el producto se estropee. De ahí salen las preguntas del panel, por este orden:

1. **¿Cuánto gastamos y en qué?** El dinero se va en la IA (cada modelo tiene su precio) y en el tiempo que trabajan las máquinas. Hay que verlo por modelo y por fase, y **su evolución**, agrupada por día, semana, mes o año. Sin saber dónde se gasta, no se sabe dónde actuar.
2. **¿Cuánto tardamos?** Cuánto se tarda en hacer un issue y cómo evoluciona, también agrupado.
3. **¿Cuánto trabajo entregamos?** Un issue grande cuesta más y tarda más, así que sin el **tamaño** del issue no se puede comparar nada. El tamaño son las **líneas cambiadas en git** (añadidas, modificadas, eliminadas).
4. **¿Somos más eficientes?** La relación entre coste y tiempo y el tamaño: cuánto cuesta y cuánto se tarda **por cada 100 líneas**, y si eso baja con el tiempo. Es la respuesta de verdad a «¿estamos ahorrando?».
5. **¿El producto está mejor o peor?** Ahorrar no sirve si el producto se estropea. Una sección de **calidad del software**, con muy pocos indicadores.

Lo que se quita de la versión 1: casi toda la estadística (KDE, EWMA, bandas σ, violines, log–log, QQ, Poisson, PCA, Kaplan–Meier, control estadístico...) y **todo lo que es de un issue concreto** (Gantt, ficha de un issue, tabla de issues): el usuario no quiere nada de un issue en concreto. El estilo que se toma es el del **prototipo 1** (claro, tarjetas de KPI y rejilla de gráficas, Plotly), que es el que más le gustó porque cualquier jefe de proyecto lo entiende.

## Contexto

- Los datos de partida y la app estática en GitHub Pages siguen como en [`ideas.md`](ideas.md) («Los datos», «El repositorio y GitHub Pages»).
- **El tamaño del issue sale de git, y se ha probado.** Al cerrar, la fábrica hace un squash a un único commit `feat(#N)`. Ese commit **incluye ficheros que no son producto** (en `feat(#18)`: `agents_plans/18-.../*` y `agents_wiki/*`, además de `servidor/pom.xml` y el test de ArchUnit), así que hay que contar solo `servidor/` y `cliente/` y quitar ficheros generados como `package-lock.json`.
  - Git solo da líneas **añadidas** y **eliminadas** (`git diff --numstat`). Las **modificadas** se sacan emparejando, en cada bloque (`@@`) de `git diff -U0`, las líneas `+` con las `-`: modificadas = mín(+, −), añadidas = + − modificadas, eliminadas = − − modificadas. Es lo que hace `cloc --diff`. Probado con un `awk` de 8 líneas sobre los commits reales: `feat(#86)` → código 438 añadidas, tests 313 añadidas; `feat(#90)` → código 200 añadidas y 2 modificadas.
  - Código y tests se separan por la ruta (`src/test/`, `*.spec.ts`), porque para un responsable no es lo mismo una línea de producto que una de test.
- **El tipo del issue** (`feat` o `fix`) ya está en el mensaje del commit del squash: con él se calcula la tasa de defectos.
- **La espera a una persona** ya se puede calcular con la telemetría actual: es el hueco entre el final de la sesión de fase `Humano` y el inicio de la siguiente.
- El repositorio usa **Sonar**, que ya mide la calidad del código. Ver en «Calidad» por qué esto no es repetirlo.
- La paleta y las reglas de las gráficas son las del skill `dataviz` (ranuras fijas por modelo y por fase, colores de estado reservados para el semáforo, sin dos ejes Y).

## Datos nuevos que tendría que guardar la fábrica

El usuario cambiará la fábrica para guardarlos. Propuesta de formato, ya usada en los datos inventados (`datos-5.js`): una **línea más en `telemetria.jsonl`**, al cerrar, con `sesion: "cierre"` (igual que el motor en Go ya escribe líneas `sesion: "vuelta"` que no son sesiones):

```json
{"fecha":"2026-12-17T18:20:00+01:00","inicio_ms":1797000000000,"issue":91,"sesion":"cierre","tipo":"feat","preguntas":2,
 "tamano":{"ficheros":7,
           "codigo":{"anadidas":180,"modificadas":32,"eliminadas":11},
           "tests": {"anadidas":95, "modificadas":4, "eliminadas":0}},
 "calidad":{"loc":{"java":5600,"ts":4700},"loc_tests":4600,"loc_markdown":3300,"loc_otros":3000,"tests":331,
            "cobertura":{"java":76.2,"ts":71.5},
            "cobertura_ficheros":[3,5,5,9,12,11,8,14,11,19],
            "funciones":940,"complejidad_media":2.9,
            "complejidad_funciones":[266,196,148,97,68,59,35,31,20,13,30,6,0],"funciones_crap":41,"crap_funciones":[598,197,104,22,14,15,3],
            "ficheros":61,"tamano_fichero_media":164,"tamano_ficheros":[5,15,25,7,7,2,0],
            "tamano_funcion_media":13.0,"tamano_funciones":[167,137,152,48,41,12,0],
            "duplicacion_pct":2.8,"avisos":68,
            "vulnerabilidades":{"critica":0,"alta":0,"media":1}}}
```

- `tamano`: el diff del issue, solo `servidor/` y `cliente/`, con el método de arriba.
- `preguntas`: cuántas preguntas hizo la fábrica a una persona en el issue; 0 si no preguntó. La telemetría actual solo dice **cuántas veces** se paró a preguntar (las sesiones `Humano`), no cuántas preguntas hizo cada vez. **Es fácil de sacar de los comentarios del issue en GitHub**: cada vez que pregunta, la fábrica abre una ronda, un comentario con la marca `<!-- factory:humano:dudas:N:SHA -->` que copia las dudas `D-01`, `D-02`... (ver «Los comentarios de Humano» en `factory/formatos.md`); basta contar las dudas `D-nn` distintas de todas sus rondas. Lo cuenta la fábrica al cerrar con `issue_manager.sh comentarios`, porque desde el navegador sería una llamada a la API por issue (el mismo problema del límite de 60 por hora que con el tamaño). En los datos inventados (`datos-5.js`) sale de la complejidad del issue: los complejos dejan más dudas.
- `calidad.loc_markdown` y `calidad.loc_otros`: líneas de Markdown y de los ficheros que no son código ni tests (XML, HTML, JSON, YAML...), para el tamaño del producto.
- `calidad.cobertura_ficheros`: histograma de la cobertura de cada fichero, cuántos ficheros hay en 0–10 %, 10–20 %... 90–100 % (10 tramos; JaCoCo e Istanbul la dan por fichero).
- `calidad.complejidad_funciones`: histograma de la complejidad ciclomática de cada función, cuántas tienen 1, 2... 10, 11–15, 16–20 y más de 20 (13 tramos; lizard la da por función). Se guardan los histogramas y no los valores de cada fichero o función para que la línea no crezca con el producto.
- `calidad.funciones_crap`: cuántas funciones tienen un **CRAP** (Change Risk Anti-Patterns) mayor que 30. El CRAP de una función es CC² × (1 − cobertura)³ + CC: junta su complejidad ciclomática (lizard) con su cobertura (JaCoCo e Istanbul la dan por método o función), y se calcula al cerrar cruzando las dos herramientas. `calidad.crap_funciones` es su histograma: cuántas funciones tienen CRAP ≤ 5, 5–10, 10–20, 20–30, 30–50, 50–100 y más de 100 (7 tramos).
- `calidad.tamano_funcion_media` y `calidad.tamano_funciones`: líneas medias por función (lizard, NLOC) y su histograma, cuántas funciones tienen ≤ 5, 6–10, 11–20, 21–30, 31–50, 51–100 y más de 100 líneas (7 tramos).
- `calidad.ficheros`, `calidad.tamano_fichero_media` y `calidad.tamano_ficheros`: cuántos ficheros de código hay, sus líneas medias (scc o cloc por fichero) y su histograma, con ≤ 50, 51–100, 101–200, 201–300, 301–500, 501–1.000 y más de 1.000 líneas (7 tramos).
- `calidad`: una **foto del producto entero** justo después del issue (no solo de lo que cambió). Restando la foto del issue anterior se sabe qué hizo cada issue a la calidad.

## Las secciones del panel

Arriba, en una sola fila: **periodo** (últimos 30, 60 o 90 días, o todo) y **agrupar por** (día, semana, mes o año). Las tarjetas de KPI de cada sección son **solo la etiqueta y el valor medio** de sus gráficas principales: sin subtítulo, sin comparación con el periodo anterior y sin semáforo. Las de «por periodo» son la media de las barras de la gráfica con la agrupación elegida («Gasto medio por semana», «… por mes»...). Cada sección empieza con su pregunta y una frase que explica el indicador, porque es una app para aprender.

### 1 · Dinero: ¿cuánto gastamos y en qué?

- KPIs: gasto medio por periodo y coste medio de un issue.
- Gasto por periodo **apilado por modelo** y reparto total por modelo.
- **Horas de máquina** por periodo apiladas por modelo (el tiempo de cada modelo).
- Reparto del gasto por fase.
- Coste medio de un issue por periodo e **histograma** del coste de un issue, con la media.

### 2 · Velocidad: ¿cuánto tardamos?

- KPIs: issues cerrados por periodo (media), plazo medio de un issue, horas de máquina medias de un issue, % de issues que preguntan a una persona, preguntas medias de un issue y tiempo medio en contestar una duda.
- Issues cerrados por periodo.
- **En qué se va el plazo**: plazo medio por periodo partido en máquina, espera a una persona y el resto (esperas entre sesiones). Si el issue tarda porque nadie contesta las dudas, gastar en un modelo más rápido no arregla nada.
- Histograma del plazo.
- **Preguntas a una persona** por periodo (total o de media por issue) e **histograma de cuántas preguntas hace un issue** (cuántos issues hicieron 1, 2, 3...), solo los que preguntaron. Cada pregunta es trabajo de alguien y tiempo con el issue parado, y no se arregla con un modelo mejor sino escribiendo mejor los issues.

### 3 · Tamaño: ¿cuánto trabajo entregamos?

- KPIs: líneas cambiadas por periodo (media), tamaño medio de un issue y la parte de las líneas que son tests.
- Líneas por periodo apiladas en añadidas, modificadas y eliminadas.
- **Tallas de camiseta** (XS < 50 líneas, S < 200, M < 500, L < 1.500, XL más), que es como se habla del tamaño en la gestión de proyectos, en vez de un histograma de líneas.

### 4 · Eficiencia: ¿qué hace que un issue cueste más, tarde más o estropee el producto?

**Es la primera sección del menú**: las otras cuatro describen cómo está la fábrica y esta busca el porqué, cruzando unas medidas con otras. Seis dispersiones fijas (cada punto un issue, con la recta de lo típico y una lectura en palabras: «relación fuerte / moderada / débil / no se ve» y «+X por cada...»). Solo parejas con una causa física y que sirven para decidir algo; el usuario no elige las parejas:

| Causa → efecto | Por qué | Qué se decide |
| --- | --- | --- |
| Tamaño → coste | más líneas, más trabajo de la IA | qué esperar de un issue |
| Deuda técnica (complejidad media al empezar el issue) → $ por 100 líneas (sin los XS) | con código complejo la IA lee más y se equivoca más | si refactorizar compensa en dinero |
| Vueltas de depuración → coste | cada vuelta es otra sesión que se paga | cuánto cuesta no hacerlo bien a la primera |
| Preguntas a una persona → plazo | cada pregunta para el issue | escribir mejor los issues |
| % de tests en el cambio → cambio de la cobertura | sin tests entra código sin probar | exigir tests |
| Tamaño → cambio del % de funciones con CRAP > 30 | un cambio grande mete código complejo y sin probar de golpe | partir los issues grandes |

Se descartan las que son la misma cuenta (coste ↔ tokens, coste ↔ máquina, plazo ↔ máquina + espera), un cociente frente a su divisor (coste por 100 líneas ↔ líneas) y las que no tienen causa (día de la semana ↔ defectos...). Quedan fuera, por flojas con pocos datos, modelo caro → calidad y cobertura → tasa de defectos.

Se quitan la tabla por talla y la evolución del coste y de las horas de máquina por cada 100 líneas: no cruzan una causa con un efecto. Los KPIs de arriba (coste, máquina y plazo por cada 100 líneas) se quedan.

### 5 · Calidad: ¿el producto está mejor o peor?

**¿Es repetir Sonar?** En parte mide lo mismo, pero sirve para otra cosa, y por eso merece la pena:

- **Sonar dice cómo está el código; el panel dice qué está haciendo la fábrica con él.** Se mide **en cada issue** y se pone **al lado del dinero y del tiempo**, para responder a la pregunta que un responsable sí se hace: **¿estamos ahorrando a costa de la calidad?** Sonar no sabe nada del coste de la IA ni de los issues de la fábrica.
- **Nueve números, no cientos.** Sonar tiene tantas métricas que uno se pierde; aquí se queda solo lo que se puede explicar en una frase.
- **Es educativo**: los alumnos ven con qué herramientas libres de Java y de TypeScript se mide cada cosa, y que los umbrales son los de una «puerta de calidad» como la de Sonar.

**Qué le importa a una empresa de la calidad de su producto**, traducido a nueve preguntas:

| Pregunta | Indicador | Cómo se mide (Java / TS) | Bien | Vigilar | Mal |
| --- | --- | --- | --- | --- | --- |
| ¿Funciona? | **Defectos**: % de issues que son arreglos (`fix`) | tipo del commit del squash | ≤ 10 % | ≤ 25 % | más |
| ¿Está protegido? | **Cobertura** de líneas por los tests | JaCoCo / Istanbul (`ng test --code-coverage`) | ≥ 80 % | ≥ 60 % | menos |
| ¿Se entiende? | **Complejidad ciclomática** media por función | lizard (los dos lenguajes) | ≤ 3 | ≤ 5 | más |
| ¿Es arriesgado cambiarlo? | **CRAP**: % de funciones con CRAP > 30 | lizard + JaCoCo / Istanbul (CC y cobertura de cada función) | ≤ 5 % | ≤ 10 % | más |
| ¿Hay funciones enormes? | **Tamaño de función**: líneas medias por función | lizard (NLOC) | ≤ 15 | ≤ 25 | más |
| ¿Hay ficheros enormes? | **Tamaño de fichero**: líneas medias por fichero | scc / cloc por fichero | ≤ 200 | ≤ 400 | más |
| ¿Se repite? | **Duplicación**: % de líneas copiadas | jscpd (los dos lenguajes) | ≤ 3 % | ≤ 5 % | más |
| ¿Está limpio? | **Avisos** del análisis estático por 1.000 líneas | PMD / ESLint | ≤ 5 | ≤ 10 | más |
| ¿Es seguro? | **Vulnerabilidades** altas o críticas en las dependencias | osv-scanner (lee `pom.xml` y `package-lock.json`) | 0 | — | alguna |

Además, para dar contexto: el **tamaño del producto** (líneas de código y de tests, con `scc` o `cloc`) y el **% de issues que dejaron la calidad peor** (bajó la cobertura o subieron la complejidad, el CRAP, el tamaño de las funciones o de los ficheros, la duplicación o las vulnerabilidades).

En el panel las gráficas y las tarjetas llevan el **nombre técnico** del indicador (tasa de defectos, cobertura de código, complejidad ciclomática, CRAP, tamaño de función, tamaño de fichero, duplicación de código, densidad de avisos, vulnerabilidades) y debajo, como subtítulo, qué se mide exactamente (por ejemplo, «complejidad ciclomática media por función»), sin explicar qué es cada métrica: el público son informáticos y ya las conocen. Una tarjeta por indicador, solo con su nombre y su valor al final del periodo (la última foto, que ya es una media: cobertura media, complejidad media...; la tasa de defectos, la de todo el periodo), nueve gráficas pequeñas con su evolución y la línea de «bien», el tamaño del producto (líneas de código, de tests, de Markdown y de XML, HTML, JSON, YAML...) y el % de issues que la empeoraron. Los indicadores que se miden fichero a fichero o función a función (cobertura, complejidad ciclomática, CRAP, tamaño de función y tamaño de fichero) llevan al lado de su evolución un **histograma de cómo está el producto al final del periodo** (la última foto), con la media y la línea de «bien» (en el CRAP, la línea del límite 30 y el % de funciones por encima): la media sola esconde si hay unos pocos ficheros sin probar o unas pocas funciones enormes. Es el histograma de ahora y no a lo largo del tiempo, porque la evolución ya la da la gráfica de al lado. En la complejidad, de 11 en adelante va en una sola barra «> 10». En el panel van primero, en una fila, los cuatro indicadores sin histograma (defectos, duplicación, avisos, vulnerabilidades) y después cada uno de los cinco con histograma en su fila, con el histograma al lado; las tarjetas de arriba siguen ese mismo orden. En los histogramas de tamaño los tramos no son del mismo ancho, así que la media y el «bien» se colocan dentro de su tramo por interpolación.

Hay dos métricas clásicas que **no** entran como indicador: las **redes en rojo** (las fallas que la fábrica atrapa antes de fusionar, que ya están en la telemetría) son fiabilidad de la fábrica, no calidad del producto, y las **reglas de arquitectura** (ArchUnit) ya hacen fallar la verificación, así que siempre valdrían 0. Encaja con las métricas **DORA** (frecuencia de entrega, plazo, tasa de cambios fallidos), el estándar del sector para «velocidad y estabilidad», que se puede citar en clase: el panel tiene las tres.

## El prototipo 5

`prototipo-5-gestion.html`: estilo del prototipo 1, Plotly, las cinco secciones de arriba con un menú para saltar a cada una. Usa `datos.js` (sin tocarlo) y `datos-5.js`, que:

- Añade a los datos inventados la línea `cierre` de cada issue. El tamaño sale de la misma «complejidad» oculta que el coste, así que tamaño y coste están relacionados como en la realidad. La calidad va a la deriva: sube con los issues que traen muchos tests, empeora con los grandes y mejora con los de refactorizar y actualizar dependencias.
- Separa esas líneas de las sesiones y calcula, por issue, las líneas, la talla, la espera a una persona, los indicadores de calidad y si la empeoró.
- Con `?datos=reales` lee GitHub como los otros. Como los datos reales aún no traen la línea `cierre`, las secciones de tamaño, eficiencia y calidad dicen que no hay datos.

Comprobado en el navegador (Chromium, 1400 px): se pinta entero sin errores en la consola.

## Decisiones

- **El público es un responsable que decide, no un experto en datos**, y la app es educativa: se enseña lo más importante de un cuadro de mando de una fábrica de software. (Lo dijo el usuario).
- **El hilo es dinero → velocidad → tamaño → eficiencia → calidad.** (Lo planteó el usuario; el orden de las cinco secciones y la sección de eficiencia son mi propuesta).
- **Estilo del prototipo 1** (claro, KPIs y rejilla, Plotly). (El usuario).
- **Los KPIs de arriba de cada sección son solo valores medios de las gráficas principales, con su etiqueta y nada más**: sin subtítulo, sin comparación con el periodo anterior y sin semáforo en calidad. (El usuario; qué medias se ponen en cada sección es mi propuesta).
- **Nada de un issue en concreto**. (El usuario).
- **Agrupación por día, semana, mes o año** en todas las series. (El usuario).
- **Tamaño = líneas cambiadas en git** (añadidas, modificadas, eliminadas), que la fábrica añadirá a la telemetría. (El usuario; el método para las modificadas y la separación entre código y tests son mi propuesta).
- **Se cuentan las preguntas a una persona**, no solo si el issue preguntó: la fábrica guardará `preguntas` en la línea `cierre`. (El usuario pidió la serie y el histograma, y que se saque de los comentarios del issue en GitHub; guardarlo en la línea `cierre` es mi propuesta).
- **Los indicadores de calidad se llaman por su nombre técnico**, con un subtítulo que dice qué se mide; la complejidad es la **ciclomática media por función**, no el % de funciones complejas. (El usuario; los umbrales ≤ 3 / ≤ 5 son mi propuesta).
- **Se añaden el tamaño de función y el de fichero**, con histograma, de entre las métricas con histograma que propuse (tamaño de función y de fichero, acoplamiento, churn y hotspots, libyears, duración de los tests, mutation score). (El usuario; los umbrales ≤ 15 / ≤ 25 líneas por función y ≤ 200 / ≤ 400 por fichero son mi propuesta).
- **Cobertura, complejidad, CRAP y los dos tamaños llevan un histograma de cómo están ahora** (al final del periodo), no a lo largo del tiempo. (El usuario).
- **El tamaño del producto cuenta también Markdown y XML, HTML, JSON, YAML...** (El usuario).
- **Eficiencia va la primera y cruza medidas con una causa física**, con seis parejas fijas que no elige el usuario (darle todas las combinaciones lo deja sin saber qué mirar). (El usuario; qué seis parejas son es mi propuesta).
- **Se añade el CRAP** como séptimo indicador. (El usuario; medirlo como % de funciones con CRAP > 30 y los umbrales 5 % / 10 % son mi propuesta: 30 es el límite de crap4j y 5 % su umbral para el proyecto. Lleva histograma como la cobertura y la complejidad, a petición del usuario).
- **Se añade una sección de calidad del producto, corta.** El usuario la propuso como duda y pidió que la pensara yo. Mi respuesta es que sí, con seis indicadores y medida por issue. Lo que hay en «Calidad» es mi propuesta y está pendiente de que la confirme.

## Documentación

Nada por ahora: es un documento de ideas. Cuando haya plan para hacer la app, habrá que documentar en la wiki la app, cómo se publica, de dónde lee los datos y el formato de la línea `cierre` (en la documentación de la fábrica, `factory/formatos.md`, si el cambio se hace allí).

## Dudas pendientes

Todo lo de esta lista lo he elegido yo; lo decide el usuario:

1. **Formato de los datos nuevos**: ¿una línea `sesion: "cierre"` en `telemetria.jsonl` (lo que se propone y usan los datos de prueba) o un `calidad.json` aparte en la carpeta del issue?
2. **Qué cuenta como tamaño**: ¿solo `servidor/` y `cliente/`? ¿Se cuentan los tests en el tamaño (ahora sí, y se enseñan aparte)? ¿Se quitan más ficheros generados además de `package-lock.json`?
3. **Los límites de las tallas** (50 / 200 / 500 / 1.500 líneas).
4. **Los nueve indicadores de calidad, sus herramientas y sus umbrales** (la tabla de «Calidad»). En concreto:
   - ¿Se pasan las herramientas en la fábrica al cerrar o se leen de la API de Sonar? Sonar tiene historia por análisis, pero desde una página estática hace falta un token y hay problemas de CORS.
   - ¿Cuánto tiempo se puede añadir al cierre? JaCoCo e Istanbul salen casi gratis de la verificación que ya se hace; lizard, jscpd, scc y osv-scanner tardan segundos.
5. **¿«Defectos» por el tipo del commit (`fix`)** o por una etiqueta del issue en GitHub? El commit está en el repositorio y no necesita la API.
6. ~~¿Comparar con el periodo anterior en los KPIs?~~ Resuelta: no, los KPIs son solo la etiqueta y el valor medio.
7. **¿El tiempo de máquina se convierte en dinero?** (Por ejemplo, el coste de la máquina o del sandbox por hora, o el de la persona que contesta las dudas). Ahora el dinero es solo el de la IA, en $ de lista.
8. **¿«Issues que dejaron la calidad peor»** se queda como % del periodo (lo que hay ahora, sin nombrar issues) o se quiere una lista con los peores? Esto último rozaría el «nada de un issue en concreto».
9. Siguen abiertas las dudas 2–4, 6 y 7 de [`ideas.md`](ideas.md) (librería, cómo se leen los datos, dónde se publica, $ o euros, la línea `vuelta`).

## Discrepancias con los planes anteriores

- [`ideas.md`](ideas.md) proponía un panel para alguien que sabe estadística (distribuciones, intervalos, control estadístico). Esta versión lo cambia: el público es un responsable sin estadística. El catálogo de `ideas.md` sigue valiendo como banco de ideas, pero no es lo que tiene que tener el panel.
- `ideas.md` ponía como «idea que no está en ningún prototipo» cruzar con el diff del commit. Aquí pasa a ser un dato central, y lo guarda la fábrica en vez de sacarse del repositorio desde el navegador.

## Descartado

- **La estadística de la versión 1** (KDE, EWMA, ±σ, IC bootstrap, asimetría y curtosis, violines, log–log, QQ, ECDF, Poisson, PCA, Kaplan–Meier, I-MR, CUSUM): un responsable no la entiende. Se queda el histograma con la media.
- **Vistas de un issue concreto** (Gantt de sesiones, tabla de issues, alarmas por issue): el usuario no las quiere.
- **Calcular el tamaño desde el navegador con la API de GitHub** (un commit por issue): demasiadas llamadas para el límite de 60 por hora. Lo guarda la fábrica.
- **Contar todo el diff del commit del squash**: mete los planes, la telemetría y la wiki, que no son producto.
- **Copiar el panel de Sonar** (fiabilidad, seguridad y mantenibilidad con notas de A a E, deuda en minutos, hotspots...): son demasiadas métricas y uno se pierde.
- **La mediana como cifra principal**: «la media» la entiende todo el mundo. La mediana solo sale en algún texto («la mitad tiene menos de...»).
- **Dos ejes Y** (por ejemplo, coste y cobertura en la misma gráfica): se ponen en gráficas separadas, alineadas en el tiempo.

## Fuera de alcance

- Cambiar la fábrica para que guarde `tamano`, `tipo`, `preguntas` y `calidad`: lo hará el usuario.
- Publicar en GitHub Pages y tocar el repositorio fuera de esta carpeta.
- Las métricas de la propia fábrica como sistema (redes en rojo, timeouts, vueltas cortadas): no son de este panel de gestión, aunque estaban en la versión 1.
