import { TestBed, ComponentFixture } from '@angular/core/testing';
import { provideRouter } from '@angular/router';

import { InicioComponent } from './inicio.component';

// TAREA-01: la página de inicio tiene solo un enlace «Lista de tareas» que apunta a /tareas
describe('InicioComponent · TAREA-01 · página de inicio', () => {
  let fixture: ComponentFixture<InicioComponent>;
  let host: HTMLElement;

  beforeEach(() => {
    TestBed.configureTestingModule({
      imports: [InicioComponent],
      providers: [provideRouter([])]
    });

    fixture = TestBed.createComponent(InicioComponent);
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
