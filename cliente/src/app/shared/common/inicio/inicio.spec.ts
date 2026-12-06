import { TestBed, ComponentFixture } from '@angular/core/testing';
import { provideRouter } from '@angular/router';

import { Inicio } from './inicio';

// Issue 23 · TAREA-01: la página de inicio tiene un título <h1> rojo
// «Aplicación educativa de lista de tareas» y, después, el enlace «Lista de tareas» a /tareas.
// Issue 31 · TAREA-01: entre los dos, un <p> gris con el texto «Prueba 20261206-075140».
// Issue 44 · TAREA-01: después de ese <p>, otro <p> gris «Prueba 20261206-092653».
// Issue 45 · TAREA-01: después de ese <p>, otro <p> gris «Prueba 20261206-095320».
// Issue 46 · TAREA-01: después de ese <p>, otro <p> gris «Prueba 20261206-102824».
// Issue 62 · TAREA-01: después de ese <p>, otro <p> gris «Prueba 20261206-120856».
// Issue 63 · TAREA-01: después de ese <p>, otro <p> gris «Red 20261206-122813».
// Issue 64 · TAREA-01: después de ese <p>, otro <p> gris «Conflicto 20261206-124936».
// Issue 78 · TAREA-01: después de ese <p>, otro <p> gris «Prueba 20261206-135557».
// Issue 79 · TAREA-01: después de ese <p>, otro <p> gris «Prueba I 20261206-141051».
// Issue 80 · TAREA-01: después de ese <p> y antes del enlace, otro <p> gris «Prueba J 20261206-143605».
describe('Inicio · página de inicio: título rojo (issue 23) y subtítulos grises (issues 31, 44, 45, 46, 62, 63, 64, 78, 79 y 80)', () => {
  let fixture: ComponentFixture<Inicio>;
  let host: HTMLElement;

  beforeEach(() => {
    TestBed.configureTestingModule({
      imports: [Inicio],
      providers: [provideRouter([])]
    });

    fixture = TestBed.createComponent(Inicio);
    fixture.detectChanges();
    host = fixture.nativeElement as HTMLElement;
  });

  it('TAREA-01: tiene un título <h1> con el texto exacto «Aplicación educativa de lista de tareas»', () => {
    const titulos = host.querySelectorAll('h1');
    expect(titulos.length).toBe(1);
    expect(titulos[0].textContent?.trim()).toBe('Aplicación educativa de lista de tareas');
  });

  it('TAREA-01: el título va antes del enlace', () => {
    const titulo = host.querySelector('h1') as HTMLElement;
    const enlace = host.querySelector('a') as HTMLAnchorElement;
    expect(titulo).not.toBeNull();
    expect(enlace).not.toBeNull();
    expect(titulo.compareDocumentPosition(enlace) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
  });

  it('TAREA-01: el color calculado del título es rojo, rgb(255, 0, 0)', () => {
    const titulo = host.querySelector('h1') as HTMLElement;
    expect(titulo).not.toBeNull();
    expect(getComputedStyle(titulo).color).toBe('rgb(255, 0, 0)');
  });

  it('TAREA-01: el enlace sigue teniendo el texto exacto «Lista de tareas»', () => {
    const enlace = host.querySelector('a') as HTMLAnchorElement;
    expect(enlace).not.toBeNull();
    expect(enlace.textContent?.trim()).toBe('Lista de tareas');
  });

  it('TAREA-01: el enlace sigue apuntando a /tareas', () => {
    const enlace = host.querySelector('a') as HTMLAnchorElement;
    expect(enlace).not.toBeNull();
    expect(enlace.getAttribute('href')).toBe('/tareas');
  });

  // Issue 80 · TAREA-01: con el décimo subtítulo, los únicos elementos son H1, diez P y A, en ese orden
  // (sustituye al caso del issue 79 de H1, nueve P y A).
  it('Issue 80 · TAREA-01: los únicos elementos son el título, los diez subtítulos y el enlace, en ese orden', () => {
    const elementos = Array.from(host.querySelectorAll('*')).map((e) => e.tagName);
    expect(elementos).toEqual(['H1', 'P', 'P', 'P', 'P', 'P', 'P', 'P', 'P', 'P', 'P', 'A']);
  });

  // Issue 80 · TAREA-01: hay exactamente diez <p>, en este orden (sustituye al caso del issue 79 de nueve <p>).
  it('Issue 80 · TAREA-01: hay exactamente diez <p>: «Prueba 20261206-075140», «Prueba 20261206-092653», «Prueba 20261206-095320», «Prueba 20261206-102824», «Prueba 20261206-120856», «Red 20261206-122813», «Conflicto 20261206-124936», «Prueba 20261206-135557», «Prueba I 20261206-141051» y «Prueba J 20261206-143605»', () => {
    const parrafos = host.querySelectorAll('p');
    expect(parrafos.length).toBe(10);
    expect(parrafos[0].textContent?.trim()).toBe('Prueba 20261206-075140');
    expect(parrafos[1].textContent?.trim()).toBe('Prueba 20261206-092653');
    expect(parrafos[2].textContent?.trim()).toBe('Prueba 20261206-095320');
    expect(parrafos[3].textContent?.trim()).toBe('Prueba 20261206-102824');
    expect(parrafos[4].textContent?.trim()).toBe('Prueba 20261206-120856');
    expect(parrafos[5].textContent?.trim()).toBe('Red 20261206-122813');
    expect(parrafos[6].textContent?.trim()).toBe('Conflicto 20261206-124936');
    expect(parrafos[7].textContent?.trim()).toBe('Prueba 20261206-135557');
    expect(parrafos[8].textContent?.trim()).toBe('Prueba I 20261206-141051');
    expect(parrafos[9].textContent?.trim()).toBe('Prueba J 20261206-143605');
  });

  it('Issue 44 · TAREA-01: el subtítulo «Prueba 20261206-075140» va justo después del título', () => {
    const titulo = host.querySelector('h1') as HTMLElement;
    expect(titulo).not.toBeNull();
    const siguiente = titulo.nextElementSibling as HTMLElement;
    expect(siguiente).not.toBeNull();
    expect(siguiente.tagName).toBe('P');
    expect(siguiente.textContent?.trim()).toBe('Prueba 20261206-075140');
  });

  it('Issue 31 · TAREA-01: el subtítulo va después del título', () => {
    const titulo = host.querySelector('h1') as HTMLElement;
    const subtitulo = host.querySelector('p') as HTMLElement;
    expect(titulo).not.toBeNull();
    expect(subtitulo).not.toBeNull();
    expect(titulo.compareDocumentPosition(subtitulo) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
  });

  it('Issue 31 · TAREA-01: el subtítulo va antes del enlace', () => {
    const subtitulo = host.querySelector('p') as HTMLElement;
    const enlace = host.querySelector('a') as HTMLAnchorElement;
    expect(subtitulo).not.toBeNull();
    expect(enlace).not.toBeNull();
    expect(subtitulo.compareDocumentPosition(enlace) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
  });

  it('Issue 31 · TAREA-01: el color calculado del subtítulo es gris, rgb(128, 128, 128)', () => {
    const subtitulo = host.querySelector('p') as HTMLElement;
    expect(subtitulo).not.toBeNull();
    expect(getComputedStyle(subtitulo).color).toBe('rgb(128, 128, 128)');
  });

  it('Issue 44 · TAREA-01: el subtítulo «Prueba 20261206-092653» va después del título', () => {
    const titulo = host.querySelector('h1') as HTMLElement;
    const nuevo = host.querySelectorAll('p')[1] as HTMLElement;
    expect(titulo).not.toBeNull();
    expect(nuevo).toBeDefined();
    expect(titulo.compareDocumentPosition(nuevo) & Node.DOCUMENT_POSITION_FOLLOWING).toBeTruthy();
  });

  it('Issue 44 · TAREA-01: el subtítulo «Prueba 20261206-092653» va justo después del «Prueba 20261206-075140»', () => {
    const parrafos = host.querySelectorAll('p');
    expect(parrafos.length).toBe(10);
    const siguiente = parrafos[0].nextElementSibling as HTMLElement;
    expect(siguiente).not.toBeNull();
    expect(siguiente).toBe(parrafos[1]);
    expect(siguiente.textContent?.trim()).toBe('Prueba 20261206-092653');
  });

  it('Issue 44 · TAREA-01: el color calculado del subtítulo «Prueba 20261206-092653» es gris, rgb(128, 128, 128)', () => {
    const parrafos = host.querySelectorAll('p');
    expect(parrafos.length).toBe(10);
    expect(getComputedStyle(parrafos[1]).color).toBe('rgb(128, 128, 128)');
  });

  // Issue 45 · TAREA-01: el tercer subtítulo «Prueba 20261206-095320», gris, entre el del issue 44 y el enlace
  // (el caso del issue 44 «va justo antes del enlace» pasa a ser de este subtítulo).
  it('Issue 45 · TAREA-01: hay un <p> con el texto exacto «Prueba 20261206-095320»', () => {
    const textos = Array.from(host.querySelectorAll('p')).map((p) => p.textContent?.trim());
    expect(textos.filter((t) => t === 'Prueba 20261206-095320').length).toBe(1);
  });

  it('Issue 45 · TAREA-01: el subtítulo «Prueba 20261206-095320» va justo después del «Prueba 20261206-092653»', () => {
    const parrafos = host.querySelectorAll('p');
    expect(parrafos.length).toBe(10);
    expect(parrafos[1].textContent?.trim()).toBe('Prueba 20261206-092653');
    const siguiente = parrafos[1].nextElementSibling as HTMLElement;
    expect(siguiente).not.toBeNull();
    expect(siguiente.tagName).toBe('P');
    expect(siguiente.textContent?.trim()).toBe('Prueba 20261206-095320');
  });


  it('Issue 45 · TAREA-01: el color calculado del subtítulo «Prueba 20261206-095320» es gris, rgb(128, 128, 128)', () => {
    const parrafos = host.querySelectorAll('p');
    expect(parrafos.length).toBe(10);
    expect(parrafos[2].textContent?.trim()).toBe('Prueba 20261206-095320');
    expect(getComputedStyle(parrafos[2]).color).toBe('rgb(128, 128, 128)');
  });

  // Issue 46 · TAREA-01: el cuarto subtítulo «Prueba 20261206-102824», gris, entre el del issue 45 y el enlace
  // (el caso del issue 45 «va justo antes del enlace» pasa a ser de este subtítulo).
  it('Issue 46 · TAREA-01: hay un <p> con el texto exacto «Prueba 20261206-102824»', () => {
    const textos = Array.from(host.querySelectorAll('p')).map((p) => p.textContent?.trim());
    expect(textos.filter((t) => t === 'Prueba 20261206-102824').length).toBe(1);
  });

  it('Issue 46 · TAREA-01: el subtítulo «Prueba 20261206-102824» va justo después del «Prueba 20261206-095320»', () => {
    const parrafos = host.querySelectorAll('p');
    expect(parrafos.length).toBe(10);
    expect(parrafos[2].textContent?.trim()).toBe('Prueba 20261206-095320');
    const siguiente = parrafos[2].nextElementSibling as HTMLElement;
    expect(siguiente).not.toBeNull();
    expect(siguiente.tagName).toBe('P');
    expect(siguiente.textContent?.trim()).toBe('Prueba 20261206-102824');
  });

  it('Issue 46 · TAREA-01: el color calculado del subtítulo «Prueba 20261206-102824» es gris, rgb(128, 128, 128)', () => {
    const parrafos = host.querySelectorAll('p');
    expect(parrafos.length).toBe(10);
    expect(parrafos[3].textContent?.trim()).toBe('Prueba 20261206-102824');
    expect(getComputedStyle(parrafos[3]).color).toBe('rgb(128, 128, 128)');
  });

  // Issue 62 · TAREA-01: el quinto subtítulo «Prueba 20261206-120856», gris, después del del issue 46
  // (el caso del issue 62 «va justo antes del enlace» pasa al subtítulo del issue 63).
  it('Issue 62 · TAREA-01: hay un <p> con el texto exacto «Prueba 20261206-120856»', () => {
    const textos = Array.from(host.querySelectorAll('p')).map((p) => p.textContent?.trim());
    expect(textos.filter((t) => t === 'Prueba 20261206-120856').length).toBe(1);
  });

  it('Issue 62 · TAREA-01: el subtítulo «Prueba 20261206-120856» va justo después del «Prueba 20261206-102824»', () => {
    const parrafos = host.querySelectorAll('p');
    expect(parrafos.length).toBe(10);
    expect(parrafos[3].textContent?.trim()).toBe('Prueba 20261206-102824');
    const siguiente = parrafos[3].nextElementSibling as HTMLElement;
    expect(siguiente).not.toBeNull();
    expect(siguiente.tagName).toBe('P');
    expect(siguiente.textContent?.trim()).toBe('Prueba 20261206-120856');
  });

  it('Issue 62 · TAREA-01: el color calculado del subtítulo «Prueba 20261206-120856» es gris, rgb(128, 128, 128)', () => {
    const parrafos = host.querySelectorAll('p');
    expect(parrafos.length).toBe(10);
    expect(parrafos[4].textContent?.trim()).toBe('Prueba 20261206-120856');
    expect(getComputedStyle(parrafos[4]).color).toBe('rgb(128, 128, 128)');
  });

  // Issue 63 · TAREA-01: el sexto subtítulo «Red 20261206-122813», gris, después del del issue 62
  // (el caso del issue 63 «va justo antes del enlace» pasa al subtítulo del issue 64).
  it('Issue 63 · TAREA-01: hay un <p> con el texto exacto «Red 20261206-122813»', () => {
    const textos = Array.from(host.querySelectorAll('p')).map((p) => p.textContent?.trim());
    expect(textos.filter((t) => t === 'Red 20261206-122813').length).toBe(1);
  });

  it('Issue 63 · TAREA-01: el subtítulo «Red 20261206-122813» va justo después del «Prueba 20261206-120856»', () => {
    const parrafos = host.querySelectorAll('p');
    expect(parrafos.length).toBe(10);
    expect(parrafos[4].textContent?.trim()).toBe('Prueba 20261206-120856');
    const siguiente = parrafos[4].nextElementSibling as HTMLElement;
    expect(siguiente).not.toBeNull();
    expect(siguiente.tagName).toBe('P');
    expect(siguiente.textContent?.trim()).toBe('Red 20261206-122813');
  });

  it('Issue 63 · TAREA-01: el color calculado del subtítulo «Red 20261206-122813» es gris, rgb(128, 128, 128)', () => {
    const parrafos = host.querySelectorAll('p');
    expect(parrafos.length).toBe(10);
    expect(parrafos[5].textContent?.trim()).toBe('Red 20261206-122813');
    expect(getComputedStyle(parrafos[5]).color).toBe('rgb(128, 128, 128)');
  });

  // Issue 64 · TAREA-01: el séptimo subtítulo «Conflicto 20261206-124936», gris, después del del issue 63
  // (el caso del issue 64 «va justo antes del enlace» pasa al subtítulo del issue 78).
  it('Issue 64 · TAREA-01: hay un <p> con el texto exacto «Conflicto 20261206-124936»', () => {
    const textos = Array.from(host.querySelectorAll('p')).map((p) => p.textContent?.trim());
    expect(textos.filter((t) => t === 'Conflicto 20261206-124936').length).toBe(1);
  });

  it('Issue 64 · TAREA-01: el subtítulo «Conflicto 20261206-124936» va justo después del «Red 20261206-122813»', () => {
    const parrafos = host.querySelectorAll('p');
    expect(parrafos.length).toBe(10);
    expect(parrafos[5].textContent?.trim()).toBe('Red 20261206-122813');
    const siguiente = parrafos[5].nextElementSibling as HTMLElement;
    expect(siguiente).not.toBeNull();
    expect(siguiente.tagName).toBe('P');
    expect(siguiente.textContent?.trim()).toBe('Conflicto 20261206-124936');
  });

  it('Issue 64 · TAREA-01: el color calculado del subtítulo «Conflicto 20261206-124936» es gris, rgb(128, 128, 128)', () => {
    const parrafos = host.querySelectorAll('p');
    expect(parrafos.length).toBe(10);
    expect(parrafos[6].textContent?.trim()).toBe('Conflicto 20261206-124936');
    expect(getComputedStyle(parrafos[6]).color).toBe('rgb(128, 128, 128)');
  });

  // Issue 78 · TAREA-01: el octavo subtítulo «Prueba 20261206-135557», gris, después del del issue 64
  // (el caso del issue 78 «va justo antes del enlace» pasa al subtítulo del issue 79).
  it('Issue 78 · TAREA-01: hay un <p> con el texto exacto «Prueba 20261206-135557»', () => {
    const textos = Array.from(host.querySelectorAll('p')).map((p) => p.textContent?.trim());
    expect(textos.filter((t) => t === 'Prueba 20261206-135557').length).toBe(1);
  });

  it('Issue 78 · TAREA-01: el subtítulo «Prueba 20261206-135557» va justo después del «Conflicto 20261206-124936»', () => {
    const parrafos = host.querySelectorAll('p');
    expect(parrafos.length).toBe(10);
    expect(parrafos[6].textContent?.trim()).toBe('Conflicto 20261206-124936');
    const siguiente = parrafos[6].nextElementSibling as HTMLElement;
    expect(siguiente).not.toBeNull();
    expect(siguiente.tagName).toBe('P');
    expect(siguiente.textContent?.trim()).toBe('Prueba 20261206-135557');
  });

  it('Issue 78 · TAREA-01: el color calculado del subtítulo «Prueba 20261206-135557» es gris, rgb(128, 128, 128)', () => {
    const parrafos = host.querySelectorAll('p');
    expect(parrafos.length).toBe(10);
    expect(parrafos[7].textContent?.trim()).toBe('Prueba 20261206-135557');
    expect(getComputedStyle(parrafos[7]).color).toBe('rgb(128, 128, 128)');
  });

  // Issue 79 · TAREA-01: el noveno subtítulo «Prueba I 20261206-141051», gris, después del del issue 78
  // (el caso del issue 79 «va justo antes del enlace» pasa al subtítulo del issue 80).
  it('Issue 79 · TAREA-01: hay un <p> con el texto exacto «Prueba I 20261206-141051»', () => {
    const textos = Array.from(host.querySelectorAll('p')).map((p) => p.textContent?.trim());
    expect(textos.filter((t) => t === 'Prueba I 20261206-141051').length).toBe(1);
  });

  it('Issue 79 · TAREA-01: el subtítulo «Prueba I 20261206-141051» va justo después del «Prueba 20261206-135557»', () => {
    const parrafos = host.querySelectorAll('p');
    expect(parrafos.length).toBe(10);
    expect(parrafos[7].textContent?.trim()).toBe('Prueba 20261206-135557');
    const siguiente = parrafos[7].nextElementSibling as HTMLElement;
    expect(siguiente).not.toBeNull();
    expect(siguiente.tagName).toBe('P');
    expect(siguiente.textContent?.trim()).toBe('Prueba I 20261206-141051');
  });

  it('Issue 79 · TAREA-01: el color calculado del subtítulo «Prueba I 20261206-141051» es gris, rgb(128, 128, 128)', () => {
    const parrafos = host.querySelectorAll('p');
    expect(parrafos.length).toBe(10);
    expect(parrafos[8].textContent?.trim()).toBe('Prueba I 20261206-141051');
    expect(getComputedStyle(parrafos[8]).color).toBe('rgb(128, 128, 128)');
  });

  // Issue 80 · TAREA-01: el décimo subtítulo «Prueba J 20261206-143605», gris, entre el del issue 79 y el enlace
  // (el caso del issue 79 «va justo antes del enlace» pasa a ser de este subtítulo).
  it('Issue 80 · TAREA-01: hay un <p> con el texto exacto «Prueba J 20261206-143605»', () => {
    const textos = Array.from(host.querySelectorAll('p')).map((p) => p.textContent?.trim());
    expect(textos.filter((t) => t === 'Prueba J 20261206-143605').length).toBe(1);
  });

  it('Issue 80 · TAREA-01: el subtítulo «Prueba J 20261206-143605» va justo después del «Prueba I 20261206-141051»', () => {
    const parrafos = host.querySelectorAll('p');
    expect(parrafos.length).toBe(10);
    expect(parrafos[8].textContent?.trim()).toBe('Prueba I 20261206-141051');
    const siguiente = parrafos[8].nextElementSibling as HTMLElement;
    expect(siguiente).not.toBeNull();
    expect(siguiente.tagName).toBe('P');
    expect(siguiente.textContent?.trim()).toBe('Prueba J 20261206-143605');
  });

  it('Issue 80 · TAREA-01: el subtítulo «Prueba J 20261206-143605» va justo antes del enlace', () => {
    const parrafos = host.querySelectorAll('p');
    const enlace = host.querySelector('a') as HTMLAnchorElement;
    expect(parrafos.length).toBe(10);
    expect(enlace).not.toBeNull();
    expect(parrafos[9].textContent?.trim()).toBe('Prueba J 20261206-143605');
    expect(parrafos[9].nextElementSibling).toBe(enlace);
  });

  it('Issue 80 · TAREA-01: el color calculado del subtítulo «Prueba J 20261206-143605» es gris, rgb(128, 128, 128)', () => {
    const parrafos = host.querySelectorAll('p');
    expect(parrafos.length).toBe(10);
    expect(parrafos[9].textContent?.trim()).toBe('Prueba J 20261206-143605');
    expect(getComputedStyle(parrafos[9]).color).toBe('rgb(128, 128, 128)');
  });
});
