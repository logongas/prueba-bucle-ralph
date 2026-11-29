# Progreso

## Unidades hechas

- [x] TAREA-01 · Proyecto Spring Boot con el wrapper de Maven
- [x] TAREA-02 · Endpoint de vida
- [x] TAREA-03 · Proyecto Angular
- [x] TAREA-04 · Pantalla mínima con estado del servidor
- [x] TAREA-05 · Página de wiki de desarrollo

## Tests

- TAREA-02 · API · servidor/src/test/java/com/example/servidor/HealthApiTest.java

## Decisiones pasadas a la wiki

- spec.md, «Endpoint propio en lugar de Spring Boot Actuator» → agents_wiki/servidor/ADR.md, ADR-01

## Tests borrados
- cliente/src/app/app.component.spec.ts · tests unitarios del componente raíz Angular; el issue los deja fuera de alcance, y TAREA-04 cambió deliberadamente el componente (quitó `title`, reemplazó la plantilla) dejándolos obsoletos
