---
description: Qué indicadores y gráficas se pueden sacar de la telemetría de los issues cerrados por la fábrica, cómo sería una app estática en GitHub Pages que la lee del repositorio, y cuatro prototipos con datos inventados para elegir.
---

# Panel de telemetría de la fábrica: ideas y prototipos

Una app estática (HTML + JS, sin servidor) publicada en GitHub Pages de este repositorio que lee los `telemetria.jsonl` de los issues cerrados y enseña series temporales, histogramas, medias, agrupaciones y algo de estadística seria sobre ellos. Este documento recoge las ideas; los cuatro prototipos están en esta misma carpeta.

## Intención

La fábrica (`factory/`, el motor de `agent-kit/software-factory`) deja, al cerrar cada issue, una línea por sesión de Claude y por red de seguridad en `agents_plans/N-slug/telemetria.jsonl` de la rama de desarrollo. Hoy esos datos solo se ven en las tablas del comentario «Cerrado» de cada issue, **issue a issue**: no hay ninguna vista de conjunto ni a lo largo del tiempo. No se puede responder a preguntas como «¿la fábrica se está abaratando?», «¿qué fase se come el dinero?», «¿cambiar de modelo mejoró algo?», «¿cuántas vueltas de Depurando son normales?».

El usuario da clase de ciencia de datos, estadística y redes neuronales, así que la app no tiene que ser un panel de KPIs sin más: tiene que traer distribuciones, medias con su intervalo de confianza, series temporales suavizadas, correlaciones, control estadístico... Es una **prueba de concepto**: el usuario todavía no sabe qué quiere y lo decidirá viendo los prototipos.

## Contexto

### Los datos

- **Dónde**: `agents_plans/<N>-<slug>/telemetria.jsonl`, uno por issue cerrado, en la rama `developer` (la `rama` de `factory` en `agents.config.js`). Entra en git una sola vez, en el commit del squash al cerrar (`factory/README.md`, «Telemetría»). Hoy hay 5 issues con telemetría (11, 14, 15, 16, 18) y 88 líneas; los primeros issues (1–10) son anteriores a la telemetría.
- **Formato**: lo cuenta `factory/formatos.md`, «Telemetría», y el tipo `Line` de `software-factory/engine/internal/protocolos/telemetry/line.go`. Una línea JSON por sesión:
  - Identidad y tiempo: `fecha` (con zona), `inicio_ms`, `issue`, `vuelta`, `fase`, `sesion`, `donde` (`host`, `sandbox`, `verificar`), `session_id`.
  - Resultado: `rc`, `resultado` (`success`, `timeout`, `sin JSON`, `error_max_turns`…; en la red `bien`/`mal`), `error`.
  - Duraciones: `duracion_ms` (siempre), `duracion_claude_ms`, `duracion_api_ms`.
  - Esfuerzo: `turnos`, `tokens` (`entrada`, `salida`, `cache_leida`, `cache_escrita`, `razonamiento`), `subagentes`, `permisos_denegados`.
  - Coste: `coste_usd` (precio de lista de la API, no lo que se paga) y `modelos` (coste y tokens por modelo, subagentes incluidos; el principal es el de más coste).
  - Red de seguridad: `sesion: "red de seguridad"`, datos de Claude a `null` y `dentro_de_sesion` (si es `true`, su duración ya está dentro de otra sesión y no se suma).
  - El motor en Go escribe además líneas `sesion: "vuelta"` (inicio y fin de vuelta, con `tipo` y `motivo`), que no son sesiones; las del bash no las tienen. Hay que saltarlas o usarlas aparte.
- **Valores reales vistos**: fases `Humano`, `Respondido`, `Planeando`, `Implementando`, `Creando tests`, `Depurando`, `Terminado`, `Error`; sesiones `siguiente-fase`, `do-factory-fase-*`, `dudas-respuestas`, `cerrar-respuestas`, `red de seguridad`; modelos `sonnet-5-5`, `opus-5-5`, `fable-5-1`, `haiku-4-5`, `sonnet-4-6`, `opus-4-8[1m]`; coste por sesión de 0,11 $ a 6,5 $; 52,8 $ en total.
- **Lo que no está en la telemetría** pero se puede sacar del repositorio: el título del issue (del nombre de la carpeta o del `tareas.md`), el tamaño del plan (`tareas.md`, `progreso.md`), el diff del commit `feat(#N)` (líneas tocadas). Las etiquetas del issue solo están en GitHub.

