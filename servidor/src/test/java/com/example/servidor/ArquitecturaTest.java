package com.example.servidor;

import com.tngtech.archunit.core.domain.JavaClasses;
import com.tngtech.archunit.core.importer.ClassFileImporter;
import com.tngtech.archunit.core.importer.ImportOption;
import com.tngtech.archunit.library.GeneralCodingRules;
import org.junit.jupiter.api.Test;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.stereotype.Service;
import org.springframework.web.bind.annotation.CrossOrigin;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.servlet.mvc.method.annotation.ResponseEntityExceptionHandler;

import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.classes;
import static com.tngtech.archunit.lang.syntax.ArchRuleDefinition.noClasses;

// Reglas de arquitectura del servidor, comprobadas con ArchUnit sobre el código de producción.
// Cada regla es un método @Test propio: cuando falla una, Surefire dice cuál.
class ArquitecturaTest {

    // DO_NOT_INCLUDE_TESTS deja fuera las clases de test, que están en el mismo paquete.
    private static final JavaClasses CLASES = new ClassFileImporter()
            .withImportOption(ImportOption.Predefined.DO_NOT_INCLUDE_TESTS)
            .importPackages("com.example.servidor");

    @Test
    void losControladoresTerminanEnController() {
        classes().that().areAnnotatedWith(RestController.class)
                .should().haveSimpleNameEndingWith("Controller")
                .check(CLASES);
    }

    @Test
    void losServiciosTerminanEnService() {
        classes().that().areAnnotatedWith(Service.class)
                .should().haveSimpleNameEndingWith("Service")
                .check(CLASES);
    }

    @Test
    void losAdvicesTerminanEnAdviceYExtiendenResponseEntityExceptionHandler() {
        classes().that().areAnnotatedWith(RestControllerAdvice.class)
                .should().haveSimpleNameEndingWith("Advice")
                .andShould().beAssignableTo(ResponseEntityExceptionHandler.class)
                .because("ADR-04 de agents_wiki/servidor/ADR.md")
                .check(CLASES);
    }

    // Dependencias entre capas. Las capas se reconocen por el estereotipo de Spring, no por el paquete:
    // @RestController es la capa web, @Service la de servicio, @RestControllerAdvice el manejo de errores,
    // y lo que no lleva ninguno (ni @SpringBootApplication) es modelo o DTO.

    @Test
    void losServiciosNoDependenDeLaCapaWeb() {
        noClasses().that().areAnnotatedWith(Service.class)
                .should().dependOnClassesThat().resideInAnyPackage("org.springframework.web..", "org.springframework.http..")
                .orShould().dependOnClassesThat().areAnnotatedWith(RestController.class)
                .orShould().dependOnClassesThat().areAnnotatedWith(RestControllerAdvice.class)
                .check(CLASES);
    }

    @Test
    void elModeloYLosDtosNoDependenDeSpring() {
        // jakarta.validation no es Spring: los DTOs de petición pueden llevar sus anotaciones.
        noClasses().that().areNotAnnotatedWith(RestController.class)
                .and().areNotAnnotatedWith(Service.class)
                .and().areNotAnnotatedWith(RestControllerAdvice.class)
                .and().areNotAnnotatedWith(SpringBootApplication.class)
                .should().dependOnClassesThat().resideInAPackage("org.springframework..")
                .check(CLASES);
    }

    @Test
    void unControladorNoDependeDeOtroControlador() {
        noClasses().that().areAnnotatedWith(RestController.class)
                .should().dependOnClassesThat().areAnnotatedWith(RestController.class)
                .check(CLASES);
    }

    @Test
    void sinInyeccionPorCampo() {
        // Prohíbe @Autowired, @Value, @Inject y @Resource en campos: la inyección es por constructor.
        GeneralCodingRules.NO_CLASSES_SHOULD_USE_FIELD_INJECTION.check(CLASES);
    }

    // Decisiones del servidor (agents_wiki/servidor/ADR.md) que se pueden comprobar en el bytecode.

    @Test
    void cadaControladorLlevaCrossOrigin() {
        // Solo comprueba que la anotación está, no el valor de origins.
        classes().that().areAnnotatedWith(RestController.class)
                .should().beAnnotatedWith(CrossOrigin.class)
                .because("ADR-02 de agents_wiki/servidor/ADR.md")
                .check(CLASES);
    }
}
