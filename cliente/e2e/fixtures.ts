import { test as base, expect } from '@playwright/test';

type Opciones = { erroresEsperados: RegExp[] };

export const test = base.extend<Opciones>({
  // Errores que el test provoca a propósito. Se declaran con test.use({ erroresEsperados: [/.../] }).
  erroresEsperados: [[], { option: true }],

  page: async ({ page, erroresEsperados }, use) => {
    const errores: string[] = [];
    const esperado = (texto: string) => erroresEsperados.some((patron) => patron.test(texto));

    // Se engancha antes de que el test use la página.
    page.on('console', (mensaje) => {
      if (mensaje.type() === 'error' && !esperado(mensaje.text())) {
        errores.push(`console.error: ${mensaje.text()}`);
      }
    });
    page.on('response', (respuesta) => {
      if (respuesta.status() >= 500) {
        const texto = `${respuesta.status()} ${respuesta.request().method()} ${respuesta.url()}`;
        if (!esperado(texto)) {
          errores.push(`respuesta 5xx: ${texto}`);
        }
      }
    });

    await use(page);

    // Al final: si hubo errores que el test no esperaba, falla.
    expect(errores, 'console.error o respuestas 5xx no esperados').toEqual([]);
  },
});

export { expect };
