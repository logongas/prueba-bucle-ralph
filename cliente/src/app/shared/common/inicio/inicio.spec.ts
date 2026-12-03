import { TestBed, ComponentFixture } from '@angular/core/testing';
import { provideRouter } from '@angular/router';

import { Inicio } from './inicio';

// Issue 23 · TAREA-01: la página de inicio tiene un título <h1> rojo
// «Aplicación educativa de lista de tareas» y, después, el enlace «Lista de tareas» a /tareas.
describe('Inicio · TAREA-01 · título rojo en la página de inicio', () => {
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

  it('TAREA-01: no hay más elementos que el título y el enlace, en ese orden', () => {
    const elementos = Array.from(host.querySelectorAll('*')).map((e) => e.tagName);
    expect(elementos).toEqual(['H1', 'A']);
  });
});
