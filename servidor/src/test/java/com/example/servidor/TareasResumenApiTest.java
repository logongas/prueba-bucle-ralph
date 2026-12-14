package com.example.servidor;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.web.client.TestRestTemplate;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.test.annotation.DirtiesContext;
import org.springframework.test.annotation.DirtiesContext.ClassMode;

import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;

// Tests de API de GET /tareas/resumen — TAREA-01: ESC-01, ESC-02, ESC-03.
// Cada test arranca con un contexto nuevo (DirtiesContext) para empezar sin tareas en memoria.
@SpringBootTest(webEnvironment = WebEnvironment.RANDOM_PORT)
@DirtiesContext(classMode = ClassMode.BEFORE_EACH_TEST_METHOD)
class TareasResumenApiTest {

    @LocalServerPort
    private int port;

    @Autowired
    private TestRestTemplate restTemplate;

    private String url(String path) {
        return "http://localhost:" + port + path;
    }

    private long crearTarea(String texto) {
        ResponseEntity<Map> respuesta = restTemplate.postForEntity(
                url("/tareas"), Map.of("texto", texto), Map.class);
        assertThat(respuesta.getStatusCode()).isEqualTo(HttpStatus.CREATED);
        return ((Number) respuesta.getBody().get("id")).longValue();
    }

    private void marcarCompletada(long id, boolean completada) {
        ResponseEntity<Map> respuesta = restTemplate.exchange(
                url("/tareas/" + id), HttpMethod.PATCH,
                new HttpEntity<>(Map.of("completada", completada)), Map.class);
        assertThat(respuesta.getStatusCode()).isEqualTo(HttpStatus.OK);
    }

    private void borrar(long id) {
        ResponseEntity<Void> respuesta = restTemplate.exchange(
                url("/tareas/" + id), HttpMethod.DELETE, null, Void.class);
        assertThat(respuesta.getStatusCode()).isEqualTo(HttpStatus.NO_CONTENT);
    }

    private ResponseEntity<Map> pedirResumen() {
        return restTemplate.getForEntity(url("/tareas/resumen"), Map.class);
    }

    private void comprobarResumen(long total, long completadas, long pendientes) {
        ResponseEntity<Map> respuesta = pedirResumen();
        assertThat(respuesta.getStatusCode()).isEqualTo(HttpStatus.OK);
        Map<String, Object> cuerpo = respuesta.getBody();
        assertThat(cuerpo).isNotNull();
        assertThat(cuerpo.keySet()).containsExactlyInAnyOrder("total", "completadas", "pendientes");
        assertThat(cuerpo.get("total")).isInstanceOf(Number.class);
        assertThat(cuerpo.get("completadas")).isInstanceOf(Number.class);
        assertThat(cuerpo.get("pendientes")).isInstanceOf(Number.class);
        assertThat(((Number) cuerpo.get("total")).longValue()).isEqualTo(total);
        assertThat(((Number) cuerpo.get("completadas")).longValue()).isEqualTo(completadas);
        assertThat(((Number) cuerpo.get("pendientes")).longValue()).isEqualTo(pendientes);
    }

    @Test
    void sinTareasDevuelve200YTodoACero() { // ESC-02
        comprobarResumen(0, 0, 0);
    }

    @Test
    void respondeConJson() { // ESC-01: el cuerpo es un JSON
        ResponseEntity<Map> respuesta = pedirResumen();
        assertThat(respuesta.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(respuesta.getHeaders().getContentType()).isNotNull();
        assertThat(respuesta.getHeaders().getContentType().isCompatibleWith(MediaType.APPLICATION_JSON)).isTrue();
    }

    @Test
    void tresTareasConUnaCompletadaDevuelve3_1_2() { // ESC-01 (ejemplo del spec)
        long a = crearTarea("resumen-a");
        crearTarea("resumen-b");
        crearTarea("resumen-c");
        marcarCompletada(a, true);

        comprobarResumen(3, 1, 2);
    }

    @Test
    void todasPendientes() { // ESC-01: pendientes = total - completadas
        crearTarea("resumen-pendiente-1");
        crearTarea("resumen-pendiente-2");

        comprobarResumen(2, 0, 2);
    }

    @Test
    void todasCompletadas() { // ESC-01: pendientes = total - completadas
        long a = crearTarea("resumen-completada-1");
        long b = crearTarea("resumen-completada-2");
        marcarCompletada(a, true);
        marcarCompletada(b, true);

        comprobarResumen(2, 2, 0);
    }

    @Test
    void sigueAlCrearCompletarYBorrar() { // ESC-03 (ejemplo del spec)
        long a = crearTarea("resumen-cambios-1");
        comprobarResumen(1, 0, 1);

        crearTarea("resumen-cambios-2");
        comprobarResumen(2, 0, 2);

        marcarCompletada(a, true);
        comprobarResumen(2, 1, 1);

        borrar(a);
        comprobarResumen(1, 0, 1);
    }

    @Test
    void sigueAlDescompletar() { // ESC-03
        long a = crearTarea("resumen-descompletar-1");
        crearTarea("resumen-descompletar-2");
        marcarCompletada(a, true);
        comprobarResumen(2, 1, 1);

        marcarCompletada(a, false);
        comprobarResumen(2, 0, 2);
    }

    @Test
    void sigueAlBorrarUnaPendiente() { // ESC-03
        long a = crearTarea("resumen-borrar-1");
        long b = crearTarea("resumen-borrar-2");
        marcarCompletada(a, true);

        borrar(b);
        comprobarResumen(1, 1, 0);

        borrar(a);
        comprobarResumen(0, 0, 0);
    }
}
