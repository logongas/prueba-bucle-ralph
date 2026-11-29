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

// ESC-06, ESC-07, ESC-09 — TAREA-03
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
    void texto201CaracteresDa400ConProblemDetail() { // ESC-07, ESC-09
        Map<String, String> peticion = Map.of("texto", "a".repeat(201));

        ResponseEntity<Map> respuesta = restTemplate.postForEntity(
                "http://localhost:" + port + "/tareas", peticion, Map.class);

        assertThat(respuesta.getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST);
        assertThat(respuesta.getHeaders().getFirst("Content-Type")).contains("application/problem+json");
        assertThat(respuesta.getBody()).isNotNull();
        assertThat(respuesta.getBody().get("detail")).isNotNull();
    }
}
