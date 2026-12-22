# shellcheck shell=bash
# Código común de los scripts que lanza el justfile. Se carga con `source`, no se ejecuta.
# Las variables (back_port, front_port, db_port...) las exporta el justfile (`set export`).

: "${back_port:?Lanza el script con just, que exporta las variables}"
: "${front_port:?Lanza el script con just, que exporta las variables}"

# Datos de los servicios (los de la plantilla; cada proyecto pone los suyos).
back_url="http://localhost:${back_port}"
front_url="http://localhost:${front_port}"

# Sale con 0 si alguien escucha en el puerto $1.
# Con `ss` si está y funciona; si no (Git Bash en Windows no lo tiene), intenta conectarse con /dev/tcp de bash.
puerto_ocupado() {
    local salida
    if salida=$(ss -Hltn "sport = :$1" 2>/dev/null); then
        [ -n "$salida" ]
    else
        (exec 3<>"/dev/tcp/localhost/$1") 2>/dev/null
    fi
}

# Sale del script con error si la app no está arrancada.
exigir_app_arrancada() {
    puerto_ocupado "$back_port" || { echo "La app no está arrancada: lanza antes start" >&2; exit 1; }
}

# Para los scripts que aún no tienen código: falla, para que una receta vacía nunca parezca que pasa.
sin_implementar() {
    echo "ERROR: $(basename "$0") no está implementado" >&2
    exit 1
}

# JSON de los servicios, en una línea: es el formato del contrato, no se cambia (ver use-just.md).
# Recibe `running` (true o false) de back y front.
servicios_json() {
    local rb=",\"running\":$1" rf=",\"running\":$2"
    printf '{"services":{"back":{"url":"%s"%s},"front":{"url":"%s"%s}}}\n' \
        "$back_url" "$rb" "$front_url" "$rf"
}

# El proyecto pide Java 25 (servidor/pom.xml). Si el java por defecto es otro, usa el primer JDK 25 instalado.
usar_java_25() {
    local d
    java -version 2>&1 | grep -q 'version "25' && return
    for d in /usr/lib/jvm/*25* /opt/java/*25* "$HOME"/.sdkman/candidates/java/25*; do
        if "$d/bin/javac" -version 2>&1 | grep -q '^javac 25'; then
            export JAVA_HOME="$d" PATH="$d/bin:$PATH"
            return
        fi
    done
    echo "Hace falta un JDK 25 (lo pide servidor/pom.xml)" >&2
    exit 1
}

# Instala las dependencias del cliente si faltan o si package-lock.json ha cambiado. Desde cliente/.
dependencias_cliente() {
    [ -n "$(find node_modules/.package-lock.json -newer package-lock.json 2>/dev/null)" ] || npm ci
}
