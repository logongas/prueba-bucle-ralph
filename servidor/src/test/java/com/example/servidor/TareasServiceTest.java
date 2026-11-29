package com.example.servidor;

import org.junit.jupiter.api.Test;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;

// Tests unitarios de TareasService.listarTareas() — TAREA-01 (ESC-03, ESC-04)
class TareasServiceTest {

    @Test
    void listarTareasSinNadaDevuelveListaVacia() { // TAREA-01 — almacén recién creado, sin siembra
        TareasService almacen = new TareasService();

        assertThat(almacen.listarTareas()).isEmpty();
    }

    @Test
    void listarTareasDevuelveLasTareasEnOrdenDeCreacion() { // ESC-04 — orden de inserción
        TareasService almacen = new TareasService();
        almacen.crearTarea("Primera");
        almacen.crearTarea("Segunda");
        almacen.crearTarea("Tercera");

        List<Tarea> tareas = almacen.listarTareas();

        assertThat(tareas).extracting(Tarea::getTexto)
                .containsExactly("Primera", "Segunda", "Tercera");
    }

    @Test
    void cadaTareaListadaTieneIdTextoYCompletadaFalse() { // ESC-03 — campos de cada tarea
        TareasService almacen = new TareasService();
        almacen.crearTarea("Comprar leche");

        List<Tarea> tareas = almacen.listarTareas();

        assertThat(tareas).hasSize(1);
        Tarea tarea = tareas.get(0);
        assertThat(tarea.getId()).isNotNull();
        assertThat(tarea.getTexto()).isEqualTo("Comprar leche");
        assertThat(tarea.isCompletada()).isFalse();
    }

    @Test
    void elCallerNoPuedeAlterarElAlmacenAtravesDeLaListaDevuelta() { // TAREA-01 — copia o vista inmodificable
        TareasService almacen = new TareasService();
        almacen.crearTarea("Original");

        List<Tarea> lista = almacen.listarTareas();
        // El llamador intenta añadir un elemento. Según el contrato (copia o vista
        // inmodificable), esto puede lanzar UnsupportedOperationException (vista
        // inmodificable) o ir a una copia propia; en ningún caso debe tocar el almacén.
        try {
            lista.add(new Tarea(999L, "Intrusa", false));
        } catch (UnsupportedOperationException e) {
            // Vista inmodificable: correcto, el almacén queda intacto.
        }

        List<Tarea> despues = almacen.listarTareas();
        assertThat(despues).extracting(Tarea::getTexto).containsExactly("Original");
    }
}
