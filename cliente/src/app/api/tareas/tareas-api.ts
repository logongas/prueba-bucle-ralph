import { Injectable, inject } from '@angular/core';
import { HttpClient, HttpResponse } from '@angular/common/http';
import { Observable } from 'rxjs';
import { apiUrl } from '../api';
import { Tarea } from './tarea.model';
import { ResumenTareas } from './resumen-tareas.model';

/** Las peticiones a /tareas. Devuelve el Observable sin suscribirse ni tratar los errores. */
@Injectable({ providedIn: 'root' })
export class TareasApi {
  private http = inject(HttpClient);

  listar(): Observable<Tarea[]> {
    return this.http.get<Tarea[]>(apiUrl('/tareas'));
  }

  crear(texto: string): Observable<Tarea> {
    return this.http.post<Tarea>(apiUrl('/tareas'), { texto });
  }

  cambiarCompletada(id: number, completada: boolean): Observable<Tarea> {
    return this.http.patch<Tarea>(apiUrl('/tareas/' + id), { completada });
  }

  borrar(id: number): Observable<HttpResponse<unknown>> {
    return this.http.delete<unknown>(apiUrl('/tareas/' + id), { observe: 'response' });
  }

  resumen(): Observable<ResumenTareas> {
    return this.http.get<ResumenTareas>(apiUrl('/tareas/resumen'));
  }
}
