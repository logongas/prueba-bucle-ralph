import { TestBed, ComponentFixture } from '@angular/core/testing';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { provideHttpClient } from '@angular/common/http';

import { TareaListado } from './tarea-listado';
import { Tarea } from '../../../../api/tareas/tarea.model';

// Issue 91 · TAREA-01: la cabecera de la tabla de tareas («Hecha · Tarea · Acciones», .tareas-cabecera)
// con el fondo rojo #ff0000 en vez del azul #6178e6, el texto sigue blanco y el <h1> de la página
// no se vuelve rojo (D-01).
describe('TareaListado · Issue 91 · TAREA-01 · cabecera de la tabla con fondo rojo', () => {
  const URL_HEALTH = 'http://localhost:8080/health';
  const URL_TAREAS = 'http://localhost:8080/tareas';
  const URL_RESUMEN = 'http://localhost:8080/tareas/resumen';

  const ROJO = 'rgb(255, 0, 0)';
  const BLANCO = 'rgb(255, 255, 255)';
  const AZUL_ANTERIOR = 'rgb(97, 120, 230)';

  let fixture: ComponentFixture<TareaListado>;
  let httpMock: HttpTestingController;

  beforeEach(() => {
    TestBed.configureTestingModule({
      imports: [TareaListado],
      providers: [provideHttpClient(), provideHttpClientTesting()]
    });
    fixture = TestBed.createComponent(TareaListado);
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => {
    httpMock.verify();
  });

  // Arranca la página respondiendo a /health, a GET /tareas con `tareas` y al resumen.
  function iniciar(tareas: Tarea[]): HTMLElement {
    fixture.detectChanges();
    httpMock.match(req => req.url === URL_HEALTH).forEach(req => req.flush('UP'));
    httpMock.match(req => req.method === 'GET' && req.url === URL_TAREAS).forEach(req => req.flush(tareas));
    const completadas = tareas.filter(t => t.completada).length;
    httpMock.match(req => req.method === 'GET' && req.url === URL_RESUMEN).forEach(req =>
      req.flush({ total: tareas.length, completadas, pendientes: tareas.length - completadas }));
    fixture.detectChanges();
    return fixture.nativeElement as HTMLElement;
  }

  function cabecera(raiz: HTMLElement): HTMLElement {
    const elemento = raiz.querySelector('.tareas-cabecera') as HTMLElement | null;
    expect(elemento).withContext('la cabecera .tareas-cabecera existe con tareas').not.toBeNull();
    return elemento as HTMLElement;
  }

  const DOS_TAREAS: Tarea[] = [
    { id: 1, texto: 'Comprar pan', completada: false },
    { id: 2, texto: 'Llamar a Ana', completada: true }
  ];

  it('TAREA-01: con tareas, el fondo calculado de .tareas-cabecera es rojo rgb(255, 0, 0)', () => {
    const raiz = iniciar(DOS_TAREAS);
    expect(getComputedStyle(cabecera(raiz)).backgroundColor).toBe(ROJO);
  });

  it('TAREA-01: el fondo de la cabecera ya no es el azul #6178e6', () => {
    const raiz = iniciar(DOS_TAREAS);
    expect(getComputedStyle(cabecera(raiz)).backgroundColor).not.toBe(AZUL_ANTERIOR);
  });

  it('TAREA-01: el texto de la cabecera sigue blanco rgb(255, 255, 255)', () => {
    const raiz = iniciar(DOS_TAREAS);
    expect(getComputedStyle(cabecera(raiz)).color).toBe(BLANCO);
  });

  it('TAREA-01: los textos «Hecha», «Tarea» y «Acciones» de la cabecera se ven blancos', () => {
    const raiz = iniciar(DOS_TAREAS);
    const spans = Array.from(cabecera(raiz).querySelectorAll('span')) as HTMLElement[];
    expect(spans.map(s => s.textContent?.trim())).toEqual(['Hecha', 'Tarea', 'Acciones']);
    spans.forEach(s => expect(getComputedStyle(s).color).withContext(`color de «${s.textContent?.trim()}»`).toBe(BLANCO));
  });

  it('TAREA-01 (D-01): el <h1> de la página no se vuelve rojo', () => {
    const raiz = iniciar(DOS_TAREAS);
    const h1 = raiz.querySelector('h1') as HTMLElement | null;
    expect(h1).withContext('la página tiene su <h1>').not.toBeNull();
    expect(getComputedStyle(h1 as HTMLElement).color).not.toBe(ROJO);
    expect(getComputedStyle(h1 as HTMLElement).backgroundColor).not.toBe(ROJO);
  });
});
