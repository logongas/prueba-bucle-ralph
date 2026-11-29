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

// Tests de API de DELETE /tareas/{id} — ESC-01, ESC-02, ESC-06
@SpringBootTest(webEnvironment = WebEnvironment.RANDOM_PORT)
class TareasBorrarApiTest {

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
    void deleteExistenteDevuelve204YTareaDesapareceDeGet() { // ESC-01, ESC-06
        Map<?, ?> tarea = crearTarea("TareasBorrarApiTest-borrar-" + port);
        Number id = (Number) tarea.get("id");

        ResponseEntity<Void> respuesta = restTemplate.exchange(
                url("/tareas/" + id), HttpMethod.DELETE, HttpEntity.EMPTY, Void.class);

        assertThat(respuesta.getStatusCode()).isEqualTo(HttpStatus.NO_CONTENT);

        ResponseEntity<Map[]> get = restTemplate.getForEntity(url("/tareas"), Map[].class);
        assertThat(get.getStatusCode()).isEqualTo(HttpStatus.OK);
        boolean sigue = Arrays.stream(get.getBody())
                .anyMatch(t -> id.equals(t.get("id")));
        assertThat(sigue).isFalse();
    }

    @Test
    void deleteIdInexistenteDevuelve404() { // ESC-02, ESC-06
        ResponseEntity<Void> respuesta = restTemplate.exchange(
                url("/tareas/99999"), HttpMethod.DELETE, HttpEntity.EMPTY, Void.class);

        assertThat(respuesta.getStatusCode()).isEqualTo(HttpStatus.NOT_FOUND);
    }
}
