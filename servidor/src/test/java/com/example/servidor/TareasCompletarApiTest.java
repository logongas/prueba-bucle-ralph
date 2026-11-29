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
import org.springframework.http.ResponseEntity;

import java.util.Arrays;
import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;

// Tests de API de PATCH /tareas/{id} — ESC-01, ESC-02, ESC-03, ESC-07
@SpringBootTest(webEnvironment = WebEnvironment.RANDOM_PORT)
class TareasCompletarApiTest {

    @LocalServerPort
    private int port;

    @Autowired
    private TestRestTemplate restTemplate;

    private String url(String path) {
        return "http://localhost:" + port + path;
    }

    private Map<?, ?> crearTarea(String texto) {
        ResponseEntity<Map> respuesta = restTemplate.postForEntity(
                url("/tareas"), Map.of("texto", texto), Map.class);
        assertThat(respuesta.getStatusCode()).isEqualTo(HttpStatus.CREATED);
        return respuesta.getBody();
    }

    @Test
    void patchCompletadaTrueDevuelve200YTareaConCompletadaTrue() { // ESC-01 (completada true), ESC-07
        Map<?, ?> tarea = crearTarea("TareasCompletarApiTest-completar-" + port);
        Number id = (Number) tarea.get("id");

        HttpEntity<Map<String, Boolean>> peticion = new HttpEntity<>(Map.of("completada", true));
        ResponseEntity<Map> respuesta = restTemplate.exchange(
                url("/tareas/" + id), HttpMethod.PATCH, peticion, Map.class);

        assertThat(respuesta.getStatusCode()).isEqualTo(HttpStatus.OK);
        Map<?, ?> cuerpo = respuesta.getBody();
        assertThat(cuerpo).isNotNull();
        assertThat(cuerpo.get("id")).isEqualTo(id);
        assertThat(cuerpo.get("texto")).isEqualTo("TareasCompletarApiTest-completar-" + port);
        assertThat(cuerpo.get("completada")).isEqualTo(true);
    }

    @Test
    void patchCompletadaFalseDevuelve200YTareaConCompletadaFalse() { // ESC-01 (completada false), ESC-07
        Map<?, ?> tarea = crearTarea("TareasCompletarApiTest-descompletar-" + port);
        Number id = (Number) tarea.get("id");

        HttpEntity<Map<String, Boolean>> completar = new HttpEntity<>(Map.of("completada", true));
        restTemplate.exchange(url("/tareas/" + id), HttpMethod.PATCH, completar, Map.class);

        HttpEntity<Map<String, Boolean>> descompletar = new HttpEntity<>(Map.of("completada", false));
        ResponseEntity<Map> respuesta = restTemplate.exchange(
                url("/tareas/" + id), HttpMethod.PATCH, descompletar, Map.class);

        assertThat(respuesta.getStatusCode()).isEqualTo(HttpStatus.OK);
        Map<?, ?> cuerpo = respuesta.getBody();
        assertThat(cuerpo).isNotNull();
        assertThat(cuerpo.get("completada")).isEqualTo(false);
    }

    @Test
    void patchIdInexistenteDevuelve404() { // ESC-02, ESC-07
        HttpEntity<Map<String, Boolean>> peticion = new HttpEntity<>(Map.of("completada", true));
        ResponseEntity<Map> respuesta = restTemplate.exchange(
                url("/tareas/99999"), HttpMethod.PATCH, peticion, Map.class);

        assertThat(respuesta.getStatusCode()).isEqualTo(HttpStatus.NOT_FOUND);
    }

    @Test
    void patchActualizaEstadoEnGetTareas() { // ESC-03
        Map<?, ?> tarea = crearTarea("TareasCompletarApiTest-persistencia-" + port);
        Number id = (Number) tarea.get("id");

        HttpEntity<Map<String, Boolean>> peticion = new HttpEntity<>(Map.of("completada", true));
        restTemplate.exchange(url("/tareas/" + id), HttpMethod.PATCH, peticion, Map.class);

        ResponseEntity<Map[]> respuesta = restTemplate.getForEntity(url("/tareas"), Map[].class);
        assertThat(respuesta.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(respuesta.getBody()).isNotNull();
        Map<?, ?> tareaActualizada = Arrays.stream(respuesta.getBody())
                .filter(t -> id.equals(t.get("id")))
                .findFirst()
                .orElseThrow(() -> new AssertionError("La tarea patcheada no aparece en GET /tareas"));
        assertThat(tareaActualizada.get("completada")).isEqualTo(true);
    }
}
