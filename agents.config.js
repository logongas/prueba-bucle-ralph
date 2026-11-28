export default {
  repositorio: "github",   // github o gitlab: dónde van los issues y las merge requests
  wiki: "agents_wiki",     // carpeta de la wiki, desde la raíz
  planes: "agents_plans",  // carpeta de los planes, desde la raíz

  // Lo lee la fábrica (factory/factory.sh). Ver factory/README.md.
  factory: {
    plantilla: "factory-prueba-bucle-ralph:v1",
    rama: "developer",       // de aquí salen las ramas issue-N y aquí se fusionan (merge --squash)
    tablero: 2,
    fases: [
      { nombre: "Planeando",     skill: "do-factory-plan" },
      { nombre: "Implementando", skill: "do-factory-implementar" },
      { nombre: "Creando tests", skill: "do-factory-tests" },
      { nombre: "Depurando",     skill: "do-factory-depurar" },
    ],
  },
};
