# ─── .env setup ───────────────────────────────────────────
# Uses: HAS_DOCKER, HAS_PDO_PGSQL (from checks.sh)

setup_env() {
    step "Configurando entorno (.env)"

    if [ -f .env ]; then
        ask "Ya existe .env. ¿Deseas sobrescribirlo? (s/N)"
        read -r OVERWRITE
        if [ "$OVERWRITE" != "s" ] && [ "$OVERWRITE" != "S" ]; then
            info "Usando .env existente"
            return
        fi
    fi

    cp .env.example .env 2>/dev/null || true
    success ".env base creado"

    # Locale español
    sed -i 's/^APP_LOCALE=.*/APP_LOCALE=es/' .env 2>/dev/null || true
    sed -i 's/^APP_FALLBACK_LOCALE=.*/APP_FALLBACK_LOCALE=es/' .env 2>/dev/null || true
    sed -i 's/^APP_FAKER_LOCALE=.*/APP_FAKER_LOCALE=es_PE/' .env 2>/dev/null || true

    choose_db
}

choose_db() {
    echo
    ask "¿Cómo quieres conectar la base de datos?"
    ask "  [1] PostgreSQL vía Docker (recomendado)"
    ask "  [2] PostgreSQL local (debe estar corriendo)"
    ask "  [3] Saltar, lo haré después"
    read -r DB_CHOICE

    case "$DB_CHOICE" in
        1) setup_docker_db ;;
        2) setup_local_db ;;
        *) info "Configuración de BD omitida" ;;
    esac
}

setup_docker_db() {
    if ! $HAS_DOCKER; then
        error "Docker no está instalado. No puedo usar esta opción."
        return 1
    fi

    FORWARD_PORT=5433
    if command -v ss &>/dev/null && ss -tln 2>/dev/null | grep -q ":$FORWARD_PORT "; then
        for port in 5434 5435 5436; do
            if ! ss -tln 2>/dev/null | grep -q ":$port "; then
                FORWARD_PORT=$port; break
            fi
        done
    fi

    # DB_HOST=pgsql funciona DENTRO del contenedor Docker
    # (los comandos artisan se ejecutan via docker compose exec)
    sed -i "s/^DB_CONNECTION=.*/DB_CONNECTION=pgsql/" .env
    sed -i "s/^DB_HOST=.*/DB_HOST=pgsql/" .env
    sed -i "s/^DB_PORT=.*/DB_PORT=5432/" .env
    sed -i "s/^DB_DATABASE=.*/DB_DATABASE=atencion/" .env
    sed -i "s/^DB_USERNAME=.*/DB_USERNAME=sail/" .env
    sed -i "s/^DB_PASSWORD=.*/DB_PASSWORD=password/" .env

    if grep -q "^FORWARD_DB_PORT=" .env; then
        sed -i "s/^FORWARD_DB_PORT=.*/FORWARD_DB_PORT=$FORWARD_PORT/" .env
    else
        echo "FORWARD_DB_PORT=$FORWARD_PORT" >> .env
    fi

    success "Configuración Docker guardada en .env (host: pgsql, puerto host: $FORWARD_PORT)"
    info  "Los comandos artisan se ejecutarán dentro del contenedor via 'docker compose exec'"
}

setup_local_db() {
    if ! $HAS_PDO_PGSQL; then
        error "Extensión PHP pdo_pgsql no disponible."
        return 1
    fi

    ask "Host (default: 127.0.0.1):"       && read -r H
    ask "Puerto (default: 5432):"           && read -r P
    ask "Base de datos (default: atencion):" && read -r D
    ask "Usuario (default: postgres):"      && read -r U
    ask "Contraseña (default: vacío):"      && read -r PW

    sed -i "s/^DB_CONNECTION=.*/DB_CONNECTION=pgsql/" .env
    sed -i "s/^DB_HOST=.*/DB_HOST=${H:-127.0.0.1}/" .env
    sed -i "s/^DB_PORT=.*/DB_PORT=${P:-5432}/" .env
    sed -i "s/^DB_DATABASE=.*/DB_DATABASE=${D:-atencion}/" .env
    sed -i "s/^DB_USERNAME=.*/DB_USERNAME=${U:-postgres}/" .env
    sed -i "s/^DB_PASSWORD=.*/DB_PASSWORD=${PW:-}/" .env

    success "Configuración local guardada en .env"
}
