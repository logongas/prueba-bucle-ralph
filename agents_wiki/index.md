---
okf_version: "0.3"
title: Lista de tareas
description: "Qué hace la lista de tareas, cómo está construida y por qué"
---

# Lista de tareas

Una lista de tareas: API REST en Java con Spring Boot y cliente en Angular, con los datos en memoria. Es una aplicación de prueba, pequeña a propósito.

La wiki responde qué hace el proyecto y con qué conceptos del dominio, cómo está construido, por qué (las decisiones, en los `ADR.md`) y cómo se compila, se prueba y se arranca. Cómo se lee está en [wiki-read.md](wiki-read.md) y cómo se escribe en [wiki-update.md](wiki-update.md).

## Esquema
- [Cómo se lee la wiki](wiki-read.md) — Cómo está organizada la wiki y cómo buscar en ella: tipos de página, temas, decisiones e índice
- [Cómo se modifica la wiki](wiki-update.md) — Reglas para escribir en la wiki: qué se documenta, nombres, frontmatter, temas, decisiones e índice
- [Lo que se usa de OKF](OKF.md) — Lo básico de OKF que sigue la wiki: bundle, frontmatter, sources, rutas e índice

## Común
- [Producto](comun/producto.md) — Para qué sirve la lista de tareas, para quién y qué se puede hacer con ella
- [Decisiones comunes](comun/ADR.md) — Decisiones que afectan a todo el proyecto, empezando por cómo se usa OKF en la wiki
- [Glosario](comun/glosario.md) — Las palabras del dominio de la lista de tareas y qué significan
- [Desarrollo](comun/desarrollo.md) — Cómo se compila, se prueba y se arranca el proyecto con las recetas de just
- [Claude en GitHub Actions](comun/claude-en-github.md) — Cómo se lanza Claude Code desde GitHub Actions sobre una rama, a mano o desde un issue, y cuándo se rechaza; cómo se aplica un plan desde un issue y el comentario con su progreso; los skills de agent-kit; el secreto y cómo se renueva, los jobs y sus permisos, dónde quedan los cambios, qué se comprueba después, los tests e2e y el artefacto con sus vídeos, la web pública en GitHub Pages, el comentario del gasto y qué significa su dinero, qué significa una ejecución en rojo, dónde están los logs y las reglas de seguridad

## Cliente
- [Arquitectura del cliente](cliente/arquitectura.md) — Cómo está hecho el cliente Angular: Angular 21 con Material 21, la estructura de carpetas (features/, shared/, api/), los nombres, los selectores y las rutas, el marco de los diálogos (mlt-dialogo) y cómo se crea y se abre un diálogo (DialogoConfirmar), los servicios de api/ que hacen las peticiones al servidor, los estilos globales (tema precompilado de Material y styles.scss con el SASS de src/styles/) y la fuente de los iconos
- [Decisiones del cliente](cliente/ADR.md) — Decisiones del cliente Angular: la versión de Angular y Material, el tema precompilado de Material, la fuente de los iconos, la estructura de carpetas y los nombres de las páginas de clase, y el inicio en shared/common/

## Servidor
- [Arquitectura del servidor](servidor/arquitectura.md) — Cómo está organizado el servidor Spring Boot: un solo paquete, capas por estereotipo con su sufijo de nombre, inyección por constructor y qué puede depender de qué, comprobado con ArchUnit en ArquitecturaTest
- [Decisiones del servidor](servidor/ADR.md) — Decisiones del servidor Spring Boot: endpoint de vida, CORS por controlador, IDs, códigos de respuesta de la API, campos en castellano, validación con 400 y Problem Details, y reglas de arquitectura con ArchUnit como tests JUnit normales sobre capas reconocidas por el estereotipo de Spring
