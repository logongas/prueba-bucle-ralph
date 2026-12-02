import { TestBed } from '@angular/core/testing';
import { HttpResponse, provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';

import { TareasApi } from './tareas-api';
import { Tarea } from './tarea.model';

// TAREA-03 · TareasApi hace las mismas peticiones que antes: método, URL y cuerpo (ESC-04).
describe('TareasApi', () => {
  let api: TareasApi;
  let http: HttpTestingController;

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [provideHttpClient(), provideHttpClientTesting()],
    });
    api = TestBed.inject(TareasApi);
    http = TestBed.inject(HttpTestingController);
  });

  afterEach(() => {
    http.verify();
  });

  it('ESC-04: listar() hace GET http://localhost:8080/tareas sin cuerpo y devuelve las tareas', () => {
    const tareas: Tarea[] = [
      { id: 1, texto: 'Comprar pan', completada: false },
      { id: 2, texto: 'Llamar', completada: true },
    ];
    let recibidas: Tarea[] | undefined;

    api.listar().subscribe(t => (recibidas = t));

    const req = http.expectOne('http://localhost:8080/tareas');
    expect(req.request.method).toBe('GET');
    expect(req.request.body).toBeNull();
    req.flush(tareas);

    expect(recibidas).toEqual(tareas);
  });

  it('ESC-04: crear(texto) hace POST http://localhost:8080/tareas con { texto } y devuelve la tarea creada', () => {
    const creada: Tarea = { id: 7, texto: 'Estudiar', completada: false };
    let recibida: Tarea | undefined;

    api.crear('Estudiar').subscribe(t => (recibida = t));

    const req = http.expectOne('http://localhost:8080/tareas');
    expect(req.request.method).toBe('POST');
    expect(req.request.body).toEqual({ texto: 'Estudiar' });
    req.flush(creada, { status: 201, statusText: 'Created' });

    expect(recibida).toEqual(creada);
  });

  it('ESC-04: cambiarCompletada(id, true) hace PATCH http://localhost:8080/tareas/{id} con { completada: true }', () => {
    const cambiada: Tarea = { id: 3, texto: 'Leer', completada: true };
    let recibida: Tarea | undefined;

    api.cambiarCompletada(3, true).subscribe(t => (recibida = t));

    const req = http.expectOne('http://localhost:8080/tareas/3');
    expect(req.request.method).toBe('PATCH');
    expect(req.request.body).toEqual({ completada: true });
    req.flush(cambiada);

    expect(recibida).toEqual(cambiada);
  });

  it('ESC-04: cambiarCompletada(id, false) hace PATCH http://localhost:8080/tareas/{id} con { completada: false }', () => {
    api.cambiarCompletada(12, false).subscribe();

    const req = http.expectOne('http://localhost:8080/tareas/12');
    expect(req.request.method).toBe('PATCH');
    expect(req.request.body).toEqual({ completada: false });
    req.flush({ id: 12, texto: 'Correr', completada: false });
  });

  it('ESC-04: borrar(id) hace DELETE http://localhost:8080/tareas/{id} sin cuerpo y devuelve la respuesta completa', () => {
    let respuesta: HttpResponse<unknown> | undefined;

    api.borrar(5).subscribe(r => (respuesta = r));

    const req = http.expectOne('http://localhost:8080/tareas/5');
    expect(req.request.method).toBe('DELETE');
    expect(req.request.body).toBeNull();
    req.flush(null, { status: 204, statusText: 'No Content' });

    expect(respuesta).toBeInstanceOf(HttpResponse);
    expect(respuesta?.status).toBe(204);
  });

  it('ESC-04: las peticiones no se lanzan hasta suscribirse (la página es quien se suscribe)', () => {
    api.listar();
    api.crear('x');
    api.cambiarCompletada(1, true);
    api.borrar(1);

    expect(http.match(() => true).length).toBe(0);
  });
});
