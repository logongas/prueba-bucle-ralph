import { Component, OnInit, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { FormsModule } from '@angular/forms';

export interface Tarea {
  id: number;
  texto: string;
  completada: boolean;
}

@Component({
  selector: 'app-root',
  imports: [FormsModule],
  templateUrl: './app.component.html',
  styleUrl: './app.component.css'
})
export class AppComponent implements OnInit {
  estadoServidor = '';
  textoNuevaTarea = '';
  mensajeError = '';
  tareas: Tarea[] = [];
  private http = inject(HttpClient);

  ngOnInit() {
    this.http.get('http://localhost:8080/health', { responseType: 'text' }).subscribe(r => {
      this.estadoServidor = r;
    });
    this.http.get<Tarea[]>('http://localhost:8080/tareas').subscribe(tareas => {
      this.tareas = tareas;
    });
  }

  cambiarCompletada(tarea: Tarea, event: Event) {
    const input = event.target as HTMLInputElement;
    const nuevoValor = input.checked;
    this.http.patch<Tarea>(`http://localhost:8080/tareas/${tarea.id}`, {completada: nuevoValor})
      .subscribe({
        next: (actualizada) => {
          tarea.completada = actualizada.completada;
        },
        error: () => {
          input.checked = tarea.completada;
        }
      });
  }

  anadirTarea() {
    this.http.post<{id: number, texto: string, completada: boolean}>(
      'http://localhost:8080/tareas',
      {texto: this.textoNuevaTarea}
    ).subscribe({
      next: (tareaCreada) => {
        this.tareas.push(tareaCreada);
        this.textoNuevaTarea = '';
        this.mensajeError = '';
      },
      error: (err) => {
        this.mensajeError = err.error?.detail ?? '';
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
    this.http.delete(`http://localhost:8080/tareas/${tarea.id}`, { observe: 'response' })
      .subscribe({
        next: (response) => {
          if (response.status === 204) {
            this.tareas = this.tareas.filter(t => t.id !== tarea.id);
          }
        },
        error: () => {}
      });
  }
}
