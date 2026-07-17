# ─── Docker lifecycle: up, stop, down, clean, prune, fresh ─

DOCKER_CMD="docker compose"
docker-compose version &>/dev/null && DOCKER_CMD="docker-compose"

# ─── Detectar nombre del proyecto ────────────────────────
# Docker Compose usa el nombre del directorio como prefijo
# para volúmenes, redes y contenedores.
detect_project() {
    # 1. Intentar leer de docker-compose.yml (name: campo superior)
    local name
    name=$(grep -m1 '^name:' docker-compose.yml 2>/dev/null | sed 's/name:[[:space:]]*//')
    [ -n "$name" ] && { echo "$name"; return; }

    # 2. Usar el nombre del directorio
    basename "$(pwd)"
}

PROJECT=$(detect_project)
VOLUME_PREFIX="${PROJECT}_"

# ─── Listar volúmenes del proyecto ────────────────────────
docker_volumes() {
    step "Volúmenes de Docker"
    local vols
    vols=$(docker volume ls --format '{{.Name}}' 2>/dev/null | grep "^${VOLUME_PREFIX}" || true)

    if [ -z "$vols" ]; then
        info "No hay volúmenes para el proyecto «${PROJECT}»"
        return
    fi

    echo -e "  Proyecto: ${BOLD}${PROJECT}${NC}  (prefijo: ${VOLUME_PREFIX})"
    echo
    local i=0
    for v in $vols; do
        i=$((i + 1))
        echo -e "  ${GREEN}$i)${NC} $v"
    done
    echo
    echo -e "  ${GREEN}a)${NC}  Eliminar todos los volúmenes del proyecto"
    echo -e "  ${GREEN}v)${NC}  Ver todos los volúmenes Docker (todos los proyectos)"
    echo -e "  ${GREEN}0)${NC}  Volver"
    echo
    ask "¿Qué volúmenes eliminar? (número, a, v, 0)"
    read -r SEL

    case "$SEL" in
        0) return ;;
        a) clean_project_volumes ;;
        v)
            docker volume ls
            ask "Presiona Enter para continuar..."
            read -r
            ;;
        *)
            if [ "$SEL" -ge 1 ] && [ "$SEL" -le "$i" ] 2>/dev/null; then
                local target
                target=$(echo "$vols" | sed -n "${SEL}p")
                ask "¿Eliminar volumen «$target»? (s/N)"
                read -r CONFIRM
                if [ "$CONFIRM" = "s" ] || [ "$CONFIRM" = "S" ]; then
                    docker volume rm "$target"
                    success "Volumen «$target» eliminado"
                fi
            else
                warn "Opción inválida"
            fi
            ;;
    esac
}

# ─── Eliminar solo volúmenes del proyecto actual ──────────
clean_project_volumes() {
    local vols
    vols=$(docker volume ls --format '{{.Name}}' 2>/dev/null | grep "^${VOLUME_PREFIX}" || true)

    if [ -z "$vols" ]; then
        info "No hay volúmenes del proyecto «${PROJECT}» para eliminar"
        return
    fi

    ask "Se eliminarán estos volúmenes de «${PROJECT}»:"
    echo "$vols" | sed 's/^/    /'
    echo
    ask "¿Continuar? (s/N)"
    read -r CONFIRM
    [ "$CONFIRM" != "s" ] && [ "$CONFIRM" != "S" ] && { info "Cancelado"; return; }

    echo "$vols" | while read -r v; do
        docker volume rm "$v" 2>/dev/null && success "Eliminado: $v" || warn "No se pudo eliminar: $v"
    done
    success "Volúmenes del proyecto «${PROJECT}» eliminados"
}

# ─── Comandos Docker Compose (solo este proyecto) ─────────
docker_up() {
    step "Levantando contenedores"
    $DOCKER_CMD up -d
    success "Contenedores iniciados"
    info "PostgreSQL en puerto $(grep '^DB_PORT=' .env 2>/dev/null | cut -d= -f2 || echo 5433)"
    info "pgAdmin: http://localhost:5050 (admin@admin.com / admin)"
}

docker_stop() {
    step "Deteniendo contenedores"
    $DOCKER_CMD stop
    success "Contenedores detenidos (los datos persisten en volúmenes)"
}

docker_down() {
    step "Derribando contenedores"
    $DOCKER_CMD down
    success "Contenedores eliminados (los datos persisten en volúmenes)"
}

docker_clean() {
    step "Limpiando volúmenes del proyecto «${PROJECT}»"
    # docker compose down -v solo elimina volúmenes del compose actual
    $DOCKER_CMD down -v 2>/dev/null || true
    # También limpia volúmenes huérfanos del proyecto
    clean_project_volumes
    success "Volúmenes de «${PROJECT}» eliminados — próxima vez BD desde cero"
}

docker_prune() {
    step "Limpieza profunda (solo proyecto «${PROJECT}»)"

    warn "Esto eliminará:"
    warn "  - Contenedores detenidos del proyecto"
    warn "  - Volúmenes del proyecto (${VOLUME_PREFIX}*)"
    warn "  - Imágenes usadas por el proyecto (si ya no se usan)"
    echo
    ask "¿Continuar? (s/N)"
    read -r CONFIRM
    [ "$CONFIRM" != "s" ] && [ "$CONFIRM" != "S" ] && { info "Cancelado"; return; }

    # Bajar contenedores con sus volúmenes
    $DOCKER_CMD down -v 2>/dev/null || true

    # Eliminar volúmenes del proyecto (por si quedaron huérfanos)
    clean_project_volumes

    # Limpiar imágenes no usadas (solo las que nadie referencia)
    info "Limpiando imágenes no usadas..."
    docker image prune -f

    success "Limpieza de «${PROJECT}» completada"
    info "Corre «docker compose up -d» para recrear desde cero"
}

docker_fresh() {
    step "Fresh start — proyecto «${PROJECT}» desde cero"
    $DOCKER_CMD down -v 2>/dev/null || true
    clean_project_volumes
    success "Listo para empezar fresco. Corre «docker compose up -d»"
}

docker_status() {
    step "Estado de contenedores del proyecto"
    $DOCKER_CMD ps 2>/dev/null || warn "No hay contenedores activos para «${PROJECT}»"
}
