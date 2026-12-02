import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { provideHttpClientTesting } from '@angular/common/http/testing';
import { Router, provideRouter } from '@angular/router';
import { RouterTestingHarness } from '@angular/router/testing';

import { routes } from './app.routes';
import { Inicio } from './shared/common/inicio/inicio';
import { TareaListado } from './features/tarea/paginas/tarea-listado/tarea-listado';

// TAREA-02: con las rutas de la aplicación (app.routes.ts), «/» es el inicio,
// «/tareas» es la lista (TareaListado) y cualquier otra URL lleva a «/».
describe('Rutas de la aplicación · TAREA-02', () => {
  let harness: RouterTestingHarness;
  let router: Router;

  beforeEach(async () => {
    TestBed.configureTestingModule({
      providers: [
        provideRouter(routes),
        // La lista pide datos al servidor al crearse: se responden en falso y no se comprueban.
        provideHttpClient(),
        provideHttpClientTesting()
      ]
    });
    harness = await RouterTestingHarness.create();
    router = TestBed.inject(Router);
  });

  function enlaces(): HTMLAnchorElement[] {
    return Array.from(harness.routeNativeElement!.querySelectorAll('a'));
  }

  // TAREA-02: «/» muestra el enlace del inicio
  it('TAREA-02: «/» muestra Inicio con el enlace «Lista de tareas» a /tareas', async () => {
    const componente = await harness.navigateByUrl('/');

    expect(router.url).toBe('/');
    expect(componente instanceof Inicio).toBeTrue();
    const a = enlaces();
    expect(a.length).toBe(1);
    expect(a[0].textContent!.trim()).toBe('Lista de tareas');
    expect(a[0].getAttribute('href')).toBe('/tareas');
  });

  // TAREA-02: «/tareas» muestra la lista (TareaListado), no el inicio
  it('TAREA-02: «/tareas» muestra la lista (TareaListado)', async () => {
    const componente = await harness.navigateByUrl('/tareas');

    expect(router.url).toBe('/tareas');
    expect(componente instanceof TareaListado).toBeTrue();
    expect(harness.routeDebugElement!.componentInstance instanceof Inicio).toBeFalse();
  });

  // TAREA-02: pulsar el enlace del inicio lleva a «/tareas» con la lista
  it('TAREA-02: pulsar el enlace del inicio lleva a /tareas y muestra la lista', async () => {
    await harness.navigateByUrl('/');
    const a = enlaces();
    expect(a.length).toBe(1);

    a[0].click();
    await harness.fixture.whenStable();
    harness.detectChanges();

    expect(router.url).toBe('/tareas');
    expect(harness.routeDebugElement!.componentInstance instanceof TareaListado).toBeTrue();
  });

  // TAREA-02: una URL que no existe acaba en «/» con el inicio
  it('TAREA-02: «/no-existe» redirige a «/» y muestra el inicio', async () => {
    const componente = await harness.navigateByUrl('/no-existe');

    expect(router.url).toBe('/');
    expect(componente instanceof Inicio).toBeTrue();
    const a = enlaces();
    expect(a.length).toBe(1);
    expect(a[0].textContent!.trim()).toBe('Lista de tareas');
  });
});
