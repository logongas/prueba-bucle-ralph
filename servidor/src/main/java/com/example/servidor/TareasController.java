package com.example.servidor;

import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.CrossOrigin;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.Valid;

@CrossOrigin(origins = "http://localhost:4200")
@RestController
public class TareasController {

    private final TareasService tareasService;

    public TareasController(TareasService tareasService) {
        this.tareasService = tareasService;
    }

    @GetMapping("/tareas")
    public List<Tarea> listarTareas() {
        return tareasService.listarTareas();
    }

    @GetMapping("/tareas/resumen")
    public ResumenTareas resumen() {
        return tareasService.resumen();
    }

    @PostMapping("/tareas")
    public ResponseEntity<Tarea> crearTarea(@Valid @RequestBody NuevaTareaRequest request) {
        Tarea tarea = tareasService.crearTarea(request.getTexto());
        return ResponseEntity.status(HttpStatus.CREATED).body(tarea);
    }

    @PatchMapping("/tareas/{id}")
    public ResponseEntity<Tarea> completarTarea(@PathVariable Long id, @RequestBody CompletarTareaRequest request) {
        return tareasService.completarTarea(id, request.getCompletada())
            .map(ResponseEntity::ok)
            .orElse(ResponseEntity.notFound().build());
    }

    @DeleteMapping("/tareas/{id}")
    public ResponseEntity<Void> borrarTarea(@PathVariable Long id) {
        return tareasService.borrarTarea(id)
            .<ResponseEntity<Void>>map(t -> ResponseEntity.noContent().build())
            .orElse(ResponseEntity.notFound().build());
    }
}
