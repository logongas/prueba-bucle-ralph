# prueba-bucle-ralph

## La aplicación: lista de tareas

Una lista de tareas: se añaden, se listan y se marcan como completadas. Es una aplicación de prueba, pequeña a propósito.

- **Servidor.** API REST en Java 25 con Spring Boot, compilado con el wrapper de Maven (`./mvnw`).
- **Cliente.** Aplicación web en Angular.
- **Datos.** Todo en memoria, sin base de datos: al parar el servidor se pierden las tareas.
- **Tests.** Del servidor: unitarios con JUnit y de API con `@SpringBootTest`. Del cliente: unitarios con Karma.

El proyecto se compila, se arranca y se prueba con `just`, desde la raíz del repositorio (`just` a secas explica las recetas). El detalle está en la wiki: [desarrollo](agents_wiki/comun/desarrollo.md).
