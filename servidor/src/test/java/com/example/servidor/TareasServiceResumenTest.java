package com.example.servidor;

import org.junit.jupiter.api.Test;

import static org.assertj.core.api.Assertions.assertThat;

// Tests unitarios de TareasService.resumen() — TAREA-01 del issue 86 (ESC-01, ESC-02, ESC-03)
class TareasServiceResumenTest {

    @Test
    void resumenSinTareasVaACero() { // ESC-02
        TareasService servicio = new TareasService();

        ResumenTareas resumen = servicio.resumen();

        assertThat(resumen.getTotal()).isEqualTo(0L);
        assertThat(resumen.getCompletadas()).isEqualTo(0L);
        assertThat(resumen.getPendientes()).isEqualTo(0L);
    }

    @Test
    void resumenCuentaTotalCompletadasYPendientes() { // ESC-01 — 3 tareas, 1 completada
        TareasService servicio = new TareasService();
        Tarea primera = servicio.crearTarea("Primera");
        servicio.crearTarea("Segunda");
        servicio.crearTarea("Tercera");
        servicio.completarTarea(primera.getId(), true);

        ResumenTareas resumen = servicio.resumen();

        assertThat(resumen.getTotal()).isEqualTo(3L);
        assertThat(resumen.getCompletadas()).isEqualTo(1L);
        assertThat(resumen.getPendientes()).isEqualTo(2L);
    }

    @Test
    void resumenConTodasPendientes() { // ESC-01 — ninguna completada
        TareasService servicio = new TareasService();
        servicio.crearTarea("Una");
        servicio.crearTarea("Otra");

        ResumenTareas resumen = servicio.resumen();

        assertThat(resumen.getTotal()).isEqualTo(2L);
        assertThat(resumen.getCompletadas()).isEqualTo(0L);
        assertThat(resumen.getPendientes()).isEqualTo(2L);
    }

    @Test
    void resumenConTodasCompletadas() { // ESC-01 — pendientes = total - completadas = 0
        TareasService servicio = new TareasService();
        Tarea una = servicio.crearTarea("Una");
        Tarea otra = servicio.crearTarea("Otra");
        servicio.completarTarea(una.getId(), true);
        servicio.completarTarea(otra.getId(), true);

        ResumenTareas resumen = servicio.resumen();

        assertThat(resumen.getTotal()).isEqualTo(2L);
        assertThat(resumen.getCompletadas()).isEqualTo(2L);
        assertThat(resumen.getPendientes()).isEqualTo(0L);
    }

    @Test
    void resumenSigueAlCrearYCompletar() { // ESC-03 — crear dos y completar una: 2/1/1
        TareasService servicio = new TareasService();
        Tarea una = servicio.crearTarea("Una");
        servicio.crearTarea("Otra");
        servicio.completarTarea(una.getId(), true);

        ResumenTareas resumen = servicio.resumen();

        assertThat(resumen.getTotal()).isEqualTo(2L);
        assertThat(resumen.getCompletadas()).isEqualTo(1L);
        assertThat(resumen.getPendientes()).isEqualTo(1L);
    }

    @Test
    void resumenSigueAlDescompletar() { // ESC-03 — descompletar vuelve a pendiente
        TareasService servicio = new TareasService();
        Tarea una = servicio.crearTarea("Una");
        servicio.crearTarea("Otra");
        servicio.completarTarea(una.getId(), true);
        servicio.completarTarea(una.getId(), false);

        ResumenTareas resumen = servicio.resumen();

        assertThat(resumen.getTotal()).isEqualTo(2L);
        assertThat(resumen.getCompletadas()).isEqualTo(0L);
        assertThat(resumen.getPendientes()).isEqualTo(2L);
    }

    @Test
    void resumenSigueAlBorrarLaCompletada() { // ESC-03 — tras borrar la completada: 1/0/1
        TareasService servicio = new TareasService();
        Tarea una = servicio.crearTarea("Una");
        servicio.crearTarea("Otra");
        servicio.completarTarea(una.getId(), true);
        servicio.borrarTarea(una.getId());

        ResumenTareas resumen = servicio.resumen();

        assertThat(resumen.getTotal()).isEqualTo(1L);
        assertThat(resumen.getCompletadas()).isEqualTo(0L);
        assertThat(resumen.getPendientes()).isEqualTo(1L);
    }
}
