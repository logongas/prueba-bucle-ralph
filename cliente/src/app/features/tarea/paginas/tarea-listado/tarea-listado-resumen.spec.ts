import { TestBed, ComponentFixture } from '@angular/core/testing';
import { HttpTestingController, TestRequest, provideHttpClientTesting } from '@angular/common/http/testing';
import { provideHttpClient } from '@angular/common/http';

import { TareaListado } from './tarea-listado';
import { Tarea } from '../../../../api/tareas/tarea.model';
import { ResumenTareas } from '../../../../api/tareas/resumen-tareas.model';

// Issue 86 · TAREA-03: «Llevas N completadas» en la página de la lista (ESC-04..07 de spec.md).
describe('TareaListado · Issue 86 · TAREA-03 · «Llevas N completadas»', () => {
  const URL_HEALTH = 'http://localhost:8080/health';
  const URL_TAREAS = 'http://localhost:8080/tareas';
  const URL_RESUMEN = 'http://localhost:8080/tareas/resumen';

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

  // Peticiones GET al resumen que están abiertas.
  function peticionesResumen(): TestRequest[] {
    return httpMock.match(req => req.method === 'GET' && req.url === URL_RESUMEN);
  }

  function responderResumen(resumen: ResumenTareas): void {
    const reqs = peticionesResumen();
    expect(reqs.length).withContext('peticiones GET /tareas/resumen abiertas').toBe(1);
    reqs[0].flush(resumen);
  }

  function fallarResumen(): void {
    const reqs = peticionesResumen();
    expect(reqs.length).withContext('peticiones GET /tareas/resumen abiertas').toBe(1);
    reqs[0].flush({ detail: 'fallo' }, { status: 500, statusText: 'Server Error' });
  }

  // Arranca la página: responde a /health y a GET /tareas con `tareas`, y al resumen con `resumen`
  // (o con un 500 si `resumen` es null).
  function iniciar(tareas: Tarea[], resumen: ResumenTareas | null): HTMLElement {
    fixture.detectChanges();
    httpMock.match(req => req.url === URL_HEALTH).forEach(req => req.flush('UP'));
    const listar = httpMock.match(req => req.method === 'GET' && req.url === URL_TAREAS);
    expect(listar.length).withContext('peticiones GET /tareas abiertas').toBe(1);
    listar[0].flush(tareas);
    if (resumen === null) {
      fallarResumen();
    } else {
      responderResumen(resumen);
    }
    fixture.detectChanges();
    return fixture.nativeElement as HTMLElement;
  }

  // Los <p> cuyo texto acaba en «completadas» (el texto del resumen, sea cual sea N).
  function parrafosCompletadas(raiz: HTMLElement): HTMLParagraphElement[] {
    return (Array.from(raiz.querySelectorAll('p')) as HTMLParagraphElement[])
      .filter(p => /completadas$/.test((p.textContent ?? '').trim()));
  }

  function textoCompletadas(raiz: HTMLElement): string | null {
    const parrafos = parrafosCompletadas(raiz);
    expect(parrafos.length).withContext('<p> con «… completadas»').toBeLessThanOrEqual(1);
    return parrafos.length === 1 ? (parrafos[0].textContent ?? '').trim() : null;
  }

  // Una lista nueva en cada llamada: el componente cambia el array y sus tareas.
  function tresUnaCompletada(): Tarea[] {
    return [
      { id: 1, texto: 'T1', completada: false },
      { id: 2, texto: 'T2', completada: true },
      { id: 3, texto: 'T3', completada: false }
    ];
  }

  // ---------- ESC-04 ----------

  it('ESC-04: al iniciar, la página pide GET http://localhost:8080/tareas/resumen', () => {
    fixture.detectChanges();
    httpMock.match(req => req.url === URL_HEALTH).forEach(req => req.flush('UP'));
    httpMock.match(req => req.method === 'GET' && req.url === URL_TAREAS).forEach(req => req.flush([]));

    const reqs = httpMock.match(req => req.url === URL_RESUMEN);
    expect(reqs.length).toBe(1);
    expect(reqs[0].request.method).toBe('GET');
    expect(reqs[0].request.body).toBeNull();
    reqs[0].flush({ total: 0, completadas: 0, pendientes: 0 });
  });

  it('ESC-04: con 3 tareas y 1 completada se ve exactamente «Llevas 1 completadas»', () => {
    const raiz = iniciar(tresUnaCompletada(), { total: 3, completadas: 1, pendientes: 2 });

    expect(textoCompletadas(raiz)).toBe('Llevas 1 completadas');
  });

  it('ESC-04: con 0 completadas también se muestra «Llevas 0 completadas»', () => {
    const raiz = iniciar(
      [{ id: 1, texto: 'T1', completada: false }],
      { total: 1, completadas: 0, pendientes: 1 }
    );

    expect(textoCompletadas(raiz)).toBe('Llevas 0 completadas');
  });

  it('ESC-04: el número sale del campo completadas del resumen, no del array de tareas', () => {
    // El array tiene 1 completada; el resumen del servidor dice 7.
    const raiz = iniciar(tresUnaCompletada(), { total: 9, completadas: 7, pendientes: 2 });

    expect(textoCompletadas(raiz)).toBe('Llevas 7 completadas');
    expect(component.completadas).toBe(7);
  });

  it('ESC-04: «Llevas N completadas» va debajo de la lista, justo después de «N pendientes»', () => {
    const raiz = iniciar(tresUnaCompletada(), { total: 3, completadas: 1, pendientes: 2 });

    const parrafo = parrafosCompletadas(raiz)[0];
    expect(parrafo).toBeDefined();
    const anterior = parrafo.previousElementSibling;
    expect(anterior?.tagName).toBe('P');
    expect((anterior?.textContent ?? '').trim()).toBe('2 pendientes');

    const lista = raiz.querySelector('ul');
    expect(lista).not.toBeNull();
    // La lista va antes que el texto en el documento.
    expect(lista!.compareDocumentPosition(parrafo) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
  });

  // ---------- ESC-05 ----------

  it('ESC-05: sin tareas («No hay tareas») no se muestra el número de completadas', () => {
    const raiz = iniciar([], { total: 0, completadas: 0, pendientes: 0 });

    expect(raiz.textContent).toContain('No hay tareas');
    expect(parrafosCompletadas(raiz).length).toBe(0);
    expect(raiz.textContent).not.toContain('Llevas');
  });

  it('ESC-05: al borrar la última tarea deja de verse el número', () => {
    const raiz = iniciar(
      [{ id: 1, texto: 'T1', completada: true }],
      { total: 1, completadas: 1, pendientes: 0 }
    );
    expect(textoCompletadas(raiz)).toBe('Llevas 1 completadas');

    component.borrarTarea(component.tareas[0]);
    httpMock.expectOne(r => r.method === 'DELETE' && r.url === `${URL_TAREAS}/1`)
      .flush(null, { status: 204, statusText: 'No Content' });
    responderResumen({ total: 0, completadas: 0, pendientes: 0 });
    fixture.detectChanges();

    expect(raiz.textContent).toContain('No hay tareas');
    expect(raiz.textContent).not.toContain('Llevas');
  });

  // ---------- ESC-06 ----------

  it('ESC-06: al completar una tarea (200) vuelve a pedir el resumen y muestra el número nuevo', () => {
    const tareas: Tarea[] = [
      { id: 1, texto: 'T1', completada: true },
      { id: 2, texto: 'T2', completada: true },
      { id: 3, texto: 'T3', completada: false }
    ];
    const raiz = iniciar(tareas, { total: 3, completadas: 2, pendientes: 1 });
    expect(textoCompletadas(raiz)).toBe('Llevas 2 completadas');

    const event = { target: { checked: true } } as unknown as Event;
    component.cambiarCompletada(component.tareas[2], event);
    const patch = httpMock.expectOne(r => r.method === 'PATCH' && r.url === `${URL_TAREAS}/3`);
    patch.flush({ id: 3, texto: 'T3', completada: true }, { status: 200, statusText: 'OK' });

    responderResumen({ total: 3, completadas: 3, pendientes: 0 });
    fixture.detectChanges();

    expect(textoCompletadas(raiz)).toBe('Llevas 3 completadas');
  });

  it('ESC-06: al descompletar una tarea (200) vuelve a pedir el resumen y muestra el número nuevo', () => {
    const raiz = iniciar(tresUnaCompletada(), { total: 3, completadas: 1, pendientes: 2 });

    const event = { target: { checked: false } } as unknown as Event;
    component.cambiarCompletada(component.tareas[1], event);
    const patch = httpMock.expectOne(r => r.method === 'PATCH' && r.url === `${URL_TAREAS}/2`);
    patch.flush({ id: 2, texto: 'T2', completada: false }, { status: 200, statusText: 'OK' });

    responderResumen({ total: 3, completadas: 0, pendientes: 3 });
    fixture.detectChanges();

    expect(textoCompletadas(raiz)).toBe('Llevas 0 completadas');
  });

  it('ESC-06: al añadir una tarea (201) vuelve a pedir el resumen; el número no cambia', () => {
    const raiz = iniciar(tresUnaCompletada(), { total: 3, completadas: 1, pendientes: 2 });

    component.textoNuevaTarea = 'T4';
    component.anadirTarea();
    const post = httpMock.expectOne(r => r.method === 'POST' && r.url === URL_TAREAS);
    post.flush({ id: 4, texto: 'T4', completada: false }, { status: 201, statusText: 'Created' });

    responderResumen({ total: 4, completadas: 1, pendientes: 3 });
    fixture.detectChanges();

    expect(textoCompletadas(raiz)).toBe('Llevas 1 completadas');
  });

  it('ESC-06: al borrar una tarea completada (204) vuelve a pedir el resumen y muestra el número nuevo', () => {
    const tareas: Tarea[] = [
      { id: 1, texto: 'T1', completada: true },
      { id: 2, texto: 'T2', completada: true },
      { id: 3, texto: 'T3', completada: true },
      { id: 4, texto: 'T4', completada: false }
    ];
    const raiz = iniciar(tareas, { total: 4, completadas: 3, pendientes: 1 });

    component.borrarTarea(component.tareas[0]);
    httpMock.expectOne(r => r.method === 'DELETE' && r.url === `${URL_TAREAS}/1`)
      .flush(null, { status: 204, statusText: 'No Content' });

    responderResumen({ total: 3, completadas: 2, pendientes: 1 });
    fixture.detectChanges();

    expect(textoCompletadas(raiz)).toBe('Llevas 2 completadas');
  });

  it('ESC-06: con «Borrar completadas» se pide el resumen tras cada borrado (204) y se ve el último', () => {
    const tareas: Tarea[] = [
      { id: 1, texto: 'T1', completada: true },
      { id: 2, texto: 'T2', completada: false },
      { id: 3, texto: 'T3', completada: true }
    ];
    const raiz = iniciar(tareas, { total: 3, completadas: 2, pendientes: 1 });

    component.borrarCompletadas();
    const deletes = httpMock.match(r => r.method === 'DELETE');
    expect(deletes.map(r => r.request.url).sort()).toEqual([`${URL_TAREAS}/1`, `${URL_TAREAS}/3`]);
    deletes.forEach(r => r.flush(null, { status: 204, statusText: 'No Content' }));

    const reqs = peticionesResumen();
    expect(reqs.length).toBe(2);
    reqs[0].flush({ total: 2, completadas: 1, pendientes: 1 });
    reqs[1].flush({ total: 1, completadas: 0, pendientes: 1 });
    fixture.detectChanges();

    expect(textoCompletadas(raiz)).toBe('Llevas 0 completadas');
  });

  it('ESC-06: si el cambio falla (500), no se vuelve a pedir el resumen y el número no cambia', () => {
    const raiz = iniciar(tresUnaCompletada(), { total: 3, completadas: 1, pendientes: 2 });

    const event = { target: { checked: true } } as unknown as Event;
    component.cambiarCompletada(component.tareas[0], event);
    httpMock.expectOne(r => r.method === 'PATCH' && r.url === `${URL_TAREAS}/1`)
      .flush({ detail: 'fallo' }, { status: 500, statusText: 'Server Error' });
    fixture.detectChanges();

    expect(peticionesResumen().length).toBe(0);
    expect(textoCompletadas(raiz)).toBe('Llevas 1 completadas');
  });

  // ---------- ESC-07 ----------

  it('ESC-07: si el resumen falla al iniciar, no se muestra el número ni ningún mensaje de error', () => {
    const raiz = iniciar(tresUnaCompletada(), null);

    expect(parrafosCompletadas(raiz).length).toBe(0);
    expect(raiz.textContent).not.toContain('Llevas');
    expect(raiz.textContent).not.toContain('fallo');
    expect(component.mensajeError).toBe('');
    expect(component.completadas).toBeNull();
    // El resto de la página sigue: la lista y «N pendientes».
    expect(raiz.querySelectorAll('li').length).toBe(3);
    expect(raiz.textContent).toContain('2 pendientes');
  });

  it('ESC-07: si el resumen falla tras un cambio, se queda el último número recibido y no hay mensaje', () => {
    const raiz = iniciar(tresUnaCompletada(), { total: 3, completadas: 1, pendientes: 2 });

    const event = { target: { checked: true } } as unknown as Event;
    component.cambiarCompletada(component.tareas[0], event);
    httpMock.expectOne(r => r.method === 'PATCH' && r.url === `${URL_TAREAS}/1`)
      .flush({ id: 1, texto: 'T1', completada: true }, { status: 200, statusText: 'OK' });
    fallarResumen();
    fixture.detectChanges();

    expect(textoCompletadas(raiz)).toBe('Llevas 1 completadas');
    expect(component.mensajeError).toBe('');
    expect(raiz.textContent).not.toContain('fallo');
    // El cambio de la tarea sí se ve: queda 1 pendiente.
    expect(raiz.textContent).toContain('1 pendientes');
  });
});
