# Dudas

## D-01 · ¿El cliente pide confirmación antes de borrar?
- Estado: [x]
- Contexto: el issue dice explícitamente que esta decisión la toma la persona. La confirmación añadiría un diálogo (nativo `confirm()` o modal) antes de llamar al endpoint, para evitar borrados accidentales.
- Respuesta recomendada: no pedir confirmación, por coherencia con el resto de la aplicación (crear y completar no piden confirmación) y para mantener la UX simple. Las tareas se pueden recrear fácilmente, y un clic en el botón de borrar ya es una acción deliberada.
- Descartado: diálogo nativo `confirm()`: funciona pero la UX es inconsistente con el estilo de la app. Modal propio: complejidad no justificada en este issue.
- Abierto: si se decide que sí hay confirmación, habrá que añadir ESC-07 en spec.md («Al pulsar borrar, aparece una confirmación; si se cancela, no se llama al endpoint ni desaparece la tarea»).
- Respuesta: no pedir confirmación; el botón borra directamente, igual que crear y completar. spec.md no cambia (no hay ESC-07).
