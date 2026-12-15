import { TestBed, ComponentFixture } from '@angular/core/testing';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { provideHttpClient } from '@angular/common/http';

import { TareaListado } from './tarea-listado';
import { Tarea } from '../../../../api/tareas/tarea.model';

// Issue 90 · TAREA-01: la lista de tareas con aspecto de tabla (cabecera «Hecha · Tarea · Acciones»
// justo antes del único <ul class="tareas-tabla">, un <li class="tarea"> por tarea).
describe('TareaListado · Issue 90 · TAREA-01 · lista con aspecto de tabla', () => {
  const URL_HEALTH = 'http://localhost:8080/health';
  const URL_TAREAS = 'http://localhost:8080/tareas';
  const URL_RESUMEN = 'http://localhost:8080/tareas/resumen';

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
    const listar = httpMock.match(req => req.method === 'GET' && req.url === URL_TAREAS);
    expect(listar.length).withContext('peticiones GET /tareas abiertas').toBe(1);
    listar[0].flush(tareas);
    const completadas = tareas.filter(t => t.completada).length;
    httpMock.match(req => req.method === 'GET' && req.url === URL_RESUMEN).forEach(req =>
      req.flush({ total: tareas.length, completadas, pendientes: tareas.length - completadas }));
    fixture.detectChanges();
    return fixture.nativeElement as HTMLElement;
  }

  const TRES_TAREAS: Tarea[] = [
    { id: 1, texto: 'Comprar pan', completada: false },
    { id: 2, texto: 'Llamar a Ana', completada: true },
    { id: 3, texto: 'Estudiar', completada: false }
  ];

  it('TAREA-01: con tareas hay una sola cabecera .tareas-cabecera', () => {
    const raiz = iniciar(TRES_TAREAS);
    expect(raiz.querySelectorAll('.tareas-cabecera').length).toBe(1);
  });

  it('TAREA-01: la cabecera es un <div>, no un <li>, y va justo antes del único <ul>', () => {
    const raiz = iniciar(TRES_TAREAS);
    const uls = raiz.querySelectorAll('ul');
    expect(uls.length).toBe(1);
    const cabecera = raiz.querySelector('.tareas-cabecera') as HTMLElement;
    expect(cabecera.tagName).toBe('DIV');
    expect(cabecera.closest('li')).toBeNull();
    expect(uls[0].previousElementSibling).toBe(cabecera);
  });

  it('TAREA-01: la cabecera tiene tres <span> «Hecha», «Tarea» y «Acciones», en ese orden', () => {
    const raiz = iniciar(TRES_TAREAS);
    const cabecera = raiz.querySelector('.tareas-cabecera') as HTMLElement;
    const spans = Array.from(cabecera.querySelectorAll(':scope > span'))
      .map(s => (s.textContent ?? '').trim());
    expect(spans).toEqual(['Hecha', 'Tarea', 'Acciones']);
  });

  it('TAREA-01: el <ul> tiene la clase tareas-tabla', () => {
    const raiz = iniciar(TRES_TAREAS);
    const ul = raiz.querySelector('ul') as HTMLUListElement;
    expect(ul.classList.contains('tareas-tabla')).toBeTrue();
  });

  it('TAREA-01: con tres tareas hay tres <li class="tarea">, sin contar la cabecera', () => {
    const raiz = iniciar(TRES_TAREAS);
    const ul = raiz.querySelector('ul.tareas-tabla') as HTMLUListElement;
    const lis = ul.querySelectorAll('li');
    expect(lis.length).toBe(3);
    lis.forEach(li => expect(li.classList.contains('tarea')).toBeTrue());
    expect(raiz.querySelectorAll('li').length).toBe(3);
  });

  it('TAREA-01: cada fila sigue con su checkbox, su .tarea-texto y su botón «Borrar»', () => {
    const raiz = iniciar(TRES_TAREAS);
    const lis = Array.from(raiz.querySelectorAll('ul.tareas-tabla > li.tarea'));
    expect(lis.length).toBe(3);
    lis.forEach((li, i) => {
      const checkbox = li.querySelector('input[type="checkbox"]') as HTMLInputElement;
      expect(checkbox).not.toBeNull();
      expect(checkbox.checked).toBe(TRES_TAREAS[i].completada);
      const texto = li.querySelector('.tarea-texto') as HTMLElement;
      expect((texto.textContent ?? '').trim()).toBe(TRES_TAREAS[i].texto);
      expect(texto.classList.contains('completada')).toBe(TRES_TAREAS[i].completada);
      expect((li.querySelector('button')?.textContent ?? '').trim()).toBe('Borrar');
    });
  });

  it('TAREA-01: con una sola tarea hay cabecera y un solo <li>', () => {
    const raiz = iniciar([{ id: 7, texto: 'Única', completada: false }]);
    expect(raiz.querySelectorAll('.tareas-cabecera').length).toBe(1);
    expect(raiz.querySelectorAll('ul.tareas-tabla > li.tarea').length).toBe(1);
  });

  it('TAREA-01: el <p> «N pendientes» sigue siendo el hermano siguiente del <ul>', () => {
    const raiz = iniciar(TRES_TAREAS);
    const ul = raiz.querySelector('ul') as HTMLUListElement;
    const siguiente = ul.nextElementSibling as HTMLElement;
    expect(siguiente.tagName).toBe('P');
    expect((siguiente.textContent ?? '').trim()).toBe('2 pendientes');
  });

  it('TAREA-01: sin tareas («No hay tareas») no hay cabecera ni <ul>', () => {
    const raiz = iniciar([]);
    const textos = Array.from(raiz.querySelectorAll('p')).map(p => (p.textContent ?? '').trim());
    expect(textos).toContain('No hay tareas');
    expect(raiz.querySelector('.tareas-cabecera')).toBeNull();
    expect(raiz.querySelector('ul')).toBeNull();
    expect(raiz.textContent).not.toContain('Acciones');
  });
});
