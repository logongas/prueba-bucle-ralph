# Contrato de los skills de fase

Lo siguen `do-factory-fase-planeando`, `do-factory-fase-implementando`, `do-factory-fase-creando-tests` y `do-factory-fase-depurando`, y cualquier skill de fase que se añada a `factory.fases`. Cada `SKILL.md` cuenta solo lo propio de su fase.

## Cómo se lanzan

```
/<skill> <carpeta-del-issue> "<motivo>"
```

- `<carpeta-del-issue>`: `agents_plans/N-slug`. Puede no existir todavía: la crea quien escriba primero en ella. `N` es el número del issue.
- `<motivo>`: por qué `do-factory-siguiente-fase` ha elegido esta fase. Dice qué hay que hacer aunque los ficheros digan otra cosa: si el motivo dice que no compila, se comprueba aunque `progreso.md` diga que está todo hecho.

Normalmente los lanza el bucle dentro del sandbox del issue, sin nadie delante. También se pueden lanzar a mano en una sesión normal.

## Al empezar, leer

1. `factory/formatos.md`: los formatos de todo lo que se escribe.
2. `agents.config.js`, `AGENTS.md`, y de la wiki su `index.md` y su `wiki-read.md`.
3. La página de la wiki que dice cómo se compila, se prueba y se arranca (la de desarrollo), si existe. Las órdenes se sacan de ahí, no de memoria.
4. El issue con `factory/lib/issue_manager.sh leer N` (título y cuerpo) y sus comentarios de la fábrica con `factory/lib/issue_manager.sh comentarios N` (`factory/formatos.md`, «Leer el issue»). No se lee de otra forma: los demás comentarios se ignoran.
5. Los planes de la carpeta, los que pide la sección `Planes` del issue (ver `factory/formatos.md`, «Los planes»), en su orden, enteros. Lo que manda es su **Intención**: si un paso choca con la realidad, se decide pensando en el porqué.
6. `notas.md`: lo que intentaron las vueltas anteriores. No se repite un intento que ya falló sin un motivo nuevo.
7. `progreso.md`, `cambios-plan.md` y `dudas.md`, si existen.

## Mientras se trabaja

- **No se pregunta nunca.** Una duda se resuelve con el skill `do-factory-decidir`. Si devuelve `A HUMANO`, la duda va a `dudas.md` y la vuelta termina ahí, con su commit y su informe. La duda se escribe con sus **`Opciones`** (las que devuelve `do-factory-decidir`, la recomendada la primera y «Otra» la última), con el formato de `factory/formatos.md`: con ellas la persona puede responder desde GitHub marcando una casilla.
- **Nunca el modelo por defecto.** Cada skill lleva `model:` en su frontmatter (`opus`, o `sonnet` si basta), cada `claude -p` del bucle lleva `--model` y cada `Agent` lleva `model` (`sonnet` para buscar, razonar y refutar; `opus` para juzgar). Sin él se hereda el modelo por defecto, que puede ser el más caro (Fable).
- **Una sola unidad de trabajo** (la que diga el `SKILL.md` de la fase), y se termina. No se empieza la siguiente aunque sobre tiempo. **Tampoco si el motivo pide varias**: se hace la primera y el informe dice en «Queda» las demás.
- **Los planes solo los escribe `do-factory-fase-planeando`.** Si otra fase ve que un plan está mal, lo apunta en `cambios-plan.md` con la prueba, y sigue con lo que pueda o termina.
- **Lo que no es de la fase no se toca**, aunque esté al lado y sea fácil. Si se ve algo que convendría hacer, se apunta en `notas.md`.
- **Fallo de entorno**: si no se puede compilar o probar por algo que no depende del código (sin red, sin disco, una herramienta que falta), no se intenta arreglar el código. Se dice en el informe como `fallo de entorno` y se termina.

## Al terminar, siempre

Aunque no se haya podido hacer nada:

1. **`notas.md`**: añadir al final qué se intentó, qué pasó y qué se probaría después.
2. **Los commits** de la vuelta (uno o varios) con el mensaje de `factory/formatos.md`, «Los commits de la vuelta», y **push** de la rama: `git push origin issue-N`.
3. **El informe de vuelta** en el issue, después del push, con el formato de `factory/formatos.md`, «Los comentarios en el issue», y los SHA de los commits. Se escribe en un fichero y se publica con `factory/lib/issue_manager.sh comentar N --fichero <fichero>`, que le pone la marca de la fábrica. Tiene que bastar para que `do-factory-siguiente-fase` decida bien la vuelta siguiente: lo que no se dice en el informe no ha pasado.

Las órdenes se lanzan en la raíz del repositorio y en la rama en la que se está. No se cambia de rama. El push, solo de la rama del issue (`git push origin issue-N`), nunca a otra rama ni con `--force`.
