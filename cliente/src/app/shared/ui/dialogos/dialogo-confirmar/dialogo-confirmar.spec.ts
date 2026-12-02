import { TestBed } from '@angular/core/testing';
import { OverlayContainer } from '@angular/cdk/overlay';
import { MATERIAL_ANIMATIONS } from '@angular/material/core';
import { MatDialog } from '@angular/material/dialog';

import { DialogoConfirmarService } from './dialogo-confirmar-service';

// TAREA-07 · El diálogo de confirmación: DialogoConfirmar y su servicio (ESC-08).
// Se prueba desde fuera: se llama a DialogoConfirmarService.open() y se mira el diálogo que aparece
// en el contenedor del overlay, como lo vería quien lo usa.
describe('DialogoConfirmarService', () => {
  let servicio: DialogoConfirmarService;
  let contenedor: HTMLElement;

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [{ provide: MATERIAL_ANIMATIONS, useValue: { animationsDisabled: true } }],
    });
    servicio = TestBed.inject(DialogoConfirmarService);
    contenedor = TestBed.inject(OverlayContainer).getContainerElement();
  });

  afterEach(() => {
    TestBed.inject(MatDialog).closeAll();
    TestBed.tick();
  });

  function abrir(titulo = 'Borrar tarea', texto = 'No se podrá recuperar.', width?: string, maxWidth?: string): Promise<boolean> {
    const configuracion = { titulo, ...(width ? { width } : {}), ...(maxWidth ? { maxWidth } : {}) };
    const resultado = servicio.open(configuracion, texto);
    TestBed.tick();
    return resultado;
  }

  function contenedorDialogo(): HTMLElement {
    const elemento = contenedor.querySelector<HTMLElement>('mat-dialog-container, .mat-mdc-dialog-container');
    expect(elemento).withContext('no se ha abierto ningún diálogo').not.toBeNull();
    return elemento!;
  }

  function panel(): HTMLElement {
    const elemento = contenedor.querySelector<HTMLElement>('.cdk-overlay-pane');
    expect(elemento).withContext('no hay panel del overlay').not.toBeNull();
    return elemento!;
  }

  function botonConTexto(texto: string): HTMLButtonElement {
    const boton = Array.from(contenedor.querySelectorAll<HTMLButtonElement>('button')).find(
      (b) => b.textContent?.trim() === texto,
    );
    expect(boton).withContext(`no hay botón «${texto}»`).toBeDefined();
    return boton!;
  }

  function botonCerrar(): HTMLButtonElement {
    const boton = contenedor.querySelector<HTMLButtonElement>('mlt-dialogo button[aria-label="Cerrar"]');
    expect(boton).withContext('no hay botón × (aria-label="Cerrar")').not.toBeNull();
    return boton!;
  }

  async function esperarCierre(resultado: Promise<boolean>): Promise<boolean> {
    TestBed.tick();
    const valor = await resultado;
    TestBed.tick();
    return valor;
  }

  // ESC-08 · Qué muestra: dentro de mlt-dialogo, el título, el texto y los botones «Cancelar» y «Aceptar».
  it('muestra el título en mlt-dialogo, el texto y los botones «Cancelar» y «Aceptar» (ESC-08)', () => {
    abrir('Borrar tarea', 'No se podrá recuperar.');

    const marco = contenedor.querySelector<HTMLElement>('mlt-dialogo');
    expect(marco).not.toBeNull();
    expect(marco!.textContent).toContain('Borrar tarea');
    expect(marco!.textContent).toContain('No se podrá recuperar.');
    expect(botonConTexto('Cancelar')).toBeTruthy();
    expect(botonConTexto('Aceptar')).toBeTruthy();
  });

  // ESC-08 · Qué devuelve: true solo con «Aceptar».
  it('open() da true al pulsar «Aceptar» (ESC-08)', async () => {
    const resultado = abrir();

    botonConTexto('Aceptar').click();

    expect(await esperarCierre(resultado)).toBeTrue();
    expect(contenedor.querySelector('mlt-dialogo')).toBeNull();
  });

  // ESC-08 · Qué devuelve: «Cancelar» da false.
  it('open() da false al pulsar «Cancelar» (ESC-08)', async () => {
    const resultado = abrir();

    botonConTexto('Cancelar').click();

    expect(await esperarCierre(resultado)).toBeFalse();
    expect(contenedor.querySelector('mlt-dialogo')).toBeNull();
  });

  // ESC-08 · Qué devuelve: la × de mlt-dialogo da false (Material 21 cierra con '', ver C-01).
  it('open() da false al pulsar la × de mlt-dialogo (ESC-08)', async () => {
    const resultado = abrir();

    botonCerrar().click();

    expect(await esperarCierre(resultado)).toBeFalse();
    expect(contenedor.querySelector('mlt-dialogo')).toBeNull();
  });

  // ESC-08 · Qué devuelve: Escape da false.
  it('open() da false al pulsar Escape (ESC-08)', async () => {
    const resultado = abrir();

    const escape = new KeyboardEvent('keydown', { key: 'Escape', code: 'Escape', keyCode: 27, bubbles: true });
    contenedorDialogo().dispatchEvent(escape);

    expect(await esperarCierre(resultado)).toBeFalse();
    expect(contenedor.querySelector('mlt-dialogo')).toBeNull();
  });

  // ESC-08 · Qué devuelve: un clic en el fondo da false.
  it('open() da false con un clic en el fondo (ESC-08)', async () => {
    const resultado = abrir();

    const fondo = contenedor.querySelector<HTMLElement>('.cdk-overlay-backdrop');
    expect(fondo).withContext('no hay fondo del overlay').not.toBeNull();
    fondo!.click();

    expect(await esperarCierre(resultado)).toBeFalse();
    expect(contenedor.querySelector('mlt-dialogo')).toBeNull();
  });

  // ESC-08 · Cómo se configura: role alertdialog y aria-label igual al título.
  it('abre con role «alertdialog» y aria-label igual al título (ESC-08)', () => {
    abrir('Vaciar la lista');

    const dialogo = contenedorDialogo();
    expect(dialogo.getAttribute('role')).toBe('alertdialog');
    expect(dialogo.getAttribute('aria-label')).toBe('Vaciar la lista');
  });

  // ESC-08 · Cómo se configura: 480px de ancho y 90vw de ancho máximo si la configuración no dice otra cosa.
  it('abre con ancho 480px y ancho máximo 90vw por defecto (ESC-08)', () => {
    abrir('Borrar tarea');

    expect(panel().style.width).toBe('480px');
    expect(panel().style.maxWidth).toBe('90vw');
  });

  // ESC-08 · Cómo se configura: la configuración puede cambiar el ancho y el ancho máximo.
  it('abre con el ancho y el ancho máximo de la configuración si vienen (ESC-08)', () => {
    abrir('Borrar tarea', 'No se podrá recuperar.', '300px', '50vw');

    expect(panel().style.width).toBe('300px');
    expect(panel().style.maxWidth).toBe('50vw');
  });
});
