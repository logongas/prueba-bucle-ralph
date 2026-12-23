---
description: Al terminar, la Action comenta en el issue el dinero y los tokens gastados por cada modelo.
---

# Fase 4 · Gasto

Al acabar, cada issue recibe un comentario con lo que ha costado. Si se lanza a mano, lo mismo va al resumen de la ejecución.

- [✅] En el job `trabajar`, sacar del JSON de Claude solo los números y guardarlos como artefacto `gasto.json`, también si Claude ha fallado: `total_cost_usd`, `modelUsage`, `num_turns`, `duration_ms` e `is_error`. No se guarda `result`, que es el texto de Claude.
- [✅] Crear `.github/claude/comentario-gasto.sh`, que convierte `gasto.json` en Markdown. Una tabla con una fila por modelo, de más a menos caro, y una de total: modelo, dinero en dólares (4 decimales), tokens de entrada, de salida, de caché leída y de caché escrita. Claude Code puede usar por dentro otros modelos además de Sonnet: salen todos. Debajo, turnos y duración, el resultado de `subir` y `comprobar`, el enlace al commit y a la ejecución, y la nota de que el dinero es precio de lista de la API y no lo que se paga con la suscripción. Sin `gasto.json`, dice que no se conoce el gasto. Hecho cuando se ha probado en local con uno de dos modelos, uno sin `modelUsage` y sin fichero.
- [✅] Añadir a `claude-ejecutar.yml` el job `gasto`, el último, con `if: ${{ !cancelled() }}`: se ejecuta aunque fallen los demás. Comenta en el issue si hay número y, en todo caso, escribe lo mismo en `$GITHUB_STEP_SUMMARY`. Es un comentario nuevo por ejecución.
- [✅] Comprobar que todo funciona, en GitHub y con la rama `prueba-claude`. (1) Desde un issue: aparece un solo comentario y el total es la suma de los modelos. (2) A mano: la tabla está en el resumen. (3) Con las pruebas en rojo: el comentario se publica y lo dice. Al acabar, borrar la rama y cerrar el issue.
- [✅] Actualizar la wiki: qué lleva el comentario y qué significa el dinero que dice.
