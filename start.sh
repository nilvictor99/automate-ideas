#!/bin/bash

# ============================================================
#  ATENCIONES — Inicialización Rápida e Interactiva
#  Uso: ./start.sh
# ============================================================

set -e
cd "$(cd "$(dirname "$0")" && pwd)"

# ─── Cargar módulos ───────────────────────────────────────
LIB="automation/lib"
for mod in colors checks env docker setup menu; do
    . "$LIB/$mod.sh"
done

# ─── Iniciar ──────────────────────────────────────────────
HAS_PHP=false; HAS_COMPOSER=false; HAS_NODE=false
HAS_NPM=false; HAS_DOCKER=false; HAS_PDO_PGSQL=false

step "Verificando dependencias"
check_dep php && HAS_PHP=true
check_dep composer && HAS_COMPOSER=true
check_dep node && HAS_NODE=true
check_dep npm && HAS_NPM=true
check_dep docker && HAS_DOCKER=true

if $HAS_PHP; then
    php -m 2>/dev/null | grep -qi pdo_pgsql && HAS_PDO_PGSQL=true
fi

if ! $HAS_PHP && ! $HAS_DOCKER; then
    error "Se requiere PHP o Docker. Instala uno e intenta de nuevo."
    exit 1
fi

# ─── Menú interactivo ─────────────────────────────────────
menu_loop
