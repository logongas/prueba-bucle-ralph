---
type: plan
title: Tareas para añadir ArchUnit al servidor
description: Pasos para añadir ArchUnit al servidor con tests unitarios que comprueban reglas de arquitectura sobre el paquete único, y documentarlo en la wiki.
---

# Tareas para añadir ArchUnit al servidor

Añadir ArchUnit al servidor Spring Boot y una clase de tests unitarios, `ArquitecturaTest`, que comprueba reglas de arquitectura sobre el código de producción: nombres por estereotipo, dependencias entre capas y las decisiones del `ADR.md` del servidor que se pueden comprobar en el bytecode.

## Intención

El issue pide que el proyecto use ArchUnit para tener tests unitarios con reglas de arquitectura. El objetivo es que un cambio futuro que rompa una convención del servidor (un controlador sin `@CrossOrigin`, un servicio que importe la capa web, un campo con `@Autowired`) haga fallar `./mvnw verify`, que es la red de seguridad de la fábrica. Las reglas tienen que pasar hoy, decir algo propio de este proyecto, y el cambio tiene que ser pequeño: el issue dice que es muy sencillo.

## Contexto

- Todo el código de producción está en un solo paquete, `com.example.servidor` (`servidor/src/main/java/com/example/servidor/`): `ServidorApplication`, `HealthController` y `TareasController` (`@RestController` con `@CrossOrigin`), `TareasService` (`@Service`), `Tarea` (modelo), `NuevaTareaRequest` y `CompletarTareaRequest` (DTOs de petición, con `jakarta.validation`) y `ValidacionAdvice` (`@RestControllerAdvice` que extiende `ResponseEntityExceptionHandler`).
- Los tests están en el mismo paquete, `servidor/src/test/java/com/example/servidor/`: tests de API con `@SpringBootTest` y un test unitario, `TareasServiceTest`. La inyección es por constructor en todo el código.
- `servidor/pom.xml` hereda de `spring-boot-starter-parent` 3.4.5, que trae JUnit 5.11.4, JUnit Platform 1.11.4 y Surefire 3.5.3. Spring Boot no gestiona la versión de ArchUnit: hay que fijarla.
- La última versión de ArchUnit en Maven Central es la 1.5.1 y se resuelve desde el sandbox.
- Las decisiones del servidor están en `agents_wiki/servidor/ADR.md`. Dos se pueden comprobar en el bytecode: ADR-02 (cada controlador lleva `@CrossOrigin`) y ADR-04 (el advice extiende `ResponseEntityExceptionHandler`).
- Comprobado en una copia aislada: con `archunit-junit5` (1.4.1 y 1.5.1) y `@AnalyzeClasses` + `@ArchTest`, Surefire ejecuta la clase con `Tests run: 0` y el build queda verde sin evaluar ninguna regla, incluso con una regla que debe fallar. Con el artefacto `archunit` y métodos `@Test` normales que hacen `regla.check(clases)`, las reglas se ejecutan y fallan cuando deben. Las ocho reglas de este plan pasan sobre el código actual (30 tests en total, 0 fallos) y, al quitar `@CrossOrigin` de `HealthController`, falla exactamente la regla del ADR-02.
- Las órdenes de compilar y probar están en `agents_wiki/comun/desarrollo.md`: `cd servidor && ./mvnw test`.

## Tareas

Las cuatro tareas trabajan sobre la misma clase, `servidor/src/test/java/com/example/servidor/ArquitecturaTest.java`. Cada regla es un método `@Test` propio, con nombre en castellano, que llama a `.check(CLASES)`: así, cuando falla una, el informe de Surefire dice cuál. Las reglas con una decisión detrás llevan `.because("ADR-nn de agents_wiki/servidor/ADR.md")`.

### TAREA-01 · Dependencia de ArchUnit y ArquitecturaTest con las reglas de nombres

En `servidor/pom.xml`, añadir la dependencia con `<scope>test</scope>` y versión fija:

```xml
<dependency>
    <groupId>com.tngtech.archunit</groupId>
    <artifactId>archunit</artifactId>
    <version>1.5.1</version>
    <scope>test</scope>
</dependency>
```

Es el artefacto `archunit` (el núcleo), no `archunit-junit5`: ver la decisión «ArchUnit como tests JUnit 5 normales».

Crear `servidor/src/test/java/com/example/servidor/ArquitecturaTest.java`, una clase JUnit 5 normal, sin `@SpringBootTest` ni ninguna anotación de ArchUnit, con:

- Un campo `private static final JavaClasses CLASES = new ClassFileImporter().withImportOption(ImportOption.Predefined.DO_NOT_INCLUDE_TESTS).importPackages("com.example.servidor");`. `DO_NOT_INCLUDE_TESTS` deja fuera las clases de test, que están en el mismo paquete.
- Tres métodos `@Test`, uno por regla, con `ArchRuleDefinition.classes()`:
  - `losControladoresTerminanEnController`: las clases con `@RestController` tienen nombre simple terminado en `Controller`.
  - `losServiciosTerminanEnService`: las clases con `@Service` tienen nombre simple terminado en `Service`.
  - `losAdvicesTerminanEnAdvice`: las clases con `@RestControllerAdvice` tienen nombre simple terminado en `Advice`.

