# Prompt: inventar los datos que faltan en un JSON de telemetría

Uso, desde la carpeta `metricas/`:

```
claude "Lee metricas/prompt-inventar-datos.md y aplícalo a metricas/telemetria-educaflow-secretaria-virtual.json"
```

---

## Tarea

Te doy un JSON de telemetría generado por `telemetria_repo.sh` (un *issue* por commit de una rama). Los datos que salen de git son **reales** y no se tocan. Los que no salen de git están **a cero** y tienes que **inventarlos**, de forma que tengan sentido viendo cada commit.

Contexto (léelo antes de empezar):

- `agents_plans/20261220-133209-0-dashboard-telemetria/dashboard-telemetria.md`: qué es cada dato y de dónde saldría de verdad (las trampas también importan: etapas, varios modelos por sesión, timeouts, esperas a una persona).
- `agents_plans/20261220-133209-0-dashboard-telemetria/datos.js` y `datos-5.js`: un generador de datos inventados que ya existe. Tienes que seguir **su formato de sesión** (las líneas de `telemetria.jsonl`) y te pueden servir sus distribuciones (lognormales, Poisson, beta) y sus precios.

## Qué hay en el JSON

```
{ repositorio, nombre, rama, generado, datos_inventados: false, notas: [...],
  issues: [ { issue, commit, padre, autor, fecha, cerrado_ms, asunto, cuerpo, numero_issue, tipo, titulo,
              tamano: {ficheros, codigo:{anadidas,modificadas,eliminadas}, tests:{...}},
              ficheros_cambiados: [{ruta, clase, anadidas, modificadas, eliminadas}], ficheros_tocados,
              preguntas, calidad: {...}, ia: {...a cero...}, sesiones: [], por_inventar: [...] } ] }
```

`por_inventar` de cada issue dice **exactamente** qué campos están a cero. Solo esos se inventan. Todo lo demás (fecha, tamaño, líneas, ficheros, complejidad, duplicación, tamaños de ficheros y funciones, nº de tests…) es real: **no lo cambies**.

## Cómo hacerlo

El fichero tiene cientos de issues: **no inventes los datos a mano**. Escribe un programa `metricas/inventar_datos.py` (Python 3, sin dependencias, con una **semilla fija** para que dé siempre lo mismo) que lea el JSON, lo complete y lo escriba. Antes de escribir:

1. Copia el original a `<nombre>.reales.json` (si no existe ya) y lee siempre de esa copia, para poder relanzar el programa.
2. Escribe el resultado completo en el fichero original, con `datos_inventados: true`, y vacía `por_inventar` en cada issue (pon la lista que había en `inventado`, para saber qué se inventó).

### Qué inventar y con qué sentido

**`tipo`** (si está en `por_inventar`): uno de `feat`, `fix`, `refactor`, `test`, `docs`, `chore`, deducido del asunto y de los ficheros: «Corregir», «arreglar», «bug», «error» → `fix`; «Refactor», «Renombrar», «Mover», «Sacar», «Compactar» → `refactor`; solo tests cambiados o «test» en el asunto → `test`; solo `.md` o «doc», «pendientes», «TODO» → `docs`; skills, configuración, build, dependencias, `.gitignore` → `chore`; lo demás → `feat`.

**`sesiones`**: las líneas de telemetría del issue, con el formato exacto de `datos.js` (`fecha`, `inicio_ms`, `issue`, `vuelta`, `fase`, `sesion`, `donde`, `session_id`, `rc`, `resultado`, `error`, `duracion_ms`, `duracion_claude_ms`, `duracion_api_ms`, `turnos`, `tokens`, `modelos`, `coste_usd`, `subagentes`, `permisos_denegados`, y en la red de seguridad `dentro_de_sesion`). Reglas:

