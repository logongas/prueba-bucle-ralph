# Plantilla del sandbox de la fábrica para este proyecto.
# La base ya trae Git, gh, Claude Code, Node.js 22, Python, Go y Java 25.
# La aplicación es un backend en Java con Spring Boot (se compila con el
# wrapper ./mvnw, sin Maven instalado) y un cliente Angular (se usa con npx,
# sin Angular CLI instalado), así que solo se añade jq.
# Si algún día necesita contenedores dentro, cambiar la base a
# docker/sandbox-templates:claude-code-docker.
FROM docker/sandbox-templates:claude-code
USER root
RUN apt-get update && apt-get install -y --no-install-recommends jq \
    && rm -rf /var/lib/apt/lists/*
USER agent
