export default {
  repositorio: "github",   // github o gitlab: dónde van los issues y las merge requests
  wiki: "agents_wiki",     // carpeta de la wiki, desde la raíz
  planes: "agents_plans",  // carpeta de los planes, desde la raíz

  // Lo lee la fábrica (factory/factory.sh). Ver factory/README.md.
  factory: {
    plantilla: "factory-prueba-bucle-ralph:v1",
    rama: "developer",       // de aquí salen las ramas issue-N y aquí se fusionan (merge --squash)
    tablero: 2,
    // A dónde pueden conectarse los sandboxes de la fábrica (issue-N, verificar-…),
    // además de lo que ya deja sbx (la API de Claude, npm, Maven…). Lo que acepta
    // «sbx policy allow network»: "ejemplo.com", "*.ejemplo.com"… "**" es todo
    // internet. Vacío o sin poner: solo lo que deja sbx.
    red: ["**"],
    // Órdenes que deben pasar antes de fusionar un issue, en un clon limpio
    // (factory/cerrar.sh). Se lanzan en la raíz del repositorio.
    verificar: [
      "cd servidor && ./mvnw -q verify",
      "cd cliente && npm ci && npm run build && npx ng test --no-watch --browsers=ChromeHeadless",
    ],
    // El skill de cada fase es do-factory-fase-<fase sin acentos, en minúsculas y con
    // guiones>: «Creando tests» → do-factory-fase-creando-tests.
    fases: ["Planeando", "Implementando", "Creando tests", "Depurando"],
  },
};
