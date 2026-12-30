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

// ESC-04
@SpringBootTest(webEnvironment = WebEnvironment.RANDOM_PORT)
class HealthApiTest {

    @LocalServerPort
    private int port;

    @Autowired
    private TestRestTemplate restTemplate;

    @Test
    void getHealthDevuelve200YStatusOk() { // ESC-03, ESC-04
        ResponseEntity<Map> respuesta = restTemplate.getForEntity(
                "http://localhost:" + port + "/health", Map.class);

        assertThat(respuesta.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(respuesta.getBody()).containsEntry("status", "ok");
        assertThat(respuesta.getBody()).containsEntry("aplicacion", "lista-de-tareas");
        assertThat(respuesta.getBody()).containsEntry("parte", "servidor");
        assertThat(respuesta.getBody()).containsEntry("version", "1");
    }
}