Comprobación: `cd servidor && ./mvnw test` → `ArquitecturaTest` con 3 tests, 0 fallos, y los 22 tests anteriores intactos.

Tests: no

### TAREA-02 · Reglas de dependencias entre capas

Añadir a `ArquitecturaTest` cuatro métodos `@Test`:

- `losServiciosNoDependenDeLaCapaWeb`: `noClasses().that().areAnnotatedWith(Service.class)` no dependen de clases de `org.springframework.web..` ni `org.springframework.http..` (`resideInAnyPackage`), ni de clases anotadas con `@RestController` ni con `@RestControllerAdvice` (encadenado con `.orShould().dependOnClassesThat()...`).
- `elModeloYLosDtosNoDependenDeSpring`: `noClasses().that()` no están anotadas con `@RestController`, ni con `@Service`, ni con `@RestControllerAdvice`, ni con `@SpringBootApplication` (encadenado con `.and().areNotAnnotatedWith(...)`), no dependen de clases de `org.springframework..`. Hoy esas clases son `Tarea`, `NuevaTareaRequest` y `CompletarTareaRequest`; `jakarta.validation` no es Spring y sigue permitido.
- `unControladorNoDependeDeOtroControlador`: `noClasses().that().areAnnotatedWith(RestController.class)` no dependen de clases anotadas con `@RestController`.
- `sinInyeccionPorCampo`: `GeneralCodingRules.NO_CLASSES_SHOULD_USE_FIELD_INJECTION.check(CLASES)` (prohíbe `@Autowired`, `@Value`, `@Inject` y `@Resource` en campos; la inyección sigue siendo por constructor).

Comprobación: `cd servidor && ./mvnw test` → `ArquitecturaTest` con 7 tests, 0 fallos.

Tests: no

### TAREA-03 · Reglas que comprueban las decisiones del servidor

Añadir a `ArquitecturaTest`:

- `cadaControladorLlevaCrossOrigin`: `classes().that().areAnnotatedWith(RestController.class).should().beAnnotatedWith(CrossOrigin.class).because("ADR-02 de agents_wiki/servidor/ADR.md")`. Solo comprueba que la anotación está, no el valor de `origins`.
- Completar `losAdvicesTerminanEnAdvice` (TAREA-01) con `.andShould().beAssignableTo(ResponseEntityExceptionHandler.class).because("ADR-04 de agents_wiki/servidor/ADR.md")`, y renombrarlo a `losAdvicesTerminanEnAdviceYExtiendenResponseEntityExceptionHandler`.

Comprobar que la regla muerde: quitar temporalmente `@CrossOrigin` de `HealthController`, lanzar `cd servidor && ./mvnw test -Dtest=ArquitecturaTest` y ver que falla solo `cadaControladorLlevaCrossOrigin`; restaurar `HealthController` antes del commit (`git status` sin cambios en `src/main`).

Comprobación: `cd servidor && ./mvnw test` → `ArquitecturaTest` con 8 tests, 0 fallos; `cd servidor && ./mvnw -q verify` → BUILD SUCCESS.

Tests: no

### TAREA-04 · Documentar las reglas de arquitectura en la wiki

Leer antes `agents_wiki/wiki-update.md`. Cambios:

- `agents_wiki/servidor/ADR.md`: pasar las dos decisiones candidatas de la sección **Decisiones** de este plan, como ADR-10 y ADR-11, con el formato del fichero (Contexto, Decisión, Alternativas descartadas, Consecuencias). Actualizar la `description` del frontmatter.
- `agents_wiki/servidor/arquitectura.md`, nueva, `type: tecnico`: cómo está organizado el servidor (un solo paquete, los estereotipos y sus nombres, la inyección por constructor, qué puede depender de qué) y que esas reglas las comprueba `ArquitecturaTest` con ArchUnit: una regla nueva se añade ahí como un método `@Test` y las que tienen una decisión detrás citan su ADR. No copiar la lista de reglas: decir dónde está.
- `agents_wiki/index.md`: añadir `arquitectura.md` a la sección Servidor con su `description`, y actualizar la descripción de `servidor/ADR.md`.

Tests: no

## Decisiones

### ArchUnit como tests JUnit 5 normales, con el artefacto `archunit`, no con `archunit-junit5` y `@ArchTest`

Candidata a ADR: `agents_wiki/servidor/ADR.md`