### El repositorio y GitHub Pages

- `logongas/prueba-bucle-ralph` es **público** y **no tiene Pages activado** (la API de Pages devuelve 404).
- Al ser público, la app puede leer los datos **en el navegador**, sin compilar nada: una llamada a la API de GitHub (`/git/trees/developer?recursive=1`) para listar los `telemetria.jsonl` y un `fetch` a `raw.githubusercontent.com` por fichero. Es lo que hace `cargarGithub()` en `datos.js`, y funciona en los cuatro prototipos con `?datos=reales` en la URL. Límite: 60 llamadas a la API por hora e IP sin autenticar (aquí se usa una por carga).

### Los prototipos

Todos comparten `datos.js`, que trae tres cosas:

1. Un **generador de datos inventados** con el formato exacto de `telemetria.jsonl`: 70 issues de agosto a diciembre de 2026, ~960 sesiones, con complejidad latente por issue (lognormal), vueltas extra con Poisson, rondas con el humano, timeouts y redes en rojo ocasionales, tres «eras» de modelos (opus-4-8/sonnet-4-6 → opus-5-5/sonnet-5-5 → fable-5-1) y una ligera mejora con el tiempo. Con semilla: siempre salen los mismos datos.
2. El **cargador real** desde GitHub (`?datos=reales`, y opcionalmente `&repo=…&rama=…`).
3. Las **cuentas**: media, varianza, cuantiles, media geométrica, asimetría, curtosis, bins de Freedman–Diaconis, KDE gaussiana (Silverman), EWMA, media móvil, regresión lineal, bootstrap, ECDF, inversa de la normal (QQ-plots) y PCA en 2D.

Todas las pantallas dicen arriba si los datos son inventados o reales.

| Prototipo | Fichero | Estilo | Librería |
| --- | --- | --- | --- |
| 1 · Panel | `prototipo-1-panel.html` | Dashboard clásico, claro: KPIs + rejilla de gráficas + tabla | Plotly |
| 2 · Cuaderno | `prototipo-2-cuaderno.html` | Un «paper» o cuaderno de análisis, con secciones numeradas y fórmulas | Observable Plot |
| 3 · Sala de control | `prototipo-3-control.html` | Oscuro, monoespaciado, control estadístico de procesos y alarmas | ECharts |
| 4 · Laboratorio | `prototipo-4-explorador.html` | Explorador con barra lateral: el usuario construye sus gráficas | Plotly |

Para verlos: abrir el `.html` en el navegador (con internet, por las librerías del CDN). Si el navegador bloquea `file://`, servir la carpeta con `python3 -m http.server` y abrir `http://localhost:8000/`.

## Catálogo de indicadores y gráficas

### Unidades de análisis

- **Sesión** (una línea del jsonl): la unidad natural de tokens, coste y duración.
- **Vuelta** (sesiones con el mismo `issue` y `vuelta`): el paso del bucle.
- **Issue** (todas sus líneas): la unidad de «trabajo entregado». Casi todas las preguntas de negocio van aquí.
- **Periodo** (día, semana, mes): para las series temporales.

### Variables derivadas por issue

Coste total, minutos de agente (suma de `duracion_ms` sin las redes `dentro_de_sesion`), plazo de reloj (primer inicio → último fin), vueltas, sesiones, turnos, tokens de salida y totales, nº de vueltas de Depurando (retrabajo), sesiones con fallo, redes en rojo, si preguntó al humano, reparto del coste por fase y por modelo.

### Variables derivadas por sesión

