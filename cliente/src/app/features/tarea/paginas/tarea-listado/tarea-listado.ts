import { Component, OnInit, inject } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { mensajesError } from '../../../../api/api';
import { HealthApi } from '../../../../api/health/health-api';
import { Tarea } from '../../../../api/tareas/tarea.model';
import { TareasApi } from '../../../../api/tareas/tareas-api';

@Component({
  imports: [FormsModule],
  templateUrl: './tarea-listado.html',
  styleUrl: './tarea-listado.scss'
})
export class TareaListado implements OnInit {
  estadoServidor = '';
  textoNuevaTarea = '';
  mensajeError = '';
  tareas: Tarea[] = [];
  completadas: number | null = null;
  private tareasApi = inject(TareasApi);
  private healthApi = inject(HealthApi);

  ngOnInit() {
    this.healthApi.estado().subscribe(r => {
      this.estadoServidor = r;
    });
    this.tareasApi.listar().subscribe(tareas => {
      this.tareas = tareas;
    });
    this.actualizarResumen();
  }

  cambiarCompletada(tarea: Tarea, event: Event) {
    const input = event.target as HTMLInputElement;
    const nuevoValor = input.checked;
    this.tareasApi.cambiarCompletada(tarea.id, nuevoValor)
      .subscribe({
        next: (actualizada) => {
          tarea.completada = actualizada.completada;
          this.actualizarResumen();
        },
        error: () => {
          input.checked = tarea.completada;
        }
      });
  }

  anadirTarea() {
    this.tareasApi.crear(this.textoNuevaTarea).subscribe({
      next: (tareaCreada) => {
        this.tareas.push(tareaCreada);
        this.textoNuevaTarea = '';
        this.mensajeError = '';
        this.actualizarResumen();
      },
      error: (err) => {
        this.mensajeError = mensajesError(err)[0] ?? '';
      }
    });
  }

  get tareasPendientes(): number {
    return this.tareas.filter(t => !t.completada).length;
  }

  get hayCompletadas(): boolean {
    return this.tareas.some(t => t.completada);
  }

  borrarCompletadas() {
    this.tareas.filter(t => t.completada).forEach(t => this.borrarTarea(t));
  }

  borrarTarea(tarea: Tarea) {
    this.tareasApi.borrar(tarea.id)
      .subscribe({
        next: (response) => {
          if (response.status === 204) {
            this.tareas = this.tareas.filter(t => t.id !== tarea.id);
            this.actualizarResumen();
          }
        },
        error: () => {}
      });
  }

  /** Pide el resumen al servidor y guarda las completadas; si falla, deja el último número (sin mensaje). */
  private actualizarResumen() {
    this.tareasApi.resumen().subscribe({
      next: (resumen) => {
        this.completadas = resumen.completadas;
      },
      error: () => {}
    });
  }
}
