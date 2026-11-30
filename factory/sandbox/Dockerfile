# Plantilla del sandbox de la fábrica para este proyecto.
# La base ya trae Git, gh, Claude Code, Node.js 22, Python, Go y Java 25.
# La aplicación es un backend en Java con Spring Boot (se compila con el
# wrapper ./mvnw, sin Maven instalado) y un cliente Angular (se usa con npx,
# sin Angular CLI instalado), así que solo se añade jq.
# Si algún día necesita contenedores dentro, cambiar la base a
# docker/sandbox-templates:claude-code-docker.
#
# Claude Code, siempre en su última versión: la base trae la que tenía al
# publicarse (2.1.162 en junio de 2026), que no conoce los modelos nuevos y elige
# otros por defecto. construir.sh construye sin caché, así que cada construcción
# trae la última. Se borran las versiones viejas, que ocupan unos 250 MB cada una.
FROM docker/sandbox-templates:claude-code
USER root
RUN apt-get update && apt-get install -y --no-install-recommends jq \
    && rm -rf /var/lib/apt/lists/*
USER agent
RUN claude update \
    && v="$(claude --version | cut -d' ' -f1)" \
    && find "$HOME/.local/share/claude/versions" -mindepth 1 -maxdepth 1 ! -name "$v" -exec rm -rf {} + \
    && claude --version
