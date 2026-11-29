package com.example.servidor;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.web.client.TestRestTemplate;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.test.annotation.DirtiesContext;

import java.util.Arrays;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;

import static org.assertj.core.api.Assertions.assertThat;

// Tests de API de GET /tareas — TAREA-02 (ESC-01, ESC-02, ESC-03, ESC-04).
// Caja negra: @SpringBootTest con puerto aleatorio y peticiones HTTP reales;
// solo se mira lo que se ve desde fuera (código, cuerpo JSON). Cada test prepara
// sus propias tareas con textos únicos y filtra la respuesta a lo que creó, para
// no depender del orden ni de otras tareas que haya en el almacén en memoria.
@SpringBootTest(webEnvironment = WebEnvironment.RANDOM_PORT)
class ListarTareasApiTest {

    @LocalServerPort
    private int port;

    @Autowired
    private TestRestTemplate restTemplate;

    private String urlTareas() {
        return "http://localhost:" + port + "/tareas";
    }

    private void crearTarea(String texto) {
        ResponseEntity<Map> creada = restTemplate.postForEntity(
                urlTareas(), Map.of("texto", texto), Map.class);
        // Asegura que la tarea de preparación quedó guardada antes de listar.
        assertThat(creada.getStatusCode()).isEqualTo(HttpStatus.CREATED);
    }

    @Test
    void getTareasDevuelve200YUnArrayJson() { // ESC-01 (200), ESC-02 (array JSON)
        ResponseEntity<Map[]> respuesta = restTemplate.getForEntity(urlTareas(), Map[].class);

        assertThat(respuesta.getStatusCode()).isEqualTo(HttpStatus.OK);
        // El cuerpo deserializa a un array: ESC-02 (es un array JSON), no un objeto ni nulo.
        assertThat(respuesta.getBody()).isNotNull();
    }

    @Test
    void cadaTareaDevueltaTieneIdTextoYCompletada() { // ESC-03 — campos de cada tarea
        String texto = "ListarTareasApiTest-campos-" + port;
        crearTarea(texto);

        ResponseEntity<Map[]> respuesta = restTemplate.getForEntity(urlTareas(), Map[].class);

        assertThat(respuesta.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(respuesta.getBody()).isNotNull();
        Map<?, ?> tarea = Arrays.stream(respuesta.getBody())
                .filter(t -> texto.equals(t.get("texto")))
                .findFirst()
                .orElseThrow(() -> new AssertionError("La tarea creada no aparece en GET /tareas"));
        assertThat(tarea.get("id")).isInstanceOf(Number.class);
        assertThat(tarea.get("texto")).isEqualTo(texto);
        assertThat(tarea.get("completada")).isEqualTo(false);
    }

    @Test
    void getTareasDevuelveLasTareasEnOrdenDeCreacion() { // ESC-04 — orden de creación
        String marca = "ListarTareasApiTest-orden-" + port + "-";
        List<String> esperado = List.of(marca + "1", marca + "2", marca + "3");
        esperado.forEach(this::crearTarea);

        ResponseEntity<Map[]> respuesta = restTemplate.getForEntity(urlTareas(), Map[].class);

        assertThat(respuesta.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(respuesta.getBody()).isNotNull();
        // De la lista completa se queda solo con las tareas de este test (por su marca)
        // y comprueba que salen en el mismo orden en que se crearon.
        List<String> mias = Arrays.stream(respuesta.getBody())
                .map(t -> String.valueOf(t.get("texto")))
                .filter(t -> t.startsWith(marca))
                .collect(Collectors.toList());
        assertThat(mias).containsExactlyElementsOf(esperado);
    }

    @Test
    @DirtiesContext(methodMode = DirtiesContext.MethodMode.BEFORE_METHOD)
    void getTareasConAlmacenVacioDevuelveArrayVacio() { // TAREA-02 — array vacío
        // BEFORE_METHOD recrea el contexto antes de este test, así el almacén en
        // memoria arranca vacío (sin siembra) y se puede comprobar el array vacío.
        ResponseEntity<Map[]> respuesta = restTemplate.getForEntity(urlTareas(), Map[].class);

        assertThat(respuesta.getStatusCode()).isEqualTo(HttpStatus.OK);
        assertThat(respuesta.getBody()).isNotNull();
        assertThat(respuesta.getBody()).isEmpty();
    }
}
