---
type: tecnico
description: "Cómo está organizado el servidor Spring Boot: un solo paquete, capas por estereotipo con su sufijo de nombre, inyección por constructor y qué puede depender de qué, comprobado con ArchUnit en ArquitecturaTest"
tags: []
---

# Arquitectura del servidor

El servidor es una aplicación Spring Boot (Maven, `servidor/`) que expone la API REST de la lista de tareas con los datos en memoria. Esta página dice cómo está organizado su código y qué reglas tiene que cumplir una clase nueva. Por qué es así está en [ADR.md](ADR.md).

## Un solo paquete

Todo el código de producción está en el paquete `com.example.servidor` (`servidor/src/main/java/com/example/servidor/`), y los tests en el mismo paquete bajo `servidor/src/test/java/`. No hay subpaquetes por capa: las capas se reconocen por el estereotipo de Spring que lleva cada clase (ADR-11 de [ADR.md](ADR.md)). Qué clases hay se consulta en el código, no aquí.

## Capas y nombres

| Capa | Estereotipo | Sufijo del nombre | Qué hace |
|------|-------------|-------------------|----------|
| Web | `@RestController` | `Controller` | Atiende los endpoints y devuelve los códigos HTTP |
| Servicio | `@Service` | `Service` | Las operaciones sobre las tareas y su almacenamiento en memoria |
| Manejo de errores | `@RestControllerAdvice` | `Advice` | Convierte las excepciones en respuestas Problem Details |
| Modelo y DTOs | ninguno | sin sufijo fijo | La tarea y las peticiones que llegan al controlador |

La clase con `@SpringBootApplication` arranca la aplicación y no pertenece a ninguna capa. Una clase de producción nueva lleva el estereotipo de su capa y el sufijo que le corresponde; si no lleva ninguno, es modelo o DTO y queda sujeta a las reglas de esa capa.

## Reglas que cumple el código

- **Inyección por constructor**: las dependencias entran por el constructor, como campo `private final`. No hay `@Autowired`, `@Value`, `@Inject` ni `@Resource` en campos.
- **Un servicio no conoce la capa web**: no depende de `org.springframework.web..` ni de `org.springframework.http..`, ni de controladores ni de advices. Devuelve objetos del modelo u `Optional`; los códigos HTTP los decide el controlador.
- **El modelo y los DTOs no dependen de Spring**: no importan nada de `org.springframework..`. Sí pueden llevar anotaciones de `jakarta.validation`, que es donde van las reglas de validación de las peticiones (ADR-07 de [ADR.md](ADR.md)).
- **Un controlador no depende de otro controlador**: lo que comparten está en un servicio.
- **Cada controlador lleva `@CrossOrigin`** con el origen del cliente, `http://localhost:4200` (ADR-02 de [ADR.md](ADR.md)). No hay configuración global de CORS.
- **Cada advice extiende `ResponseEntityExceptionHandler`** y redefine el manejador que toque, para que la respuesta sea Problem Details construida por Spring (ADR-04 de [ADR.md](ADR.md)).

## Dónde se comprueban

Estas reglas las comprueba `ArquitecturaTest` (`servidor/src/test/java/com/example/servidor/ArquitecturaTest.java`) con ArchUnit, y forma parte de los tests normales: se ejecuta con `just test-offline-fast` (ver [desarrollo.md](/comun/desarrollo.md)) y, si una regla deja de cumplirse, los tests fallan. La lista exacta de reglas está en esa clase, no aquí.

- Es una clase JUnit 5 corriente, sin `@SpringBootTest` ni anotaciones de ArchUnit (ADR-10 de [ADR.md](ADR.md)): un campo estático importa las clases de producción del paquete (sin los tests, que están en el mismo paquete) y cada regla es un método `@Test` propio, con nombre en castellano, que llama a `.check(CLASES)`. Así, cuando una falla, el informe de Surefire dice cuál.
- Una regla nueva se añade ahí como un método `@Test` más. Si sale de una decisión, lleva `.because("ADR-nn de agents_wiki/servidor/ADR.md")`, y la decisión se escribe en [ADR.md](ADR.md) y la regla en esta página.
- Las reglas solo ven el bytecode: comprueban que `@CrossOrigin` está, no el valor de `origins`.
- Una regla `noClasses()` que prohíbe varias cosas encadena sus condiciones con `.orShould()`: ArchUnit niega la unión y la regla dice «ni A ni B ni C». Con `.andShould()` solo fallaría una clase que hiciera todas a la vez, y la regla dejaría de morder. Comprobado con ArchUnit 1.5.1 sobre `losServiciosNoDependenDeLaCapaWeb`: un servicio que usa `ResponseEntity` hace fallar la regla con `.orShould()` y la pasa con `.andShould()`.
- Si al ejecutar los tests `ArquitecturaTest` sale con `Tests run: 0`, las reglas no se han evaluado: se ha escrito con `@ArchTest` en vez de con `@Test` (ADR-10).
