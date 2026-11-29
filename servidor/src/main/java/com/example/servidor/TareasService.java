package com.example.servidor;

import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.atomic.AtomicLong;

@Service
public class TareasService {

    private final List<Tarea> tareas = new ArrayList<>();
    private final AtomicLong contadorId = new AtomicLong(0);

    public Tarea crearTarea(String texto) {
        Long id = contadorId.incrementAndGet();
        Tarea tarea = new Tarea(id, texto, false);
        tareas.add(tarea);
        return tarea;
    }

    public List<Tarea> listarTareas() {
        return List.copyOf(tareas);
    }
}
