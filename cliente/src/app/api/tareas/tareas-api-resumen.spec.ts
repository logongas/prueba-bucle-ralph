import { TestBed } from '@angular/core/testing';
import { HttpErrorResponse, provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';

import { TareasApi } from './tareas-api';
import { ResumenTareas } from './resumen-tareas.model';

// TAREA-02 · TareasApi.resumen(): GET http://localhost:8080/tareas/resumen, devuelve el
// Observable sin suscribirse ni tratar errores (ESC-01, ESC-02, base de ESC-04 y ESC-07).
describe('TareasApi.resumen()', () => {
  let api: TareasApi;
  let http: HttpTestingController;

  const URL_RESUMEN = 'http://localhost:8080/tareas/resumen';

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

  it('TAREA-02 · ESC-01: hace GET http://localhost:8080/tareas/resumen sin cuerpo y devuelve el resumen', () => {
    let recibido: ResumenTareas | undefined;

    api.resumen().subscribe((r) => (recibido = r));

    const req = http.expectOne(URL_RESUMEN);
    expect(req.request.method).toBe('GET');
    expect(req.request.body).toBeNull();
    req.flush({ total: 3, completadas: 1, pendientes: 2 });

    expect(recibido).toEqual({ total: 3, completadas: 1, pendientes: 2 });
  });

  it('TAREA-02 · ESC-02: con el resumen a cero, devuelve total, completadas y pendientes a 0', () => {
    let recibido: ResumenTareas | undefined;

    api.resumen().subscribe((r) => (recibido = r));

    http.expectOne({ method: 'GET', url: URL_RESUMEN }).flush({ total: 0, completadas: 0, pendientes: 0 });

    expect(recibido).toEqual({ total: 0, completadas: 0, pendientes: 0 });
    expect(recibido?.completadas).toBe(0);
  });

  it('TAREA-02: no hace la petición hasta que alguien se suscribe', () => {
    const resumen$ = api.resumen();

    expect(http.match(URL_RESUMEN).length).toBe(0);

    let recibido: ResumenTareas | undefined;
    resumen$.subscribe((r) => (recibido = r));
    http.expectOne({ method: 'GET', url: URL_RESUMEN }).flush({ total: 1, completadas: 1, pendientes: 0 });

    expect(recibido).toEqual({ total: 1, completadas: 1, pendientes: 0 });
  });

  it('TAREA-02 · base de ESC-07: si el servidor falla, el error llega a quien se suscribe, sin tratarlo', () => {
    let recibido: ResumenTareas | undefined;
    let error: HttpErrorResponse | undefined;

    api.resumen().subscribe({
      next: (r) => (recibido = r),
      error: (e: HttpErrorResponse) => (error = e),
    });

    http
      .expectOne({ method: 'GET', url: URL_RESUMEN })
      .flush('fallo', { status: 500, statusText: 'Internal Server Error' });

    expect(recibido).toBeUndefined();
    expect(error).toBeInstanceOf(HttpErrorResponse);
    expect(error?.status).toBe(500);
  });
});