- Secuencia como en `datos.js`: a veces preguntas al principio (`siguiente-fase` con `fase: "Humano"`, espera de la persona, `dudas-respuestas` con `fase: "Respondido"`); luego por cada fase `Planeando`, `Implementando`, `Creando tests`, `Depurando`, una o más vueltas de `siguiente-fase` + `do-factory-fase-<fase>` (en `sandbox`); redes de seguridad; un `siguiente-fase` con `Terminado`; `cerrar-respuestas` y `fusionar`.
- **El tamaño manda**: más líneas cambiadas (`tamano`) → más turnos, más tokens, más coste, más vueltas. Un commit de 0 líneas de código (solo docs, skills o config) es un issue barato y corto: sin `Creando tests` ni `Depurando`, o con una vuelta mínima.
- **El tipo cuenta**: `fix` → más vueltas de `Depurando`; `test` o muchas líneas de tests → más peso en `Creando tests`; `docs`/`chore` → casi todo en `Planeando` e `Implementando`, barato.
- **Las preguntas**: si `preguntas > 0` (real), tiene que haber sesiones `Humano`; si `preguntas` está en `por_inventar`, decide tú (más probable cuanto más grande y ambiguo el issue: ~20 % de media) y pon en `preguntas` el número de dudas, coherente con las sesiones `Humano` (1 o más).
- **Tiempos**: todo el issue cabe entre el commit anterior de la rama (`cerrado_ms` del issue anterior) y su propio `cerrado_ms`; la última sesión acaba antes de `cerrado_ms`. Si dos commits están muy juntos (minutos), el issue es corto y comprimido; si hay días entre ellos, el issue no tiene por qué ocuparlos todos (empieza unas horas antes del cierre, o algún día antes si es grande o preguntó). Horario humano para las esperas a una persona (sus respuestas llegan entre las 8 y las 23).
- **Modelos y precios**: los modelos cambian con el tiempo según la fecha del commit (antes de 2026-05: `claude-opus-4-8[1m]` y `claude-sonnet-4-6`; de 2026-05 a 2026-10: `claude-opus-5-5` y `claude-sonnet-5-5`; después también `claude-fable-5-1`), con subagentes en Haiku o Sonnet. Usa la tabla `PRECIOS` de `datos.js`. `coste_usd` de cada sesión = suma de `modelos[m].coste_usd` y cuadra con sus tokens × precio.
- **Timeouts**: alguno muy raro (~1 % de las sesiones de fase, más en issues grandes), con `rc: 124`, `resultado: "timeout"` y `coste_usd`, `tokens`, `modelos` a `null`, como en `datos.js`.
- `session_id`: UUID generado con el aleatorio con semilla.

**`ia`**: el resumen del issue, **calculado a partir de las sesiones** que has inventado (no inventado aparte), siguiendo `dashboard-telemetria.md`: `inicio_ms` (primera sesión), `coste_usd` (suma), `coste_por_modelo` (de `modelos`), `coste_por_etapa` (la etapa sale de `sesion`, no de `fase`: `do-factory-fase-x` → la fase; `siguiente-fase` → «decidir la fase»; `dudas-respuestas` → «leer las respuestas»; `cerrar-respuestas` → «leer la revisión final»; `fusionar`; red de seguridad → «verificación»), `horas_maquina` (sesiones y redes de seguridad sin `dentro_de_sesion: true`), `horas_maquina_por_etapa`, `horas_maquina_por_modelo` (por el modelo de más coste de la sesión), `vueltas`, `vueltas_depuracion`, `pregunto_humano`, `espera_humano_min`, `timeouts`.

**`calidad`** (foto del producto Java al cerrar el issue; los demás campos de `calidad` son reales y te sirven de guía):

- `cobertura.java`: una serie que **evoluciona despacio** de un issue al siguiente (paseo aleatorio, de 0 a 100): sube cuando el commit añade tests (`tamano.tests`, `calidad.tests` crece), baja un poco cuando añade mucho código sin tests. Empieza según la proporción real `loc_tests / loc.java` del primer issue. `cobertura.ts` = 0 (solo se mide Java).
- `cobertura_ficheros`: 10 tramos (0–10 %… 90–100 %) que suman `calidad.ficheros` y cuya media ponderada se parece a `cobertura.java` (por ejemplo, la cobertura de cada fichero con una beta, como `ficherosCob` en `datos-5.js`).
- `crap_funciones` (7 tramos: ≤5, 5–10, 10–20, 20–30, 30–50, 50–100, >100) y `funciones_crap` (las de CRAP > 30): calculados con la fórmula CRAP = CC² × (1 − cob)³ + CC, usando la **distribución real** de complejidad (`complejidad_funciones`, 13 tramos: 1…10, 11–15, 16–20, >20) y una cobertura por función alrededor de `cobertura.java`. Tienen que sumar `calidad.funciones`.
- `avisos`: nº de avisos de análisis estático, proporcional a `loc.java` (unos 3–8 por cada 1.000 líneas), que baja en los `refactor` y sube con commits grandes.
- `vulnerabilidades`: casi siempre 0; de vez en cuando aparece una `media` o `alta` que desaparece en un commit de dependencias o build.

## Comprobaciones antes de acabar

Haz que el programa compruebe (y falle si no se cumple) y enséñame el resultado:

- Ningún campo real ha cambiado: compara con `<nombre>.reales.json` todos los campos que no estaban en `por_inventar`.
- Ningún issue queda con `por_inventar` no vacío ni con `ia.coste_usd == 0` (salvo que lo justifiques).
- En cada sesión con coste, `coste_usd` = suma de `modelos[*].coste_usd` (± 1e-9); el `ia` de cada issue cuadra con sus sesiones.
- Las sesiones de cada issue van en orden, no se solapan y acaban antes de `cerrado_ms`; `preguntas > 0` ⇔ hay sesiones `Humano`.
- Los histogramas suman lo que tienen que sumar.

Al final, dame un resumen: coste total, coste medio por issue y por talla (XS < 50 líneas, S < 200, M < 500, L < 1.500, XL más), reparto por tipo y por etapa, % de issues que preguntan y la evolución de la cobertura (primer, mitad y último issue), para ver que los datos tienen sentido.
