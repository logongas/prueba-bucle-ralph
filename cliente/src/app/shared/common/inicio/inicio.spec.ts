import { TestBed, ComponentFixture } from '@angular/core/testing';
import { provideRouter } from '@angular/router';

import { Inicio } from './inicio';

// TAREA-01: la página de inicio tiene solo un enlace «Lista de tareas» que apunta a /tareas
describe('Inicio · TAREA-01 · página de inicio', () => {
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

  it('TAREA-01: tiene un único elemento y es un enlace <a>', () => {
    expect(host.querySelectorAll('*').length).toBe(1);
    expect(host.children.length).toBe(1);
    expect(host.children[0].tagName).toBe('A');
  });

  it('TAREA-01: el enlace tiene el texto exacto «Lista de tareas»', () => {
    const enlace = host.querySelector('a') as HTMLAnchorElement;
    expect(enlace).not.toBeNull();
    expect(enlace.textContent?.trim()).toBe('Lista de tareas');
  });

  it('TAREA-01: el enlace apunta a /tareas', () => {
    const enlace = host.querySelector('a') as HTMLAnchorElement;
    expect(enlace.getAttribute('href')).toBe('/tareas');
  });

  it('TAREA-01: no hay más texto en la página que el del enlace', () => {
    expect(host.textContent?.trim()).toBe('Lista de tareas');
  });
});
