import type { Page } from '@playwright/test';
import { test, expect } from '../fixtures';

const texto = `Comprar pan ${Date.now()}`;

// Trampa: la lista se pide al servidor al cargar la página, y «No hay tareas» ya se ve antes de que
// llegue, así que no sirve para saber que ha cargado. Se espera (sin actuar sobre la API) a la
// respuesta de la lista que pide la propia app. Se filtra por xhr/fetch porque la página también
// acaba en «/tareas».
function esperarLista(page: Page) {
  return page.waitForResponse(
    (respuesta) =>
      ['xhr', 'fetch'].includes(respuesta.request().resourceType()) &&
      respuesta.request().method() === 'GET' &&
      new URL(respuesta.url()).pathname === '/tareas',
  );
}

// Todas las tareas tienen la casilla «Hecha» y el botón «Borrar» con el mismo nombre: se buscan dentro de la suya.
function elementoDeLaTarea(page: Page) {
  return page.getByRole('listitem').filter({ hasText: texto });
}

test.afterEach(async ({ page }) => {
  const lista = esperarLista(page);
  await page.goto('/tareas');
  // Solo se borra si el servidor la tiene: el test pudo fallar antes de crearla.
  if ((await (await lista).text()).includes(texto)) {
    const tarea = elementoDeLaTarea(page);
    await expect(tarea).toBeVisible();
    await tarea.getByRole('button', { name: 'Borrar' }).click();
    await expect(tarea).toHaveCount(0);
  }
});

test('test-001-anadir-tarea', async ({ page }) => {
  const campo = page.getByRole('textbox', { name: 'Escribe una tarea nueva' });
  const boton = page.getByRole('button', { name: 'Añadir tarea' });
  const tarea = elementoDeLaTarea(page);
  const casilla = tarea.getByRole('checkbox', { name: 'Hecha' });
  const lista = esperarLista(page);

  await test.step('Abrir la aplicación → se ve el inicio con el enlace a la lista', async () => {
    await page.goto('/');
    await expect(page.getByRole('heading', { level: 1, name: 'Aplicación educativa de lista de tareas' })).toBeVisible();
    await expect(page.getByRole('link', { name: 'Lista de tareas' })).toBeVisible();
  });

  await test.step('Pulsar «Lista de tareas» → se ve la lista', async () => {
    await page.getByRole('link', { name: 'Lista de tareas' }).click();
    await expect(page).toHaveURL(/\/tareas$/);
    await expect(page.getByRole('heading', { level: 1, name: 'Mi lista de tareas (Pruebas)' })).toBeVisible();
    await expect(campo).toBeVisible();
    await expect(boton).toBeVisible();
  });

  await test.step('Comprobar la lista → la tarea no está', async () => {
    await lista;
    await expect(tarea).toHaveCount(0);
  });

  await test.step('Escribir la tarea → el campo la muestra', async () => {
    await campo.fill(texto);
    await expect(campo).toHaveValue(texto);
  });

  await test.step('Pulsar «Añadir tarea» → aparece sin marcar y el campo queda vacío', async () => {
    await boton.click();
    await expect(tarea).toBeVisible();
    await expect(casilla).not.toBeChecked();
    await expect(campo).toHaveValue('');
  });

  await test.step('Recargar la página → la tarea sigue ahí sin marcar', async () => {
    await page.reload();
    await expect(tarea).toBeVisible();
    await expect(casilla).not.toBeChecked();
  });
});
