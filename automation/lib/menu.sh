# ─── Interactive TUI menu ─────────────────────────────────

TITLE="ATENCIONES — Inicialización"

show_menu() {
    clear
    echo
    echo -e "${BOLD}${CYAN}╔══════════════════════════════════════════════╗${NC}"
    printf "${BOLD}${CYAN}║${NC}  ${CYAN}%s${NC}  ${BOLD}${CYAN}║${NC}\n" "$TITLE"
    echo -e "${BOLD}${CYAN}╚══════════════════════════════════════════════╝${NC}"
    echo
    echo -e "  ${GREEN}1)${NC}  Inicio completo  ── todo: deps + migrate + build"
    echo -e "  ${GREEN}2)${NC}  Inicio desarrollo ── deps + migrate + npm run dev"
    echo -e "  ${GREEN}3)${NC}  Solo migrar y seedear"
    echo -e "  ${GREEN}4)${NC}  Compilar assets (build)"
    echo
    echo -e "  ${YELLOW}── Docker ──${NC}"
    echo -e "  ${GREEN}5)${NC}  docker up       ── levantar contenedores"
    echo -e "  ${GREEN}6)${NC}  docker stop     ── detener contenedores"
    echo -e "  ${GREEN}7)${NC}  docker down     ── bajar contenedores"
    echo -e "  ${GREEN}8)${NC}  docker clean    ── down + eliminar volúmenes del proyecto"
    echo -e "  ${GREEN}9)${NC}  docker prune    ── limpieza profunda (solo este proyecto)"
    echo -e "  ${GREEN}10)${NC} Ver/eliminar volúmenes ── lista interactiva"
    echo
    echo -e "  ${YELLOW}── Herramientas ──${NC}"
    echo -e "  ${GREEN}11)${NC} Reconfigurar .env"
    echo -e "  ${GREEN}12)${NC} Entrar al contenedor (bash)"
    echo -e "  ${GREEN}13)${NC} Ejecutar tests"
    echo -e "  ${GREEN}14)${NC} Consola interactiva (php artisan tinker)"
    echo -e "  ${GREEN}0)${NC}  Salir"
    echo
    ask "Elige una opción:"
    read -r OPTION
    echo
}

menu_loop() {
    while true; do
        show_menu
        case "$OPTION" in
            1)
                setup_env
                start_docker_if_needed
                setup_composer
                setup_key
                setup_npm
                setup_migrate
                setup_build
                setup_sail_link
                show_summary
                ;;
            2)
                setup_env
                start_docker_if_needed
                setup_composer
                setup_key
                setup_npm
                setup_migrate
                setup_sail_link
                setup_dev
                ;;
            3)
                setup_key
                setup_migrate
                ;;
            4)
                setup_build
                ;;
            5) docker_up ;;
            6) docker_stop ;;
            7) docker_down ;;
            8) docker_clean ;;
            9) docker_prune ;;
            10) docker_volumes ;;
            11) setup_env ;;
            12) docker_shell ;;
            13) run_artisan test ;;
            14) run_artisan tinker ;;
            0)
                info "¡Hasta luego!"
                exit 0
                ;;
            *)
                warn "Opción inválida"
                sleep 1
                ;;
        esac

        echo
        ask "Presiona Enter para volver al menú..."
        read -r
    done
}

start_docker_if_needed() {
    if [ "$DB_CHOICE" = "1" ] || grep -q "^DB_HOST=pgsql" .env 2>/dev/null; then
        if ! $HAS_DOCKER; then return; fi

        # Si ya hay contenedores activos del proyecto, no hacer nada
        if $DOCKER_CMD ps 2>/dev/null | grep -q "laravel.test\|pgsql"; then
            info "Contenedores del proyecto ya activos"
            return
        fi

        info "Iniciando contenedores Docker..."
        $DOCKER_CMD up -d
        info "Esperando que PostgreSQL esté listo..."
        for i in $(seq 1 30); do
            $DOCKER_CMD exec pgsql pg_isready -U sail -d atencion &>/dev/null && break
            sleep 2
        done
        success "PostgreSQL listo"
    fi
}
