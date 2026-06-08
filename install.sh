#!/bin/bash
#
# Instalador universal do Bitcoin Price Ticker (Bipa).
# Detecta o sistema operacional e instala o caminho certo:
#   - macOS  -> plugin SwiftBar (menu bar)
#   - Linux  -> applet Cinnamon (painel)
#
# Uso:  ./install.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OS="$(uname -s)"

info()  { echo "  $*"; }
ok()    { echo "✓ $*"; }
warn()  { echo "⚠ $*"; }
err()   { echo "✗ $*" >&2; }

install_macos() {
    echo "Detectado: macOS — instalando plugin SwiftBar..."

    local PLUGIN_SRC="$SCRIPT_DIR/macos"
    if [ ! -f "$PLUGIN_SRC/bitcoin-bipa.60s.sh" ]; then
        err "Plugin nao encontrado em $PLUGIN_SRC"; exit 1
    fi

    # 1. Garante o SwiftBar instalado (ele e' assinado/notarizado pela Apple).
    if [ ! -d "/Applications/SwiftBar.app" ] && ! ls "$HOME/Applications/SwiftBar.app" >/dev/null 2>&1; then
        if command -v brew >/dev/null 2>&1; then
            info "SwiftBar nao encontrado — instalando via Homebrew..."
            brew install --cask swiftbar
        else
            warn "SwiftBar e Homebrew nao encontrados."
            info "Instale o SwiftBar manualmente: https://github.com/swiftbar/SwiftBar/releases"
            info "(ou instale o Homebrew em https://brew.sh e rode este script de novo)"
            info "Vou copiar o plugin mesmo assim; ative depois de instalar o SwiftBar."
        fi
    else
        ok "SwiftBar ja instalado."
    fi

    # 2. Define a pasta de plugins do SwiftBar e copia o plugin + icone.
    local PLUGIN_DIR="$HOME/Library/Application Support/SwiftBar/Plugins"
    mkdir -p "$PLUGIN_DIR"
    defaults write com.ameba.SwiftBar PluginDirectory "$PLUGIN_DIR" >/dev/null 2>&1 || true

    cp "$PLUGIN_SRC/bitcoin-bipa.60s.sh" "$PLUGIN_DIR/"
    cp "$PLUGIN_SRC/icon.b64"            "$PLUGIN_DIR/"
    chmod +x "$PLUGIN_DIR/bitcoin-bipa.60s.sh"
    ok "Plugin instalado em: $PLUGIN_DIR"

    # 3. (Re)inicia o SwiftBar para carregar o plugin.
    if [ -d "/Applications/SwiftBar.app" ] || ls "$HOME/Applications/SwiftBar.app" >/dev/null 2>&1; then
        open -a SwiftBar >/dev/null 2>&1 || true
        ok "SwiftBar iniciado. O preco do Bitcoin deve aparecer na menu bar."
    fi
    echo
    info "Dica: clique no icone -> 'Alternar USD ⇄ BRL' para trocar de moeda."
}

install_linux() {
    echo "Detectado: Linux — instalando applet Cinnamon..."

    local APPLET="bitcoin-price-ticker@gui"
    local APPLET_SRC="$SCRIPT_DIR/linux/$APPLET"
    if [ ! -d "$APPLET_SRC" ]; then
        err "Applet nao encontrado em $APPLET_SRC"; exit 1
    fi

    # Aviso honesto: o applet so' funciona no Cinnamon.
    if ! command -v cinnamon >/dev/null 2>&1 && [ "${XDG_CURRENT_DESKTOP:-}" != "X-Cinnamon" ]; then
        warn "Cinnamon nao detectado. Este applet so' funciona no desktop Cinnamon."
        info "Em GNOME/KDE/outros ele nao tera efeito."
    fi

    local DEST_DIR="$HOME/.local/share/cinnamon/applets"
    mkdir -p "$DEST_DIR"
    cp -r "$APPLET_SRC" "$DEST_DIR/"
    ok "Applet instalado em: $DEST_DIR/$APPLET"
    echo
    info "Para ativar:"
    info "  1. Clique com o botao direito no painel -> 'Applets'"
    info "  2. Aba 'Gerenciar' -> procure 'Bitcoin Price Ticker' -> '+' para adicionar"
    info "  3. Se nao aparecer, reinicie o Cinnamon: Alt+F2, digite 'r', Enter"
}

case "$OS" in
    Darwin) install_macos ;;
    Linux)  install_linux ;;
    *)
        err "Sistema operacional nao suportado: $OS"
        info "Suportados: macOS (SwiftBar) e Linux/Cinnamon."
        exit 1
        ;;
esac

echo
ok "Instalacao concluida."
