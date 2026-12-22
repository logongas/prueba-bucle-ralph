# Añadir una tarea Test Plan

## Application Overview

`ESC-01` de `/agents_plans/20261223-001334-0-just-y-test-e2e/tareas/escenarios.md` («Añadir una tarea»).
Desde el inicio se entra en «Lista de tareas» y se añade una tarea con «Escribe una tarea nueva» y
«Añadir tarea». La app no tiene login. La tarea aparece en la lista sin marcar, el campo queda vacío
y la tarea sigue ahí al recargar.

## Test Scenarios

### 1. Tareas

**Seed:** `cliente/e2e/seed.spec.ts`

#### 1.1. test-001-anadir-tarea

**File:** `cliente/e2e/tareas/test-001-anadir-tarea.spec.ts`

**Steps:**
  1. Abrir la aplicación
    - expect: se ve el encabezado «Aplicación educativa de lista de tareas» (heading, nivel 1)
    - expect: se ve el enlace «Lista de tareas» (link)
  2. Pulsar el enlace «Lista de tareas»
    - expect: la URL acaba en «/tareas»
    - expect: se ve el encabezado «Mi lista de tareas (Pruebas)» (heading, nivel 1), el campo «Escribe una tarea nueva» (textbox) y el botón «Añadir tarea» (button)
  3. Comprobar la lista
    - expect: no hay ningún elemento de lista (listitem) con «Comprar pan <timestamp>»
  4. Escribir «Comprar pan <timestamp>» en «Escribe una tarea nueva»
    - expect: el campo muestra «Comprar pan <timestamp>»
  5. Pulsar el botón «Añadir tarea»
    - expect: la lista muestra un elemento (listitem) con «Comprar pan <timestamp>»
    - expect: la casilla «Hecha» (checkbox) de ese elemento está sin marcar
    - expect: el campo «Escribe una tarea nueva» queda vacío
  6. Recargar la página
    - expect: la lista sigue mostrando el elemento con «Comprar pan <timestamp>»
    - expect: la casilla «Hecha» (checkbox) de ese elemento sigue sin marcar

**Notes:**
  - Todas las tareas tienen una casilla «Hecha» y un botón «Borrar» con el mismo nombre: se localizan dentro de su elemento de lista, por ejemplo `getByRole('listitem').filter({ hasText: 'Comprar pan <timestamp>' }).getByRole('checkbox', { name: 'Hecha' })`.
  - El campo, los botones, el enlace, el elemento de lista y la casilla no tienen data-testid: se localizan por rol y nombre.
  - La lista se pide al servidor al cargar la página y tras añadir tarda en pintarse: esperar a que aparezca el elemento.
  - Los contadores («1/1 tareas», «1 pendientes», «Llevas 0 completadas») y el texto «No hay tareas» son globales: no se comprueban.
  - Para limpiar: el botón «Borrar» del elemento de la tarea (`getByRole('listitem').filter({ hasText: 'Comprar pan <timestamp>' }).getByRole('button', { name: 'Borrar' })`) la borra al pulsarlo, sin confirmación.
