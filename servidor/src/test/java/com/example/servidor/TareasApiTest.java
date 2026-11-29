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

// ESC-01, ESC-02, ESC-05 — TAREA-02
@SpringBootTest(webEnvironment = WebEnvironment.RANDOM_PORT)
class TareasApiTest {

    @LocalServerPort
    private int port;

    @Autowired
    private TestRestTemplate restTemplate;

    @Test
    void postTareasDevuelve201ConIdTextoYCompletadaFalse() { // ESC-01, ESC-05
        Map<String, String> peticion = Map.of("texto", "Comprar leche");

        ResponseEntity<Map> respuesta = restTemplate.postForEntity(
                "http://localhost:" + port + "/tareas", peticion, Map.class);

        assertThat(respuesta.getStatusCode()).isEqualTo(HttpStatus.CREATED);
        Map<?, ?> cuerpo = respuesta.getBody();
        assertThat(cuerpo).isNotNull();
        assertThat(cuerpo.get("id")).isInstanceOf(Number.class);
        assertThat(cuerpo.get("texto")).isEqualTo("Comprar leche");
        assertThat(cuerpo.get("completada")).isEqualTo(false);
    }

    @Test
    void postTareasDosLlamadasDevuelvenIdDistinto() { // ESC-02
        Map<String, String> peticion = Map.of("texto", "Tarea de prueba");

        ResponseEntity<Map> primera = restTemplate.postForEntity(
                "http://localhost:" + port + "/tareas", peticion, Map.class);
        ResponseEntity<Map> segunda = restTemplate.postForEntity(
                "http://localhost:" + port + "/tareas", peticion, Map.class);

        assertThat(primera.getBody()).isNotNull();
        assertThat(segunda.getBody()).isNotNull();
        assertThat(primera.getBody().get("id")).isNotEqualTo(segunda.getBody().get("id"));
    }
}