Modelo principal, tipo (router `siguiente-fase`, skill de fase, respuestas, red), acierto de caché `cache_leida / (cache_leida + cache_escrita + entrada)`, fracción del tiempo en la API `duracion_api_ms / duracion_ms`, sobrecarga del sandbox `duracion_ms − duracion_claude_ms`, tokens de razonamiento sobre salida, coste por turno, coste por token de salida.

### Indicadores (KPIs)

- Issues cerrados, sesiones por issue.
- Coste total y coste medio por issue con **IC95 por bootstrap** y su desviación típica.
- Mediana y P90 de minutos de agente por issue.
- Vueltas medias, mediana, máximo.
- % de sesiones con fallo, nº de timeouts, redes en rojo.
- Acierto de caché global.
- % de issues que preguntaron al humano.
- Tendencia: últimos 10 issues frente a los 10 anteriores (▲▼ en %).

### Series temporales

- Métrica por issue en el tiempo con **media móvil**, **EWMA** y banda de ±1σ móvil (P1).
- Media por semana/mes con **IC95** (x̄ ± 1,96·s/√n), mediana y **tendencia lineal** con banda (P2).
- **Coste acumulado** con franjas del modelo dominante: los cambios de pendiente son cambios de régimen (P2).
- Coste por periodo **apilado por modelo** (P1) y **composición de tokens al 100 %** por semana (P4).
- **Calendario** de gasto diario (P3).
- Constructor libre: cualquier variable, cualquier agregación (media, mediana, suma, n, P90, σ), por día/semana/mes y por grupo (P4).

### Distribuciones

- **Histogramas** con Freedman–Diaconis + **KDE** + media y mediana + n, σ, asimetría y curtosis (P1, P2, P4).
- **Histograma con normal ajustada**, y en escala log la lognormal (P4).
- **Violín + caja** de la duración por fase (P1); cajas de acierto de caché y de tiempo en API por tipo de sesión (P2).
- **QQ-plot** de log(coste) frente a la normal y **ECDF** frente a la lognormal ajustada con el estadístico **D de Kolmogórov–Smirnov** (P2).
- **ECDF por grupo** (dominancia estocástica) (P4).
- **Ridgeline** (joyplot) del coste por issue mes a mes (P4).
- **Vueltas extra frente a Poisson(λ̂)** con χ² e índice de dispersión varianza/media (P2).
- **Tiempo entre cierres frente a una exponencial**, con su CV (P4).

### Relaciones

- **Matriz de correlación** Pearson (abajo) / Spearman (arriba) (P2).
- **Regresión** coste ~ minutos de agente, con banda de confianza y coste marginal del minuto (P2).
- **Dispersión log–log** tokens de salida → coste, por modelo, con la elasticidad (P1); turnos → caché leída como **ley de potencias** (P4).
- **SPLOM** de los issues con selección enlazada (P4).
- **PCA** de los issues (biplot de puntuaciones coloreado por fecha + cargas) (P2).
- **Tabla dinámica** fase × modelo con escala secuencial y márgenes (P4).

### Proceso y calidad

- **Gráfico de control I-MR** (Shewhart, X̄ ± 2,66·MR̄) con las reglas 1 y 2 de Nelson y su **rango móvil** (P3).
- **CUSUM** del coste frente a la media de los 20 primeros issues (P3).
- **Alarmas**: issues fuera de control, redes en rojo, timeouts, muchas vueltas de Depurando (P3).
- **Sankey** de transiciones entre fases, con las vueltas atrás (retrabajo) aparte (P3).
- **Pareto** del coste por tipo de sesión con la línea del 80 % (P3).
- **Fiabilidad por fase** con **intervalos de Wilson** (P3).
- **Kaplan–Meier**: «supervivencia» de un issue frente a las horas de agente, por número de depuraciones (P3).
- **Gantt** de las sesiones de un issue en su hora real (P3).
- Mapa de calor **día de la semana × hora** (P1).

### Ideas que no están en ningún prototipo

