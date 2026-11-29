import { Component, OnInit, inject } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { FormsModule } from '@angular/forms';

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
  private http = inject(HttpClient);

  ngOnInit() {
    this.http.get('http://localhost:8080/health', { responseType: 'text' }).subscribe(r => {
      this.estadoServidor = r;
    });
  }

  anadirTarea() {
    this.http.post<{id: number, texto: string, completada: boolean}>(
      'http://localhost:8080/tareas',
      {texto: this.textoNuevaTarea}
    ).subscribe({
      next: () => {
        this.textoNuevaTarea = '';
        this.mensajeError = '';
      },
      error: (err) => {
        this.mensajeError = err.error?.detail ?? '';
      }
    });
  }
}
