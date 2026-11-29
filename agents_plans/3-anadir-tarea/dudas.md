# Dudas

## D-01 · ¿Qué debe hacer el servidor con un texto vacío o muy largo?

- Estado: [x]
- Contexto: el issue dice explícitamente «Qué se hace con un texto vacío o muy largo lo decide la persona: preguntarlo». `spec.md` lo deja como fuera de alcance, pero el issue pide que se pregunte. Lo apuntó la fase Planeando al escribir `diseno.md`.
- Respuesta recomendada: devolver 422 Unprocessable Entity si el texto está vacío o supera, por ejemplo, 500 caracteres, porque es el código estándar REST para fallos de validación de negocio (no de sintaxis).
- Descartado: ignorar la validación y crear la tarea de todas formas (texto vacío no tiene sentido semántico); 400 Bad Request (reservado para errores de formato del JSON, no de reglas de negocio).
- Abierto: el límite de longitud máxima (¿200 caracteres? ¿500? ¿sin límite?) y si se devuelve un mensaje de error en el cuerpo o solo el código HTTP.
- Respuesta: lo decide la persona (2026-11-29):
  - **Código**: 400 Bad Request si `texto` es nulo, está vacío o solo tiene espacios (`@NotBlank`), o si tiene más de 200 caracteres (`@Size(max = 200)`). Se valida con `@Valid` en el `@RequestBody`, y hace falta añadir `spring-boot-starter-validation` al `pom.xml`.
  - **Cuerpo del error**: Problem Details (RFC 9457), `Content-Type: application/problem+json`, con la clase `ProblemDetail` de Spring 6. Comprobado en Spring Boot 3.4.5: `spring.mvc.problemdetails.enabled=true` solo da `detail: "Invalid request content."`, así que se escribe un manejador propio, un `@RestControllerAdvice` que extiende `ResponseEntityExceptionHandler` y redefine `handleMethodArgumentNotValid`. Pone en `detail` el mensaje en castellano de la anotación que ha fallado (p. ej. «El texto no puede estar vacío», «El texto no puede tener más de 200 caracteres»).
  - **Cliente**: no valida por su cuenta; envía siempre y, si el servidor responde con error, muestra el `detail` del Problem Details en un `div` de mensajes encima del botón «Añadir». No se pidió nada sobre el campo: se entiende que con error conserva lo escrito (solo se vacía al crear la tarea, ESC-04) y que el mensaje se borra al añadir una tarea con éxito.
