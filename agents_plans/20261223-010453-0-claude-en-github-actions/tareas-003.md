---
description: Tras subir los cambios, otro job compila el proyecto, pasa sus tests y comprueba que arranca; si algo falla, la ejecución sale en rojo.
---

# Fase 3 · Tests y arranque

Al acabar, cada ejecución dice si lo que ha quedado en la rama compila, pasa los tests y arranca. Los cambios ya están subidos: aquí solo se decide el color.

- [✅] Añadir a `claude-ejecutar.yml` el job `comprobar`, después de `subir` y en una máquina nueva, sin secretos y con `contents: read`. Hace checkout del SHA que da `subir` (si Claude no cambió nada, el último de la rama) en `proyecto/`, usa `preparar-ubuntu` y ejecuta, cada uno en su paso, `just build`, `just test-offline-fast` y `just start`. Después comprueba que `just info` da `running: true` en `back` y `front`, y que `http://localhost:8080/health` y `http://localhost:4200` responden 200. Si fallan los tests, se intenta igualmente arrancar; si falla `build`, no. `just stop` se ejecuta siempre al final. Cualquier fallo deja el job en rojo.
- [✅] Escribir el resultado de cada paso (bien, mal o no ejecutado) en `$GITHUB_STEP_SUMMARY`, y darlo como salida del job para el comentario de la fase 4. Subir como artefacto (30 días, con `include-hidden-files: true`) los `.run/*.log`, también si ha fallado algo.
- [✅] Comprobar que todo funciona, en GitHub y con la rama `prueba-claude`. (1) Un cambio inocuo: todo en verde. (2) Romper a propósito un test en la rama con un commit propio y lanzar un prompt que no lo toque: los cambios de Claude se suben, `comprobar` y la ejecución salen en rojo y están los logs. Al acabar, borrar la rama.
- [✅] Actualizar la wiki: qué se comprueba, qué significa el rojo y dónde están los logs.
