# ─── Dependency detection ─────────────────────────────────
# Only defines check_dep. Does NOT run checks — call from start.sh or atenciones.

check_dep() {
    if command -v "$1" &>/dev/null; then
        success "$1 encontrado ($($1 --version 2>&1 | head -1))"
        return 0
    else
        warn "$1 no encontrado"
        return 1
    fi
}
