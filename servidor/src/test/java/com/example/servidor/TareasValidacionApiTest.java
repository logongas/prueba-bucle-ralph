package com.example.servidor;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.web.client.TestRestTemplate;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;

import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;

// ESC-06, ESC-07, ESC-09 — TAREA-03 (issue 7); el límite del texto lo cubre TAREA-01 (issue 8)
@SpringBootTest(webEnvironment = WebEnvironment.RANDOM_PORT)
class TareasValidacionApiTest {

    @LocalServerPort
    private int port;

    @Autowired
    private TestRestTemplate restTemplate;

    @Test
    void textoVacioDa400ConProblemDetail() { // ESC-06, ESC-09
        Map<String, String> peticion = Map.of("texto", "");

        ResponseEntity<Map> respuesta = restTemplate.postForEntity(
                "http://localhost:" + port + "/tareas", peticion, Map.class);

        assertThat(respuesta.getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
        assertThat(respuesta.getHeaders().getFirst("Content-Type")).contains("application/problem+json");
        assertThat(respuesta.getBody()).isNotNull();
        assertThat(respuesta.getBody().get("detail")).isNotNull();
    }

    @Test
    void textoSoloEspaciosDa400ConProblemDetail() { // ESC-06, ESC-09
        Map<String, String> peticion = Map.of("texto", "   ");

        ResponseEntity<Map> respuesta = restTemplate.postForEntity(
                "http://localhost:" + port + "/tareas", peticion, Map.class);

        assertThat(respuesta.getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
        assertThat(respuesta.getHeaders().getFirst("Content-Type")).contains("application/problem+json");
        assertThat(respuesta.getBody()).isNotNull();
        assertThat(respuesta.getBody().get("detail")).isNotNull();
    }

    @Test
    void texto255CaracteresSeAcepta() { // TAREA-01 (issue 8): el límite del texto es 255
        Map<String, String> peticion = Map.of("texto", "a".repeat(255));

        ResponseEntity<Map> respuesta = restTemplate.postForEntity(
                "http://localhost:" + port + "/tareas", peticion, Map.class);

        assertThat(respuesta.getStatusCode()).isEqualTo(HttpStatus.CREATED);
        assertThat(respuesta.getBody()).isNotNull();
        assertThat(respuesta.getBody().get("texto")).isEqualTo("a".repeat(255));
    }

    @Test
    void texto256CaracteresDa400ConProblemDetail() { // TAREA-01 (issue 8): 256 supera el límite de 255
        Map<String, String> peticion = Map.of("texto", "a".repeat(256));

        ResponseEntity<Map> respuesta = restTemplate.postForEntity(
                "http://localhost:" + port + "/tareas", peticion, Map.class);

        assertThat(respuesta.getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
        assertThat(respuesta.getHeaders().getFirst("Content-Type")).contains("application/problem+json");
        assertThat(respuesta.getBody()).isNotNull();
        assertThat(respuesta.getBody().get("detail")).isEqualTo("El texto no puede tener más de 255 caracteres");
    }
}
