# ─── Composer, npm, migrate, build, dev server ────────────

# ─── Ejecutar artisan (dentro de Docker o local) ─────────
run_artisan() {
    # Si el contenedor laravel.test existe y Docker está disponible
    if command -v docker &>/dev/null && docker ps --format '{{.Names}}' 2>/dev/null | grep -q "${PROJECT}-laravel.test-1\|${PROJECT}_laravel.test_1"; then
        docker compose exec -T laravel.test php artisan "$@"
    elif [ -f ./vendor/bin/sail ]; then
        ./vendor/bin/sail artisan "$@"
    elif command -v php &>/dev/null; then
        php artisan "$@"
    else
        error "No hay PHP local ni contenedor Docker para ejecutar artisan"
        return 1
    fi
}

# ─── Entrar al contenedor ───────────────────────────────
docker_shell() {
    if [ -f ./vendor/bin/sail ]; then
        ./vendor/bin/sail shell
    elif command -v docker &>/dev/null; then
        local container
        container=$(docker ps --format '{{.Names}}' 2>/dev/null | grep "${PROJECT}-laravel.test" | head -1)
        if [ -n "$container" ]; then
            info "Entrando al contenedor «$container»..."
            docker exec -it "$container" bash
        else
            # Intentar con docker compose
            docker compose exec laravel.test bash 2>/dev/null || {
                warn "No hay contenedor PHP corriendo. Primero ejecuta: docker compose up -d"
                return 1
            }
        fi
    else
        error "Docker no está disponible"
        return 1
    fi
}

# ─── Ejecutar npm (dentro de Docker o local) ────────────
run_npm() {
    if command -v docker &>/dev/null && docker ps --format '{{.Names}}' 2>/dev/null | grep -q "${PROJECT}-laravel.test"; then
        docker compose exec -T laravel.test npm "$@"
    elif [ -f ./vendor/bin/sail ]; then
        ./vendor/bin/sail npm "$@"
    elif command -v npm &>/dev/null; then
        npm "$@"
    else
        warn "npm no disponible"
        return 1
    fi
}

# ─── Setup steps ─────────────────────────────────────────

setup_composer() {
    step "Dependencias PHP (Composer)"
    if ! $HAS_COMPOSER && ! command -v docker &>/dev/null; then
        warn "Composer no disponible, omite"
        return
    fi
    if [ -d vendor ]; then
        info "vendor/ existe, actualizando..."
    else
        info "Instalando..."
    fi

    if command -v docker &>/dev/null && docker ps --format '{{.Names}}' 2>/dev/null | grep -q "${PROJECT}-laravel.test"; then
        docker compose exec -T laravel.test composer install --no-interaction --prefer-dist
    else
        composer install --no-interaction --prefer-dist 2>/dev/null || warn "Composer falló, instala manualmente"
    fi
    success "Dependencias PHP listas"
}

setup_key() {
    step "Clave de aplicación"
    if grep -q "^APP_KEY=base64" .env 2>/dev/null; then
        info "APP_KEY ya existe"
        return
    fi
    run_artisan key:generate --force
    success "APP_KEY generada"
}

setup_npm() {
    step "Dependencias Node (npm)"
    if ! command -v npm &>/dev/null && ! command -v docker &>/dev/null; then
        warn "npm no disponible, omite"
        return
    fi
    if [ -d node_modules ]; then
        info "node_modules/ existe, actualizando..."
    else
        info "Instalando..."
    fi

    if command -v docker &>/dev/null && docker ps --format '{{.Names}}' 2>/dev/null | grep -q "${PROJECT}-laravel.test"; then
        docker compose exec -T laravel.test npm install
    else
        npm install 2>/dev/null || warn "npm install falló, instala manualmente"
    fi
    success "Dependencias Node listas"
}

setup_migrate() {
    step "Migraciones y seeders"
    info "Ejecutando..."
    run_artisan migrate:fresh --seed --force
    success "Base de datos inicializada"
}

setup_build() {
    step "Compilando assets (producción)"
    if command -v docker &>/dev/null && docker ps --format '{{.Names}}' 2>/dev/null | grep -q "${PROJECT}-laravel.test"; then
        docker compose exec -T laravel.test npm run build
    elif command -v npm &>/dev/null; then
        npm run build
    else
        warn "npm no disponible, omite"
        return
    fi
    success "Assets compilados para producción"
}

setup_dev() {
    step "Modo desarrollo"
    if command -v docker &>/dev/null && docker ps --format '{{.Names}}' 2>/dev/null | grep -q "${PROJECT}-laravel.test"; then
        info "Iniciando npm run dev dentro del contenedor..."
        docker compose exec -d laravel.test npm run dev
        info "npm run dev corriendo en background"
        info "Presiona Ctrl+C para detener"
        docker compose logs -f laravel.test
    else
        info "Compilando assets en modo watch..."
        npm run dev &
        DEV_PID=$!
        info "npm run dev corriendo (PID $DEV_PID)"
        php artisan serve &
        PHP_PID=$!
        info "php artisan serve corriendo (PID $PHP_PID)"
        echo
        success "Servidor de desarrollo listo"
        echo -e "  ${BOLD}URL:${NC}        http://localhost:8000"
        echo -e "  ${BOLD}Usuario:${NC}    admin@atencion.test"
        echo -e "  ${BOLD}Contraseña:${NC} password"
        echo
        info "Presiona Ctrl+C para detener ambos servicios"
        wait
    fi
}

setup_sail_link() {
    if command -v docker &>/dev/null && [ ! -f ./vendor/bin/sail ]; then
        [ -f ./vendor/laravel/sail/bin/sail ] && {
            mkdir -p ./vendor/bin
            ln -sf ../laravel/sail/bin/sail ./vendor/bin/sail
            success "Enlace sail creado"
        }
    fi
}

show_summary() {
    echo
    echo -e "${BOLD}${GREEN}═══════════════════════════════════════════════════════════════${NC}"
    echo -e "${BOLD}${GREEN}  🎉  ATENCIONES — INICIALIZACIÓN COMPLETADA  🎉${NC}"
    echo -e "${BOLD}${GREEN}═══════════════════════════════════════════════════════════════${NC}"
    echo
    echo -e "  ${BOLD}URL:${NC}        http://localhost"
    echo -e "  ${BOLD}Usuario:${NC}    admin@atencion.test"
    echo -e "  ${BOLD}Contraseña:${NC} password"
    echo
}
