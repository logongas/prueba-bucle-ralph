import { TestBed, ComponentFixture } from '@angular/core/testing';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { provideHttpClient } from '@angular/common/http';

import { TareaListado } from './tarea-listado';
import { Tarea } from '../../../../api/tareas/tarea.model';

// TAREA-01: anadirTarea() empuja la tarea creada a this.tareas al recibir 201 (ESC-04)
describe('TareaListado · TAREA-01 · anadirTarea()', () => {
  let fixture: ComponentFixture<TareaListado>;
  let component: TareaListado;
  let httpMock: HttpTestingController;

  beforeEach(() => {
    TestBed.configureTestingModule({
      imports: [TareaListado],
      providers: [
        provideHttpClient(),
        provideHttpClientTesting()
      ]
    });

    fixture = TestBed.createComponent(TareaListado);
    component = fixture.componentInstance;
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => {
    httpMock.verify();
  });

  // ESC-04: al recibir 201, la tarea aparece en el array local
  it('ESC-04: añade la tarea recibida del servidor a this.tareas al recibir 201', () => {
    const tareaCreada: Tarea = { id: 1, texto: 'Comprar pan', completada: false };
    component.textoNuevaTarea = 'Comprar pan';
    component.tareas = [];

    component.anadirTarea();

    const req = httpMock.expectOne('http://localhost:8080/tareas');
    expect(req.request.method).toBe('POST');
    req.flush(tareaCreada, { status: 201, statusText: 'Created' });

    // Issue 86 · TAREA-03: tras el 201 la página vuelve a pedir el resumen.
    const resumen = httpMock.expectOne(r => r.method === 'GET' && r.url === 'http://localhost:8080/tareas/resumen');
    resumen.flush({ total: 1, completadas: 0, pendientes: 1 });

    expect(component.tareas.length).toBe(1);
    expect(component.tareas[0]).toEqual(tareaCreada);
  });

  // ESC-04: tras el 201, el campo de texto queda vacío
  it('ESC-04: limpia textoNuevaTarea y mensajeError al recibir 201', () => {
    const tareaCreada: Tarea = { id: 2, texto: 'Leer', completada: false };
    component.textoNuevaTarea = 'Leer';
    component.mensajeError = 'error previo';

    component.anadirTarea();

    const req = httpMock.expectOne('http://localhost:8080/tareas');
    req.flush(tareaCreada, { status: 201, statusText: 'Created' });

    // Issue 86 · TAREA-03: tras el 201 la página vuelve a pedir el resumen.
    const resumen = httpMock.expectOne(r => r.method === 'GET' && r.url === 'http://localhost:8080/tareas/resumen');
    resumen.flush({ total: 1, completadas: 0, pendientes: 1 });

    expect(component.textoNuevaTarea).toBe('');
    expect(component.mensajeError).toBe('');
  });

  // ESC-04 (negativo): si el servidor devuelve error, this.tareas no cambia
  it('ESC-04: no modifica this.tareas si el servidor devuelve error', () => {
    const tareaPreexistente: Tarea = { id: 10, texto: 'Existente', completada: false };
    component.textoNuevaTarea = '';
    component.tareas = [tareaPreexistente];

    component.anadirTarea();

    const req = httpMock.expectOne('http://localhost:8080/tareas');
    req.flush({ detail: 'El texto no puede estar vacío' }, { status: 400, statusText: 'Bad Request' });

    expect(component.tareas.length).toBe(1);
    expect(component.tareas[0]).toEqual(tareaPreexistente);
  });

  // ESC-04 (negativo): si el servidor devuelve error, mensajeError se rellena con detail
  it('ESC-04: asigna el detail del error a mensajeError al recibir 4xx', () => {
    component.textoNuevaTarea = '';
    component.mensajeError = '';

    component.anadirTarea();

    const req = httpMock.expectOne('http://localhost:8080/tareas');
    req.flush({ detail: 'El texto no puede estar vacío' }, { status: 400, statusText: 'Bad Request' });

    expect(component.mensajeError).toBe('El texto no puede estar vacío');
  });
});

// TAREA-02: getter tareasPendientes y contador «N/M tareas» en la plantilla (ESC-01 a ESC-06)
describe('TareaListado · TAREA-02 · tareasPendientes y contador', () => {
  let fixture: ComponentFixture<TareaListado>;
  let component: TareaListado;
  let httpMock: HttpTestingController;

  beforeEach(() => {
    TestBed.configureTestingModule({
      imports: [TareaListado],
      providers: [
        provideHttpClient(),
        provideHttpClientTesting()
      ]
    });

    fixture = TestBed.createComponent(TareaListado);
    component = fixture.componentInstance;
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => {
    httpMock.verify();
  });

  // ESC-03: getter devuelve el número de tareas con completada === false
  it('ESC-03: tareasPendientes devuelve 2 con 2 pendientes y 1 completada', () => {
    component.tareas = [
      { id: 1, texto: 'Pendiente', completada: false },
      { id: 2, texto: 'Completada', completada: true },
      { id: 3, texto: 'Pendiente2', completada: false }
    ];
    expect(component.tareasPendientes).toBe(2);
  });

  // ESC-02: getter devuelve 0 cuando no hay tareas
  it('ESC-02: tareasPendientes devuelve 0 cuando no hay tareas', () => {
    component.tareas = [];
    expect(component.tareasPendientes).toBe(0);
  });

  // ESC-05: tareasPendientes disminuye al completar vía cambiarCompletada()
  it('ESC-05: tareasPendientes disminuye al completar una tarea vía cambiarCompletada()', () => {
    component.tareas = [{ id: 1, texto: 'T1', completada: false }];
    expect(component.tareasPendientes).toBe(1);

    const event = { target: { checked: true } } as unknown as Event;
    component.cambiarCompletada(component.tareas[0], event);

    const req = httpMock.expectOne('http://localhost:8080/tareas/1');
    expect(req.request.method).toBe('PATCH');
    const actualizada: Tarea = { id: 1, texto: 'T1', completada: true };
    req.flush(actualizada, { status: 200, statusText: 'OK' });

    // Issue 86 · TAREA-03: tras el 200 la página vuelve a pedir el resumen.
    const resumen = httpMock.expectOne(r => r.method === 'GET' && r.url === 'http://localhost:8080/tareas/resumen');
    resumen.flush({ total: 1, completadas: 1, pendientes: 0 });

    expect(component.tareasPendientes).toBe(0);
  });

  // ESC-05: tareasPendientes aumenta al descompletar vía cambiarCompletada()
  it('ESC-05: tareasPendientes aumenta al descompletar una tarea vía cambiarCompletada()', () => {
    component.tareas = [{ id: 1, texto: 'T1', completada: true }];
    expect(component.tareasPendientes).toBe(0);

    const event = { target: { checked: false } } as unknown as Event;
    component.cambiarCompletada(component.tareas[0], event);

    const req = httpMock.expectOne('http://localhost:8080/tareas/1');
    expect(req.request.method).toBe('PATCH');
    const actualizada: Tarea = { id: 1, texto: 'T1', completada: false };
    req.flush(actualizada, { status: 200, statusText: 'OK' });

    // Issue 86 · TAREA-03: tras el 200 la página vuelve a pedir el resumen.
    const resumen = httpMock.expectOne(r => r.method === 'GET' && r.url === 'http://localhost:8080/tareas/resumen');
    resumen.flush({ total: 1, completadas: 0, pendientes: 1 });

    expect(component.tareasPendientes).toBe(1);
  });

  // ESC-06: tareasPendientes disminuye al borrar una tarea pendiente vía borrarTarea()
  it('ESC-06: tareasPendientes disminuye al borrar una tarea pendiente vía borrarTarea()', () => {
    component.tareas = [
      { id: 1, texto: 'T1', completada: false },
      { id: 2, texto: 'T2', completada: false }
    ];
    expect(component.tareasPendientes).toBe(2);

    component.borrarTarea(component.tareas[0]);

    const req = httpMock.expectOne('http://localhost:8080/tareas/1');
    expect(req.request.method).toBe('DELETE');
    req.flush(null, { status: 204, statusText: 'No Content' });

    // Issue 86 · TAREA-03: tras el 204 la página vuelve a pedir el resumen.
    const resumen = httpMock.expectOne(r => r.method === 'GET' && r.url === 'http://localhost:8080/tareas/resumen');
    resumen.flush({ total: 1, completadas: 0, pendientes: 1 });

    expect(component.tareasPendientes).toBe(1);
  });

  // ESC-06: tareasPendientes no cambia al borrar una tarea completada vía borrarTarea()
  it('ESC-06: tareasPendientes no cambia al borrar una tarea completada vía borrarTarea()', () => {
    component.tareas = [
      { id: 1, texto: 'T1', completada: false },
      { id: 2, texto: 'T2', completada: true }
    ];
    expect(component.tareasPendientes).toBe(1);

    component.borrarTarea(component.tareas[1]);

    const req = httpMock.expectOne('http://localhost:8080/tareas/2');
    expect(req.request.method).toBe('DELETE');
    req.flush(null, { status: 204, statusText: 'No Content' });

    // Issue 86 · TAREA-03: tras el 204 la página vuelve a pedir el resumen.
    const resumen = httpMock.expectOne(r => r.method === 'GET' && r.url === 'http://localhost:8080/tareas/resumen');
    resumen.flush({ total: 1, completadas: 0, pendientes: 1 });

    expect(component.tareasPendientes).toBe(1);
  });

  // ESC-04: getter aumenta al añadir una tarea pendiente
  it('ESC-04: tareasPendientes aumenta al añadir una tarea pendiente al array', () => {
    component.tareas = [];
    expect(component.tareasPendientes).toBe(0);
    component.tareas.push({ id: 1, texto: 'Nueva', completada: false });
    expect(component.tareasPendientes).toBe(1);
  });

  // ESC-01: el contador aparece en la plantilla cuando hay al menos una tarea
  it('ESC-01: el contador aparece en la plantilla cuando hay al menos una tarea', () => {
    fixture.detectChanges();
    httpMock.match(req => req.method === 'GET').forEach(req => req.flush([]));
    component.tareas = [{ id: 1, texto: 'T1', completada: false }];
    fixture.detectChanges();
    expect((fixture.nativeElement as HTMLElement).textContent).toMatch(/\d+\/\d+ tareas/);
  });

  // ESC-02: el contador no aparece en la plantilla cuando no hay tareas
  it('ESC-02: el contador no aparece en la plantilla cuando no hay tareas', () => {
    fixture.detectChanges();
    httpMock.match(req => req.method === 'GET').forEach(req => req.flush([]));
    fixture.detectChanges();
    expect((fixture.nativeElement as HTMLElement).textContent).not.toMatch(/\d+\/\d+ tareas/);
  });

  // ESC-03: el texto del contador tiene el formato «N/M tareas»
  it('ESC-03: el texto del contador tiene el formato «N/M tareas»', () => {
    fixture.detectChanges();
    httpMock.match(req => req.method === 'GET').forEach(req => req.flush([]));
    component.tareas = [
      { id: 1, texto: 'T1', completada: false },
      { id: 2, texto: 'T2', completada: false },
      { id: 3, texto: 'T3', completada: true }
    ];
    fixture.detectChanges();
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('2/3 tareas');
  });
});

// Issue 11 · TAREA-01: getter hayCompletadas y método borrarCompletadas() en TareaListado.
// hayCompletadas indica si hay alguna tarea completada; borrarCompletadas() borra de golpe
// todas las completadas invocando borrarTarea() (DELETE /tareas/{id}, que quita cada tarea
// del array local al recibir 204).
describe('TareaListado · Issue 11 · TAREA-01 · hayCompletadas y borrarCompletadas()', () => {
  let fixture: ComponentFixture<TareaListado>;
  let component: TareaListado;
  let httpMock: HttpTestingController;

  beforeEach(() => {
    TestBed.configureTestingModule({
      imports: [TareaListado],
      providers: [
        provideHttpClient(),
        provideHttpClientTesting()
      ]
    });

    fixture = TestBed.createComponent(TareaListado);
    component = fixture.componentInstance;
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => {
    httpMock.verify();
  });

  // TAREA-01 (hayCompletadas): false cuando no hay ninguna tarea
  it('hayCompletadas es false cuando el array está vacío', () => {
    component.tareas = [];
    expect(component.hayCompletadas).toBe(false);
  });

  // TAREA-01 (hayCompletadas): false cuando hay tareas pero ninguna completada
  it('hayCompletadas es false cuando hay tareas pero ninguna está completada', () => {
    component.tareas = [
      { id: 1, texto: 'T1', completada: false },
      { id: 2, texto: 'T2', completada: false }
    ];
    expect(component.hayCompletadas).toBe(false);
  });

  // TAREA-01 (hayCompletadas): true cuando al menos una está completada
  it('hayCompletadas es true cuando al menos una tarea está completada', () => {
    component.tareas = [
      { id: 1, texto: 'T1', completada: false },
      { id: 2, texto: 'T2', completada: true },
      { id: 3, texto: 'T3', completada: false }
    ];
    expect(component.hayCompletadas).toBe(true);
  });

  // TAREA-01 (hayCompletadas): true cuando todas están completadas
  it('hayCompletadas es true cuando todas las tareas están completadas', () => {
    component.tareas = [
      { id: 1, texto: 'T1', completada: true },
      { id: 2, texto: 'T2', completada: true }
    ];
    expect(component.hayCompletadas).toBe(true);
  });

  // TAREA-01 (borrarCompletadas): emite un DELETE /tareas/{id} por cada completada
  // y, al recibir 204, deja en el array solo las pendientes
  it('borrarCompletadas() borra las completadas (DELETE por cada una) y conserva las pendientes', () => {
    component.tareas = [
      { id: 1, texto: 'Pendiente', completada: false },
      { id: 2, texto: 'Completada A', completada: true },
      { id: 3, texto: 'Pendiente 2', completada: false },
      { id: 4, texto: 'Completada B', completada: true }
    ];

    component.borrarCompletadas();

    const reqA = httpMock.expectOne('http://localhost:8080/tareas/2');
    expect(reqA.request.method).toBe('DELETE');
    const reqB = httpMock.expectOne('http://localhost:8080/tareas/4');
    expect(reqB.request.method).toBe('DELETE');
    reqA.flush(null, { status: 204, statusText: 'No Content' });
    reqB.flush(null, { status: 204, statusText: 'No Content' });

    // Issue 86 · TAREA-03: tras cada 204 la página vuelve a pedir el resumen (una petición por borrado).
    const resumenes = httpMock.match(r => r.method === 'GET' && r.url === 'http://localhost:8080/tareas/resumen');
    expect(resumenes.length).toBe(2);
    resumenes.forEach(r => r.flush({ total: 2, completadas: 0, pendientes: 2 }));

    expect(component.tareas.length).toBe(2);
    expect(component.tareas.map(t => t.id)).toEqual([1, 3]);
    expect(component.tareas.some(t => t.completada)).toBe(false);
  });

  // TAREA-01 (borrarCompletadas): sin completadas no emite ninguna petición ni cambia el array
  it('borrarCompletadas() no emite ninguna petición cuando no hay completadas', () => {
    component.tareas = [
      { id: 1, texto: 'T1', completada: false },
      { id: 2, texto: 'T2', completada: false }
    ];

    component.borrarCompletadas();

    httpMock.expectNone(() => true);
    expect(component.tareas.length).toBe(2);
    expect(component.tareas.map(t => t.id)).toEqual([1, 2]);
  });

  // TAREA-01 (borrarCompletadas): si todas están completadas, el array queda vacío tras los 204
  it('borrarCompletadas() vacía el array cuando todas las tareas están completadas', () => {
    component.tareas = [
      { id: 5, texto: 'T5', completada: true },
      { id: 6, texto: 'T6', completada: true }
    ];

    component.borrarCompletadas();

    const req5 = httpMock.expectOne('http://localhost:8080/tareas/5');
    expect(req5.request.method).toBe('DELETE');
    const req6 = httpMock.expectOne('http://localhost:8080/tareas/6');
    expect(req6.request.method).toBe('DELETE');
    req5.flush(null, { status: 204, statusText: 'No Content' });
    req6.flush(null, { status: 204, statusText: 'No Content' });

    // Issue 86 · TAREA-03: tras cada 204 la página vuelve a pedir el resumen (una petición por borrado).
    const resumenes = httpMock.match(r => r.method === 'GET' && r.url === 'http://localhost:8080/tareas/resumen');
    expect(resumenes.length).toBe(2);
    resumenes.forEach(r => r.flush({ total: 0, completadas: 0, pendientes: 0 }));

    expect(component.tareas.length).toBe(0);
  });
});

// Issue 11 · TAREA-02: botón «Borrar completadas» en tarea-listado.html.
// El botón aparece dentro del bloque @else (cuando hay tareas), se desactiva con
// [disabled]="!hayCompletadas" y al pulsarlo invoca borrarCompletadas(). Se prueba
// en caja negra: solo lo que se ve del DOM renderizado.
describe('TareaListado · Issue 11 · TAREA-02 · botón «Borrar completadas»', () => {
  let fixture: ComponentFixture<TareaListado>;
  let component: TareaListado;
  let httpMock: HttpTestingController;

  beforeEach(() => {
    TestBed.configureTestingModule({
      imports: [TareaListado],
      providers: [
        provideHttpClient(),
        provideHttpClientTesting()
      ]
    });

    fixture = TestBed.createComponent(TareaListado);
    component = fixture.componentInstance;
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => {
    httpMock.verify();
  });

  // Localiza el botón por su texto, sin depender de su posición en la plantilla.
  function botonBorrarCompletadas(): HTMLButtonElement | undefined {
    const botones = Array.from(
      (fixture.nativeElement as HTMLElement).querySelectorAll('button')
    ) as HTMLButtonElement[];
    return botones.find(b => b.textContent?.trim() === 'Borrar completadas');
  }

  // Arranca el componente, responde al GET inicial de tareas y fija la lista dada.
  function iniciarCon(tareas: Tarea[]): void {
    fixture.detectChanges();
    httpMock.match(req => req.method === 'GET').forEach(req => req.flush([]));
    component.tareas = tareas;
    fixture.detectChanges();
  }

  // TAREA-02: el botón se renderiza cuando hay tareas
  it('el botón «Borrar completadas» se renderiza cuando hay tareas', () => {
    iniciarCon([{ id: 1, texto: 'T1', completada: false }]);
    expect(botonBorrarCompletadas()).toBeTruthy();
  });

  // TAREA-02: desactivado cuando hay tareas pero ninguna está completada
  it('el botón está desactivado cuando ninguna tarea está completada', () => {
    iniciarCon([
      { id: 1, texto: 'T1', completada: false },
      { id: 2, texto: 'T2', completada: false }
    ]);
    const boton = botonBorrarCompletadas();
    expect(boton).toBeTruthy();
    expect(boton!.disabled).toBe(true);
  });

  // TAREA-02: se activa cuando al menos una tarea está completada
  it('el botón se activa cuando al menos una tarea está completada', () => {
    iniciarCon([
      { id: 1, texto: 'T1', completada: false },
      { id: 2, texto: 'T2', completada: true }
    ]);
    const boton = botonBorrarCompletadas();
    expect(boton).toBeTruthy();
    expect(boton!.disabled).toBe(false);
  });

  // TAREA-02: al pulsarlo (con el botón activo) invoca borrarCompletadas() una vez
  it('al pulsar el botón se invoca borrarCompletadas()', () => {
    const espia = spyOn(component, 'borrarCompletadas');
    iniciarCon([{ id: 1, texto: 'T1', completada: true }]);
    const boton = botonBorrarCompletadas();
    expect(boton).toBeTruthy();
    expect(boton!.disabled).toBe(false);
    boton!.click();
    expect(espia).toHaveBeenCalledTimes(1);
  });
});

// Issue 14 · TAREA-01: <h1> como primer elemento de tarea-listado.html (su texto, desde el issue 88, en el bloque «Issue 88»),
// encima de <p>{{ estadoServidor }}</p>. Se prueba en caja negra: solo el DOM renderizado.
describe('TareaListado · Issue 14 · TAREA-01 · <h1> como primer elemento', () => {
  let fixture: ComponentFixture<TareaListado>;
  let httpMock: HttpTestingController;

  beforeEach(() => {
    TestBed.configureTestingModule({
      imports: [TareaListado],
      providers: [
        provideHttpClient(),
        provideHttpClientTesting()
      ]
    });

    fixture = TestBed.createComponent(TareaListado);
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => {
    httpMock.verify();
  });

  // Arranca el componente y responde con [] a los GET iniciales, para que el DOM quede estable.
  function iniciar(): HTMLElement {
    fixture.detectChanges();
    httpMock.match(req => req.method === 'GET').forEach(req => req.flush([]));
    fixture.detectChanges();
    return fixture.nativeElement as HTMLElement;
  }

  // TAREA-01: el primer elemento de la plantilla es un <h1>
  it('el primer elemento de la plantilla es un <h1>', () => {
    const raiz = iniciar();
    const primero = raiz.firstElementChild;
    expect(primero).not.toBeNull();
    expect(primero!.tagName).toBe('H1');
  });

  // El caso «el <h1> tiene el texto exacto «Lista de tareas»» se quitó en el issue 88,
  // que cambia el texto del <h1> a «Mi lista de tareas» (ver el bloque «Issue 88 · TAREA-01»).

  // TAREA-01: solo hay un <h1> en la plantilla
  it('hay exactamente un <h1> en la plantilla', () => {
    const raiz = iniciar();
    expect(raiz.querySelectorAll('h1').length).toBe(1);
  });

  // TAREA-01: el <h1> va encima del estado del servidor (el <p> es el elemento siguiente)
  it('el elemento que sigue al <h1> es el <p> del estado del servidor', () => {
    const raiz = iniciar();
    const h1 = raiz.firstElementChild;
    expect(h1).not.toBeNull();
    const siguiente = h1!.nextElementSibling;
    expect(siguiente).not.toBeNull();
    expect(siguiente!.tagName).toBe('P');
  });
});

// Issue 88 · TAREA-01: el <h1> de la página de la lista dice exactamente «Mi lista de tareas»,
// sigue siendo el primer elemento de la plantilla y el único <h1>.
// Se prueba en caja negra: solo el DOM renderizado.
describe('TareaListado · Issue 88 · TAREA-01 · <h1> «Mi lista de tareas»', () => {
  let fixture: ComponentFixture<TareaListado>;
  let httpMock: HttpTestingController;

  beforeEach(() => {
    TestBed.configureTestingModule({
      imports: [TareaListado],
      providers: [
        provideHttpClient(),
        provideHttpClientTesting()
      ]
    });

    fixture = TestBed.createComponent(TareaListado);
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => {
    httpMock.verify();
  });

  // Arranca el componente y responde con [] a los GET iniciales, para que el DOM quede estable.
  function iniciar(): HTMLElement {
    fixture.detectChanges();
    httpMock.match(req => req.method === 'GET').forEach(req => req.flush([]));
    fixture.detectChanges();
    return fixture.nativeElement as HTMLElement;
  }

  // Los casos «el <h1> tiene el texto exacto «Mi lista de tareas»» y «el primer elemento de la
  // plantilla es el <h1> «Mi lista de tareas»» se quitaron en el issue 89, que cambia el texto del
  // <h1> a «Mi lista de tareas (Pruebas)» (ver el bloque «Issue 89 · TAREA-01»).

  // TAREA-01: el <h1> ya no dice «Lista de tareas» (el texto anterior)
  it('el <h1> no tiene el texto anterior «Lista de tareas»', () => {
    const raiz = iniciar();
    const h1 = raiz.querySelector('h1');
    expect(h1).not.toBeNull();
    expect(h1!.textContent?.trim()).not.toBe('Lista de tareas');
  });

  // TAREA-01: sigue habiendo un solo <h1>
  it('hay exactamente un <h1> en la plantilla', () => {
    const raiz = iniciar();
    expect(raiz.querySelectorAll('h1').length).toBe(1);
  });
});

// Issue 89 · TAREA-01: el <h1> de la página de la lista dice exactamente «Mi lista de tareas (Pruebas)»,
// ya no «Mi lista de tareas», y sigue siendo el primer elemento de la plantilla y el único <h1>.
// Se prueba en caja negra: solo el DOM renderizado.
describe('TareaListado · Issue 89 · TAREA-01 · <h1> «Mi lista de tareas (Pruebas)»', () => {
  let fixture: ComponentFixture<TareaListado>;
  let httpMock: HttpTestingController;

  beforeEach(() => {
    TestBed.configureTestingModule({
      imports: [TareaListado],
      providers: [
        provideHttpClient(),
        provideHttpClientTesting()
      ]
    });

    fixture = TestBed.createComponent(TareaListado);
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => {
    httpMock.verify();
  });

  // Arranca el componente y responde con [] a los GET iniciales, para que el DOM quede estable.
  function iniciar(): HTMLElement {
    fixture.detectChanges();
    httpMock.match(req => req.method === 'GET').forEach(req => req.flush([]));
    fixture.detectChanges();
    return fixture.nativeElement as HTMLElement;
  }

  // TAREA-01: el <h1> tiene el texto exacto «Mi lista de tareas (Pruebas)»
  it('el <h1> tiene el texto exacto «Mi lista de tareas (Pruebas)»', () => {
    const raiz = iniciar();
    const h1 = raiz.querySelector('h1');
    expect(h1).not.toBeNull();
    expect(h1!.textContent?.trim()).toBe('Mi lista de tareas (Pruebas)');
  });

  // TAREA-01: el <h1> ya no dice «Mi lista de tareas» (el texto anterior)
  it('el <h1> no tiene el texto anterior «Mi lista de tareas»', () => {
    const raiz = iniciar();
    const h1 = raiz.querySelector('h1');
    expect(h1).not.toBeNull();
    expect(h1!.textContent?.trim()).not.toBe('Mi lista de tareas');
  });

  // TAREA-01: el <h1> «Mi lista de tareas (Pruebas)» sigue siendo el primer elemento de la plantilla
  it('el primer elemento de la plantilla es el <h1> «Mi lista de tareas (Pruebas)»', () => {
    const raiz = iniciar();
    const primero = raiz.firstElementChild;
    expect(primero).not.toBeNull();
    expect(primero!.tagName).toBe('H1');
    expect(primero!.textContent?.trim()).toBe('Mi lista de tareas (Pruebas)');
  });

  // TAREA-01: sigue habiendo un solo <h1>
  it('hay exactamente un <h1> en la plantilla', () => {
    const raiz = iniciar();
    expect(raiz.querySelectorAll('h1').length).toBe(1);
  });
});

// Issue 15 · TAREA-01: placeholder «Escribe una tarea nueva» en el campo de la tarea nueva
// (el <input [(ngModel)]="textoNuevaTarea" />, el único <input> que no es checkbox).
// Se prueba en caja negra: solo el DOM renderizado.
describe('TareaListado · Issue 15 · TAREA-01 · placeholder del campo de tarea nueva', () => {
  let fixture: ComponentFixture<TareaListado>;
  let httpMock: HttpTestingController;

  beforeEach(() => {
    TestBed.configureTestingModule({
      imports: [TareaListado],
      providers: [
        provideHttpClient(),
        provideHttpClientTesting()
      ]
    });

    fixture = TestBed.createComponent(TareaListado);
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => {
    httpMock.verify();
  });

  // Arranca el componente y responde con [] a los GET iniciales, para que el DOM quede estable.
  function iniciar(): HTMLElement {
    fixture.detectChanges();
    httpMock.match(req => req.method === 'GET').forEach(req => req.flush([]));
    fixture.detectChanges();
    return fixture.nativeElement as HTMLElement;
  }

  // Los <input> de la plantilla que no son checkbox: el de la tarea nueva.
  function inputsDeTexto(raiz: HTMLElement): HTMLInputElement[] {
    return (Array.from(raiz.querySelectorAll('input')) as HTMLInputElement[])
      .filter(input => input.type !== 'checkbox');
  }

  // TAREA-01: hay exactamente un <input> que no es checkbox (el de la tarea nueva)
  it('hay exactamente un <input> que no es checkbox', () => {
    const raiz = iniciar();
    expect(inputsDeTexto(raiz).length).toBe(1);
  });

  // TAREA-01: ese <input> lleva el atributo placeholder con el texto exacto «Escribe una tarea nueva»
  it('el <input> de la tarea nueva lleva placeholder="Escribe una tarea nueva"', () => {
    const raiz = iniciar();
    const campo = inputsDeTexto(raiz)[0];
    expect(campo).toBeDefined();
    expect(campo.hasAttribute('placeholder')).toBe(true);
    expect(campo.getAttribute('placeholder')).toBe('Escribe una tarea nueva');
  });

  // TAREA-01: el placeholder sigue ahí con tareas en la lista (los checkbox no son el campo de este issue)
  it('con tareas en la lista, el único <input> no checkbox sigue llevando el placeholder', () => {
    const raiz = iniciar();
    const component = fixture.componentInstance;
    component.tareas = [
      { id: 1, texto: 'T1', completada: false },
      { id: 2, texto: 'T2', completada: true }
    ];
    fixture.detectChanges();

    const campos = inputsDeTexto(raiz);
    expect(campos.length).toBe(1);
    expect(campos[0].getAttribute('placeholder')).toBe('Escribe una tarea nueva');
    expect(raiz.querySelectorAll('input[type="checkbox"]').length).toBe(2);
  });
});

describe('TareaListado · Issue 15 · TAREA-02 · aria-label del campo de tarea nueva', () => {
  let fixture: ComponentFixture<TareaListado>;
  let httpMock: HttpTestingController;

  beforeEach(() => {
    TestBed.configureTestingModule({
      imports: [TareaListado],
      providers: [
        provideHttpClient(),
        provideHttpClientTesting()
      ]
    });

    fixture = TestBed.createComponent(TareaListado);
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => {
    httpMock.verify();
  });

  // Arranca el componente y responde con [] a los GET iniciales, para que el DOM quede estable.
  function iniciar(): HTMLElement {
    fixture.detectChanges();
    httpMock.match(req => req.method === 'GET').forEach(req => req.flush([]));
    fixture.detectChanges();
    return fixture.nativeElement as HTMLElement;
  }

  // Los <input> de la plantilla que no son checkbox: el de la tarea nueva.
  function inputsDeTexto(raiz: HTMLElement): HTMLInputElement[] {
    return (Array.from(raiz.querySelectorAll('input')) as HTMLInputElement[])
      .filter(input => input.type !== 'checkbox');
  }

  // TAREA-02: el <input> de la tarea nueva (el que no es checkbox) lleva aria-label con el texto exacto «Escribe una tarea nueva»
  it('el <input> de la tarea nueva lleva aria-label="Escribe una tarea nueva"', () => {
    const raiz = iniciar();
    const campos = inputsDeTexto(raiz);
    expect(campos.length).toBe(1);
    const campo = campos[0];
    expect(campo.hasAttribute('aria-label')).toBe(true);
    expect(campo.getAttribute('aria-label')).toBe('Escribe una tarea nueva');
  });

  // TAREA-02: el aria-label lleva el mismo texto que el placeholder
  it('el aria-label del <input> de la tarea nueva coincide con su placeholder', () => {
    const raiz = iniciar();
    const campo = inputsDeTexto(raiz)[0];
    expect(campo).toBeDefined();
    expect(campo.getAttribute('aria-label')).toBe(campo.getAttribute('placeholder'));
    expect(campo.getAttribute('aria-label')).toBe('Escribe una tarea nueva');
  });

  // TAREA-02: con tareas en la lista, los checkbox no llevan aria-label con ese texto; solo el campo de la tarea nueva
  it('con tareas en la lista, los checkbox no llevan aria-label="Escribe una tarea nueva"', () => {
    const raiz = iniciar();
    const component = fixture.componentInstance;
    component.tareas = [
      { id: 1, texto: 'T1', completada: false },
      { id: 2, texto: 'T2', completada: true }
    ];
    fixture.detectChanges();

    const checkboxes = Array.from(raiz.querySelectorAll('input[type="checkbox"]')) as HTMLInputElement[];
    expect(checkboxes.length).toBe(2);
    checkboxes.forEach(checkbox => {
      expect(checkbox.getAttribute('aria-label')).not.toBe('Escribe una tarea nueva');
    });

    const conAriaLabel = Array.from(raiz.querySelectorAll('input[aria-label="Escribe una tarea nueva"]')) as HTMLInputElement[];
    expect(conAriaLabel.length).toBe(1);
    expect(conAriaLabel[0].type).not.toBe('checkbox');
  });
});

describe('TareaListado · Issue 16 · TAREA-01 · «N pendientes» debajo de la lista', () => {
  let fixture: ComponentFixture<TareaListado>;
  let component: TareaListado;
  let httpMock: HttpTestingController;

  beforeEach(() => {
    TestBed.configureTestingModule({
      imports: [TareaListado],
      providers: [
        provideHttpClient(),
        provideHttpClientTesting()
      ]
    });

    fixture = TestBed.createComponent(TareaListado);
    component = fixture.componentInstance;
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => {
    httpMock.verify();
  });

  // Arranca el componente y responde con [] a los GET iniciales, para que el DOM quede estable.
  function iniciar(): HTMLElement {
    fixture.detectChanges();
    httpMock.match(req => req.method === 'GET').forEach(req => req.flush([]));
    fixture.detectChanges();
    return fixture.nativeElement as HTMLElement;
  }

  // Los <p> cuyo texto es exactamente «N pendientes».
  function parrafosPendientes(raiz: HTMLElement): HTMLParagraphElement[] {
    return (Array.from(raiz.querySelectorAll('p')) as HTMLParagraphElement[])
      .filter(p => /^\d+ pendientes$/.test((p.textContent ?? '').trim()));
  }

  // TAREA-01: con 2 tareas pendientes (y 1 completada) se ve «2 pendientes»
  it('con 2 tareas pendientes y 1 completada se ve el texto «2 pendientes»', () => {
    const raiz = iniciar();
    component.tareas = [
      { id: 1, texto: 'T1', completada: false },
      { id: 2, texto: 'T2', completada: false },
      { id: 3, texto: 'T3', completada: true }
    ];
    fixture.detectChanges();

    const parrafos = parrafosPendientes(raiz);
    expect(parrafos.length).toBe(1);
    expect(parrafos[0].textContent?.trim()).toBe('2 pendientes');
  });

  // TAREA-01: el texto «N pendientes» va justo después de la lista (<ul>)
  it('el <p> «2 pendientes» es el elemento que sigue al <ul> de la lista', () => {
    const raiz = iniciar();
    component.tareas = [
      { id: 1, texto: 'T1', completada: false },
      { id: 2, texto: 'T2', completada: false }
    ];
    fixture.detectChanges();

    const listas = raiz.querySelectorAll('ul');
    expect(listas.length).toBe(1);
    const siguiente = listas[0].nextElementSibling;
    expect(siguiente).not.toBeNull();
    expect(siguiente!.tagName).toBe('P');
    expect(siguiente!.textContent?.trim()).toBe('2 pendientes');
  });

  // TAREA-01: al marcar el checkbox de una tarea y responder el servidor 200, pasa a «1 pendientes»
  it('al marcar el checkbox de una tarea y responder el servidor 200, el texto pasa a «1 pendientes»', () => {
    const raiz = iniciar();
    component.tareas = [
      { id: 1, texto: 'T1', completada: false },
      { id: 2, texto: 'T2', completada: false }
    ];
    fixture.detectChanges();
    expect(parrafosPendientes(raiz)[0].textContent?.trim()).toBe('2 pendientes');

    const checkboxes = Array.from(raiz.querySelectorAll('input[type="checkbox"]')) as HTMLInputElement[];
    expect(checkboxes.length).toBe(2);
    checkboxes[0].click();
    fixture.detectChanges();

    // El servidor responde 200 con la tarea ya completada a la petición que no es GET.
    const peticiones = httpMock.match(req => req.method !== 'GET');
    expect(peticiones.length).toBe(1);
    peticiones[0].flush({ id: 1, texto: 'T1', completada: true }, { status: 200, statusText: 'OK' });

    // Issue 86 · TAREA-03: tras el 200 la página vuelve a pedir el resumen.
    const resumen = httpMock.expectOne(r => r.method === 'GET' && r.url === 'http://localhost:8080/tareas/resumen');
    resumen.flush({ total: 2, completadas: 1, pendientes: 1 });
    fixture.detectChanges();

    const parrafos = parrafosPendientes(raiz);
    expect(parrafos.length).toBe(1);
    expect(parrafos[0].textContent?.trim()).toBe('1 pendientes');
  });

  // TAREA-01: sin tareas no aparece ningún «pendientes»
  it('sin tareas no aparece ningún texto «pendientes»', () => {
    const raiz = iniciar();
    expect(component.tareas.length).toBe(0);

    expect(parrafosPendientes(raiz).length).toBe(0);
    expect(raiz.textContent ?? '').not.toContain('pendientes');
  });
});