- Comparar dos periodos o dos modelos con un **test** (Mann–Whitney, t de Welch sobre log, permutaciones) y su tamaño del efecto.
- **Regresión múltiple** o un modelo lineal generalizado (gamma o lognormal) del coste con fase, modelo y tamaño del plan; o una red pequeña para predecir el coste de un issue a partir de su `tareas.md` (el usuario da redes neuronales: un buen ejemplo de clase).
- **Descomposición** de la serie (tendencia + estacionalidad semanal) y **predicción** del gasto del mes.
- **Detección de anomalías** multivariante (distancia de Mahalanobis sobre las variables de issue).
- Cruzar con el **diff** del commit `feat(#N)` (líneas tocadas) y con el tamaño del plan: coste por línea, por tarea.
- Exportar a **CSV** o a un cuaderno (Jupyter, Observable) para la clase.

## Cómo sería la app de verdad (propuesta, sin decidir)

- **Datos en el navegador**: la app lee los jsonl de la rama `developer` con la API de GitHub, como `cargarGithub()`. No hace falta compilar ni tocar la fábrica: cada issue nuevo aparece solo al recargar. Si un día no basta (muchos issues, límite de la API), una GitHub Action al hacer push a `developer` puede juntar todos los jsonl en un `telemetria.json` que la app lea de golpe.
- **Publicación**: activar Pages en el repositorio, desde una carpeta (`/docs` en `developer`, por ejemplo) o con una Action que publique la carpeta de la app.
- **Una sola página** sin compilación: `index.html` + `datos.js` + la librería del CDN, como los prototipos.
- Salvo que el usuario quiera mezclar, sale de **uno** de los cuatro prototipos, o de una mezcla (por ejemplo, la portada del 1, el cuaderno del 2 como «informe» y el laboratorio del 4 como pestaña).

## Decisiones

Ninguna tomada con el usuario: pidió expresamente que no se le preguntara nada y que se imaginara todo hasta ver los prototipos. Todo lo que se ha elegido está en «Dudas pendientes».

## Documentación

Nada por ahora: este documento es de ideas y no se va a aplicar tal cual. Cuando haya un plan para hacer la app de verdad, habrá que documentar en la wiki la app, cómo se publica y de dónde lee los datos.

## Dudas pendientes

Todo lo que sigue lo he elegido yo para los prototipos; lo decide el usuario al verlos:

1. ¿Cuál de los cuatro estilos (o qué mezcla)? ¿Claro, oscuro o los dos?
2. ¿Qué librería: Plotly (la más completa para estadística), Observable Plot (la más elegante y concisa), ECharts (la mejor para Sankey, calendario y Gantt) o D3 a mano?
3. ¿Leer los jsonl en el navegador o una Action que genere un `telemetria.json`?
4. ¿Desde qué rama y carpeta se publica Pages, y la app vive en el repositorio (`/docs`, `/panel`…) o en una rama `gh-pages`?
5. ¿Se cruzan los datos con el repositorio (título del `tareas.md`, tamaño del plan, diff) o solo con la telemetría?
6. ¿El coste se enseña en $ de lista, como lo da la fábrica, o se convierte (euros, coste real de la suscripción)?
7. ¿Se tiene en cuenta la línea `vuelta` del motor en Go (motivo de los fallos, vueltas cortadas, cuota agotada)? Daría indicadores de fiabilidad del bucle que ahora no salen.
8. ¿Los primeros issues sin telemetría (1–10) se enseñan de algún modo o se ignoran?

## Descartado

- **Leer los comentarios «Cerrado» de GitHub** en vez de los jsonl: tienen lo mismo, pero en Markdown, recortado a 60 000 bytes y con la API de issues; el jsonl del repositorio es la fuente buena.
- **Una app con servidor o base de datos**: el usuario pidió una app estática en GitHub Pages.
- **Dos ejes Y en la misma gráfica** para medidas distintas: se confunden; se usan gráficas separadas. La única excepción es el Pareto del prototipo 3, donde el segundo eje es el acumulado en % de la misma medida.

## Fuera de alcance

- Publicar en GitHub Pages, activar Pages o tocar el repositorio fuera de esta carpeta: se hará al aplicar un plan.
- Cambiar la fábrica o el formato de la telemetría.
- Los datos reales en los prototipos más allá del cargador de prueba: con 5 issues aún no lucen las gráficas.
