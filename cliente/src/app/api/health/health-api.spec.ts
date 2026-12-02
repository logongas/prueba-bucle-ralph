import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';

import { HealthApi } from './health-api';

// TAREA-03 · HealthApi hace la misma petición que antes: GET http://localhost:8080/health como texto (ESC-04).
describe('HealthApi', () => {
  let api: HealthApi;
  let http: HttpTestingController;

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [provideHttpClient(), provideHttpClientTesting()],
    });
    api = TestBed.inject(HealthApi);
    http = TestBed.inject(HttpTestingController);
  });

  afterEach(() => {
    http.verify();
  });

  it('ESC-04: estado() hace GET http://localhost:8080/health sin cuerpo, pidiendo texto', () => {
    api.estado().subscribe();

    const peticion = http.expectOne('http://localhost:8080/health');
    expect(peticion.request.method).toBe('GET');
    expect(peticion.request.body).toBeNull();
    expect(peticion.request.responseType).toBe('text');
    peticion.flush('OK');
  });

  it('ESC-04: estado() devuelve el texto de la respuesta tal cual', () => {
    let recibido: string | undefined;
    api.estado().subscribe((texto) => (recibido = texto));

    http.expectOne({ method: 'GET', url: 'http://localhost:8080/health' }).flush('UP');

    expect(recibido).toBe('UP');
  });

  it('ESC-04: estado() no pide nada hasta que alguien se suscribe', () => {
    api.estado();

    expect(http.match('http://localhost:8080/health').length).toBe(0);
  });
});
