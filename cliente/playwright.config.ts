import { defineConfig, devices } from '@playwright/test';

// La URL de la app la pone quien lanza Playwright (scripts/test-online-slow.sh): es la de front en "just info".
const baseURL = process.env['E2E_BASE_URL'];
if (!baseURL) {
  throw new Error('Falta E2E_BASE_URL: pon la URL de front que da "just info"');
}

const tamano = { width: 1280, height: 720 };

export default defineConfig({
  testDir: './e2e',
  // Los tests se ejecutan en secuencia: comparten una sola app y sus datos.
  fullyParallel: false,
  workers: 1,
  // Un reintento esconde un fallo.
  retries: 0,
  reporter: [['list'], ['html', { open: 'never' }]],
  use: {
    baseURL,
    trace: 'retain-on-failure',
    // Se graba siempre, con el cursor y el nombre de cada acción y 0,8 s por acción, para que se entienda al verlo.
    video: {
      mode: 'on',
      size: tamano,
      show: { actions: { duration: 800, position: 'top-right' } },
    },
  },
  projects: [{ name: 'chromium', use: { ...devices['Desktop Chrome'], viewport: tamano } }],
});
