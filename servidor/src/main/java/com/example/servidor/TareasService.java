package com.example.servidor;

import org.springframework.stereotype.Service;

import java.util.ArrayList;
import java.util.List;
import java.util.Optional;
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

    public Optional<Tarea> completarTarea(Long id, boolean completada) {
        return tareas.stream()
            .filter(t -> t.getId().equals(id))
            .findFirst()
            .map(t -> {
                t.setCompletada(completada);
                return t;
            });
    }

    public Optional<Tarea> borrarTarea(Long id) {
        return tareas.stream()
            .filter(t -> t.getId().equals(id))
            .findFirst()
            .map(t -> {
                tareas.remove(t);
                return t;
            });
    }

    public ResumenTareas resumen() {
        long total = tareas.size();
        long completadas = tareas.stream().filter(Tarea::isCompletada).count();
        return new ResumenTareas(total, completadas, total - completadas);
    }
}
