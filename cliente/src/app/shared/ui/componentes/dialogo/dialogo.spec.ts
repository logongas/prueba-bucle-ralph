import { Component } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { OverlayContainer } from '@angular/cdk/overlay';
import { MATERIAL_ANIMATIONS } from '@angular/material/core';
import { MatDialog, MatDialogRef } from '@angular/material/dialog';

import { Dialogo } from './dialogo';

// Contenido de prueba: un diálogo que usa el marco mlt-dialogo como lo usará cualquier diálogo
// (componente de contenido abierto con MatDialog, con mlt-dialogo dentro).
@Component({
  imports: [Dialogo],
  template: `
    <mlt-dialogo titulo="Título de prueba">
      <p class="contenido-proyectado">Texto proyectado dentro del marco</p>
    </mlt-dialogo>
  `,
})
class ContenidoDePrueba {}

// TAREA-06 · El marco de los diálogos: mlt-dialogo (ESC-07).
describe('Dialogo (mlt-dialogo)', () => {
  let dialog: MatDialog;
  let contenedor: HTMLElement;

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [{ provide: MATERIAL_ANIMATIONS, useValue: { animationsDisabled: true } }],
    });
    dialog = TestBed.inject(MatDialog);
    contenedor = TestBed.inject(OverlayContainer).getContainerElement();
  });

  afterEach(() => {
    dialog.closeAll();
  });

  function abrir(): MatDialogRef<ContenidoDePrueba> {
    const ref = dialog.open(ContenidoDePrueba);
    TestBed.tick();
    return ref;
  }

  function marco(): HTMLElement {
    const elemento = contenedor.querySelector<HTMLElement>('mlt-dialogo');
    expect(elemento).withContext('el diálogo abierto tiene un mlt-dialogo').not.toBeNull();
    return elemento!;
  }

  function elementoConTexto(raiz: HTMLElement, texto: string): HTMLElement | null {
    return (
      Array.from(raiz.querySelectorAll<HTMLElement>('*')).find(
        (e) => e.children.length === 0 && e.textContent?.trim() === texto,
      ) ?? null
    );
  }

  it('ESC-07: el componente Dialogo tiene el selector mlt-dialogo', () => {
    abrir();

    expect(marco().tagName.toLowerCase()).toBe('mlt-dialogo');
  });

  it('ESC-07: pinta en la cabecera el título que recibe', () => {
    abrir();

    const titulo = elementoConTexto(marco(), 'Título de prueba');
    expect(titulo).withContext('un elemento con el texto exacto del título').not.toBeNull();
  });

  it('ESC-07: pinta un único botón × con aria-label="Cerrar"', () => {
    abrir();

    const botones = marco().querySelectorAll('button[aria-label="Cerrar"]');
    expect(botones.length).toBe(1);
  });

  it('ESC-07: pinta el contenido que se le pasa, dentro del marco', () => {
    abrir();

    const proyectado = marco().querySelector('p.contenido-proyectado');
    expect(proyectado).not.toBeNull();
    expect(proyectado!.textContent?.trim()).toBe('Texto proyectado dentro del marco');
  });

  it('ESC-07: el contenido va debajo de la cabecera (título y botón Cerrar)', () => {
    abrir();

    const titulo = elementoConTexto(marco(), 'Título de prueba')!;
    const cerrar = marco().querySelector('button[aria-label="Cerrar"]')!;
    const proyectado = marco().querySelector('p.contenido-proyectado')!;

    expect(titulo.compareDocumentPosition(proyectado) & Node.DOCUMENT_POSITION_FOLLOWING)
      .withContext('el contenido va después del título')
      .toBeTruthy();
    expect(cerrar.compareDocumentPosition(proyectado) & Node.DOCUMENT_POSITION_FOLLOWING)
      .withContext('el contenido va después del botón Cerrar')
      .toBeTruthy();
  });

  // diseno.md dice que la × da `undefined`; con Material da '' (ver C-01 en cambios-plan.md).
  // ESC-07 solo pide que cierre; que no cuente como «Aceptar» es de ESC-08.
  it('ESC-07: pulsar la × cierra el diálogo', async () => {
    const ref = abrir();
    let cerrado = false;
    ref.afterClosed().subscribe(() => {
      cerrado = true;
    });

    marco().querySelector<HTMLButtonElement>('button[aria-label="Cerrar"]')!.click();
    TestBed.tick();
    await new Promise((resolver) => setTimeout(resolver));
    TestBed.tick();

    expect(cerrado).toBeTrue();
    expect(dialog.openDialogs.length).toBe(0);
    expect(contenedor.querySelector('mlt-dialogo')).toBeNull();
  });
});
