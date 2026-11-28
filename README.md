# prueba-bucle-ralph

Prueba el concepto de un proyecto que se gestiona con el bucle de Ralph (la fábrica, en `factory/`).

## La aplicación: lista de tareas

Una lista de tareas: se añaden, se listan y se marcan como completadas. Es pequeña a propósito: sirve para probar la fábrica, no por sí misma.

- **Servidor.** API REST en Java 25 con Spring Boot, compilado con el wrapper de Maven (`./mvnw`).
- **Cliente.** Aplicación web en Angular.
- **Datos.** Todo en memoria, sin base de datos: al parar el servidor se pierden las tareas.
- **Tests.** Del servidor: unitarios con JUnit y de API con `@SpringBootTest`, que se lanzan con `./mvnw test`. El cliente no tiene tests unitarios.

Cada funcionalidad se construye en su propio issue. Cómo se compila, se prueba y se arranca está en la wiki (`agents_wiki/`), cuando el esqueleto exista.
