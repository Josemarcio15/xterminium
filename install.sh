#!/usr/bin/env bash
# ============================================================
# xterminium — Instalador / Atualizador  (Linux .deb)
# Uso:  bash <(curl -fsSL https://raw.githubusercontent.com/Josemarcio15/xterminium/main/install.sh)
# ============================================================
# Desativa saída em erro para testar pipefail com segurança
set -eu
(set -o pipefail 2>/dev/null) && set -o pipefail

REPO="Josemarcio15/xterminium"
API="https://api.github.com/repos/${REPO}/releases"
TMP_DEB="/tmp/xterminium_latest.deb"

# ── Cores ───────────────────────────────────────────────────
RESET="\033[0m"
BOLD="\033[1m"
GREEN="\033[32m"
CYAN="\033[36m"
YELLOW="\033[33m"
RED="\033[31m"

info()    { printf "${CYAN}${BOLD}[xterminium]${RESET} %s\n" "$*"; }
success() { printf "${GREEN}${BOLD}✓${RESET} %s\n" "$*"; }
warn()    { printf "${YELLOW}${BOLD}⚠${RESET}  %s\n" "$*"; }
error()   { printf "${RED}${BOLD}✗ Erro:${RESET} %s\n" "$*" >&2; exit 1; }

# ── Verificações de dependências ────────────────────────────
check_deps() {
    for cmd in curl dpkg sudo; do
        command -v "$cmd" &>/dev/null || error "Dependência não encontrada: '$cmd'. Instale e tente novamente."
    done

    # Recomendações de utilitários de clipboard para Wayland/X11
    if [[ "${XDG_SESSION_TYPE:-}" == "wayland" ]] && ! command -v wl-copy &>/dev/null; then
        warn "Sessão Wayland detectada sem 'wl-clipboard'. É recomendado instalar 'wl-clipboard' para suporte total ao copiar/colar."
    fi
}

# ── Busca a versão mais recente no GitHub ───────────────────
fetch_release() {
    info "Buscando versão mais recente em github.com/${REPO} ..."

    local response
    response=$(curl -fsSL -H "User-Agent: xterminium-installer" "$API") \
        || error "Falha ao consultar a API do GitHub. Verifique sua conexão."

    TAG=$(printf '%s' "$response" | grep -o '"tag_name": *"[^"]*"' | head -1 | cut -d'"' -f4)
    [[ -z "$TAG" ]] && error "Não foi possível determinar a versão mais recente."

    # Extrai a URL do .deb do primeiro release (mais recente)
    DEB_URL=$(printf '%s' "$response" \
        | grep -o '"browser_download_url": *"[^"]*\.deb"' \
        | head -1 \
        | cut -d'"' -f4)

    [[ -z "$DEB_URL" ]] && error "Nenhum asset .deb encontrado no release '${TAG}'."

    success "Última versão: ${TAG}"
}

# ── Verifica versão já instalada ────────────────────────────
check_installed_version() {
    if dpkg -s xterminium &>/dev/null 2>&1; then
        INSTALLED_VERSION=$(dpkg -s xterminium 2>/dev/null | grep '^Version:' | awk '{print $2}')
        local latest_clean="${TAG#v}"
        if [[ "$INSTALLED_VERSION" == "$latest_clean" ]]; then
            success "xterminium ${INSTALLED_VERSION} já está instalado e atualizado."
            exit 0
        fi
        info "Versão instalada: ${INSTALLED_VERSION}  →  Nova versão: ${latest_clean}"
    else
        info "xterminium não encontrado. Realizando instalação inicial..."
    fi
}

# ── Download ────────────────────────────────────────────────
download_deb() {
    info "Baixando ${DEB_URL##*/} ..."
    curl -fL --progress-bar "$DEB_URL" -o "$TMP_DEB" \
        || error "Falha no download. Tente novamente."
    success "Download concluído."
}

# ── Elevação de privilégios ─────────────────────────────────
# Remove qualquer função wrapper herdada do processo pai para garantir chamada direta ao binário
unset -f sudo 2>/dev/null || true
unalias sudo 2>/dev/null || true

elevate_cmd() {
    local sudo_bin
    # 'type -P' busca estritamente o arquivo executável no PATH, ignorando funções shell
    sudo_bin=$(type -P sudo 2>/dev/null || which sudo 2>/dev/null || echo "/usr/bin/sudo")

    if [ "${EUID:-$(id -u)}" -eq 0 ]; then
        "$@"
    elif [ -n "${SUDO_PASSWORD:-}" ]; then
        # Se a senha foi fornecida pelo aplicativo, repassa via stdin direto ao binário do sudo
        printf '%s\n' "$SUDO_PASSWORD" | "$sudo_bin" -S -p '' -- "$@"
    elif [ -x "$sudo_bin" ]; then
        "$sudo_bin" -- "$@"
    else
        error "Necessário permissões de root para instalar o pacote .deb."
    fi
}

# ── Instalação ───────────────────────────────────────────────
install_deb() {
    info "Instalando pacote..."
    echo
    elevate_cmd dpkg -i "$TMP_DEB" || {
        warn "dpkg reportou dependências faltantes. Tentando corrigir com apt..."
        elevate_cmd apt-get install -f -y
    }
    rm -f "$TMP_DEB"
    echo
    success "xterminium ${TAG} instalado com sucesso! 🚀"
    info "Execute 'xterminium' no terminal ou procure no lançador de apps."
}

# ── Main ─────────────────────────────────────────────────────
main() {
    echo
    printf "${BOLD}${CYAN}"
    echo "  ██╗  ██╗████████╗███████╗██████╗ ███╗   ███╗██╗███╗   ██╗██╗██╗   ██╗███╗   ███╗"
    echo "  ╚██╗██╔╝╚══██╔══╝██╔════╝██╔══██╗████╗ ████║██║████╗  ██║██║██║   ██║████╗ ████║"
    echo "   ╚███╔╝    ██║   █████╗  ██████╔╝██╔████╔██║██║██╔██╗ ██║██║██║   ██║██╔████╔██║"
    echo "   ██╔██╗    ██║   ██╔══╝  ██╔══██╗██║╚██╔╝██║██║██║╚██╗██║██║██║   ██║██║╚██╔╝██║"
    echo "  ██╔╝ ██╗   ██║   ███████╗██║  ██║██║ ╚═╝ ██║██║██║ ╚████║██║╚██████╔╝██║ ╚═╝ ██║"
    echo "  ╚═╝  ╚═╝   ╚═╝   ╚══════╝╚═╝  ╚═╝╚═╝     ╚═╝╚═╝╚═╝  ╚═══╝╚═╝ ╚═════╝ ╚═╝     ╚═╝"
    printf "${RESET}"
    echo
    info "Instalador / Atualizador — Linux (.deb)"
    echo

    check_deps
    fetch_release
    check_installed_version
    download_deb
    install_deb
}

main "$@"