- **Contexto**: ArchUnit ofrece dos formas de escribir reglas: su motor de JUnit 5 (`archunit-junit5`, con `@AnalyzeClasses` y campos `@ArchTest`), o el núcleo (`archunit`) con un `ClassFileImporter` y métodos `@Test` normales que llaman a `regla.check(clases)`. En una copia aislada del servidor, con Surefire 3.5.3 y JUnit Platform 1.11.4 (los de Spring Boot 3.4.5), la primera forma, con las versiones 1.4.1 y 1.5.1, ejecuta la clase con `Tests run: 0`: el build queda verde sin evaluar ninguna regla, incluso con una que debe fallar. La causa no se ha confirmado. La segunda forma ejecuta las reglas y falla cuando debe.
- **Decisión**: la dependencia es `com.tngtech.archunit:archunit:1.5.1` (scope test), y `ArquitecturaTest` es una clase JUnit 5 corriente: un campo estático con las clases importadas (`DO_NOT_INCLUDE_TESTS`, para dejar fuera los tests del mismo paquete) y un método `@Test` por regla.
- **Alternativas descartadas**: `archunit-junit5` con `@ArchTest`, por lo anterior: un test que no se ejecuta y queda en verde es peor que no tenerlo. Cambiar las versiones de JUnit que gestiona Spring Boot para que el motor funcione: más riesgo y fuera del tamaño del issue.
- **Consecuencias**: cada regla es un test con nombre propio y Surefire dice cuál falla. Una regla nueva es un método `@Test` más. Si en el futuro se actualiza Spring Boot y se quiere `@ArchTest`, antes hay que comprobar con una regla que deba fallar que las reglas se ejecutan.

### Reglas por anotaciones y nombres sobre el paquete único, sin reorganizar en paquetes por capa

Candidata a ADR: `agents_wiki/servidor/ADR.md`

- **Contexto**: el servidor tiene ocho clases en un solo paquete. Las reglas de capas de ArchUnit (`layeredArchitecture()`) se definen por paquetes, así que usarlas obliga a mover siete de las ocho clases de producción y un test a paquetes nuevos (`controlador`, `servicio`, `modelo`). El issue dice que es muy sencillo.
- **Decisión**: las capas se reconocen por los estereotipos de Spring, no por el paquete: `@RestController` es la capa web, `@Service` la de servicio, `@RestControllerAdvice` el manejo de errores, y lo que no lleva ninguno (ni `@SpringBootApplication`) es modelo o DTO. Las reglas comprueban nombres por estereotipo, dependencias permitidas entre esas capas, inyección por constructor y las decisiones ADR-02 y ADR-04. Ejecutadas contra el código actual pasan las ocho, y quitar `@CrossOrigin` de un controlador hace fallar exactamente la del ADR-02.
- **Alternativas descartadas**: reorganizar en paquetes por capa y usar `layeredArchitecture()`: once o doce ficheros tocados para un issue muy sencillo, y la opción no llegó a ejecutarse. Solo reglas genéricas de `GeneralCodingRules` y `slices().should().beFreeOfCycles()`: ninguna ata el test a una decisión del proyecto, y la regla de ciclos es vacía con un solo paquete.
- **Consecuencias**: no cambia ningún fichero de `src/main`. Si algún día el servidor crece y se parte en paquetes, se añade entonces `layeredArchitecture()` sin tirar las reglas de ahora, que siguen valiendo.

### Las tareas llevan `Tests: no`

La clase `ArquitecturaTest` es el entregable del issue: es el código que escribe la fase Implementando, y se comprueba ejecutándola con `./mvnw test` y provocando una violación (TAREA-03). No hay un código aparte que probar sin leerlo, así que la fase Creando tests no tiene nada que escribir en este issue.

## Documentación

- `agents_wiki/servidor/ADR.md`: dos ADR nuevos (ADR-10 y ADR-11) con las dos decisiones candidatas, y su `description`.
- `agents_wiki/servidor/arquitectura.md`: página nueva con la organización del servidor y dónde se comprueban sus reglas.
- `agents_wiki/index.md`: la página nueva en Servidor y la descripción actualizada del `ADR.md`.

## Dudas

Ninguna.

## Descartado

- `archunit-junit5` con `@AnalyzeClasses` y `@ArchTest`: con el Surefire y la JUnit Platform de Spring Boot 3.4.5 ejecuta cero tests y deja el build verde (comprobado con 1.4.1 y 1.5.1).
- Reorganizar el código en paquetes por capa y usar `layeredArchitecture()`: mueve siete de las ocho clases de producción para un issue muy sencillo.
- Solo reglas genéricas (`GeneralCodingRules`, ciclos entre slices): ninguna es propia del proyecto y la de ciclos no puede fallar con un paquete único.
- Una regla «los DTOs de petición terminan en `Request`»: no hay un predicado fiable para reconocer un DTO en un paquete plano sin escribir una condición propia.
- Comprobar el valor de `origins` en `@CrossOrigin` (ADR-02 fija `http://localhost:4200`): necesita una `ArchCondition` propia; la regla comprueba solo que la anotación está.

## Fuera de alcance

- El cliente Angular: el issue habla del proyecto con ArchUnit, que es una herramienta de Java.
- Partir el servidor en paquetes: no lo pide el issue.
- Cambiar las versiones de JUnit o Surefire que gestiona Spring Boot.
