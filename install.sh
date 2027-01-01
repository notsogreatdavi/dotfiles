#!/usr/bin/env bash
# Restaura o ambiente criando todos os symlinks necessários.
# Uso: bash install.sh

set -e

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="$HOME/.config"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

link() {
    local src="$1"
    local dst="$2"

    if [ -e "$dst" ] && [ ! -L "$dst" ]; then
        mv "$dst" "${dst}.bak"
        echo -e "${YELLOW}  backup: ${dst}.bak${NC}"
    fi

    ln -sf "$src" "$dst"
    echo -e "${GREEN}  linked: $dst -> $src${NC}"
}

install_template() {
    local template="$1"
    local dst="$2"

    if [ ! -f "$dst" ]; then
        cp "$template" "$dst"
        echo -e "${YELLOW}  ATENÇÃO: preencha as credenciais em $dst${NC}"
    else
        echo -e "${GREEN}  mantido: $dst (já existe)${NC}"
    fi
}

echo "==> Criando symlinks..."

# Arquivos na home
link "$DOTFILES_DIR/zshrc"     "$HOME/.zshrc"
link "$DOTFILES_DIR/tmux.conf" "$HOME/.tmux.conf"
link "$DOTFILES_DIR/p10k.zsh"  "$HOME/.p10k.zsh"
link "$DOTFILES_DIR/xprofile"  "$HOME/.xprofile"
link "$DOTFILES_DIR/Xresources" "$HOME/.Xresources"

# Diretórios em ~/.config
link "$DOTFILES_DIR/nvim"        "$CONFIG_DIR/nvim"
link "$DOTFILES_DIR/ghostty"     "$CONFIG_DIR/ghostty"
link "$DOTFILES_DIR/rofi"        "$CONFIG_DIR/rofi"
link "$DOTFILES_DIR/i3"          "$CONFIG_DIR/i3"
link "$DOTFILES_DIR/polybar"     "$CONFIG_DIR/polybar"
link "$DOTFILES_DIR/quickshell"  "$CONFIG_DIR/quickshell"
link "$DOTFILES_DIR/picom"       "$CONFIG_DIR/picom"
link "$DOTFILES_DIR/ranger"      "$CONFIG_DIR/ranger"
link "$DOTFILES_DIR/btop"        "$CONFIG_DIR/btop"
link "$DOTFILES_DIR/neofetch"    "$CONFIG_DIR/neofetch"
link "$DOTFILES_DIR/zathura"     "$CONFIG_DIR/zathura"
link "$DOTFILES_DIR/spotifyd"    "$CONFIG_DIR/spotifyd"
link "$DOTFILES_DIR/spotify-tui" "$CONFIG_DIR/spotify-tui"
link "$DOTFILES_DIR/dunst"       "$CONFIG_DIR/dunst"
link "$DOTFILES_DIR/betterlockscreen" "$CONFIG_DIR/betterlockscreen"
link "$DOTFILES_DIR/qt6ct"       "$CONFIG_DIR/qt6ct"
link "$DOTFILES_DIR/thunar"      "$CONFIG_DIR/Thunar"

# GTK: só settings.ini e gtk.css (o resto das pastas é gerado por outros apps)
for gtk_version in gtk-3.0 gtk-4.0; do
    mkdir -p "$CONFIG_DIR/$gtk_version"
    link "$DOTFILES_DIR/gtk/$gtk_version/settings.ini" "$CONFIG_DIR/$gtk_version/settings.ini"
    link "$DOTFILES_DIR/gtk/$gtk_version/gtk.css"      "$CONFIG_DIR/$gtk_version/gtk.css"
done
link "$DOTFILES_DIR/gtk/gtk-3.0/bookmarks" "$CONFIG_DIR/gtk-3.0/bookmarks"

# Thunar: preferências no xfconf (não aceita symlink) e padrão para abrir pastas
bash "$DOTFILES_DIR/thunar/settings.sh"
xdg-mime default thunar.desktop inode/directory

# Units de usuário do systemd
mkdir -p "$CONFIG_DIR/systemd/user"
for unit in "$DOTFILES_DIR/systemd/user/"*; do
    link "$unit" "$CONFIG_DIR/systemd/user/$(basename "$unit")"
done

# Scripts em ~/.local/bin
mkdir -p "$HOME/.local/bin"
for script in "$DOTFILES_DIR/bin/"*; do
    link "$script" "$HOME/.local/bin/$(basename "$script")"
done

# Arquivo isolado (não o diretório inteiro)
mkdir -p "$CONFIG_DIR/git"
link "$DOTFILES_DIR/git/ignore"  "$CONFIG_DIR/git/ignore"

echo ""
echo "==> Configs com credenciais (templates)..."

install_template "$DOTFILES_DIR/spotifyd/spotifyd.conf.template"    "$CONFIG_DIR/spotifyd/spotifyd.conf"
install_template "$DOTFILES_DIR/spotify-tui/client.yml.template"    "$CONFIG_DIR/spotify-tui/client.yml"

echo ""
echo "==> Configs do sistema (requerem sudo)..."

setup_sddm() {
    sudo mkdir -p /etc/sddm.conf.d
    sudo ln -sf "$DOTFILES_DIR/sddm/sddm.conf.d/10-theme.conf" /etc/sddm.conf.d/10-theme.conf
    sudo cp -r "$DOTFILES_DIR/sddm/themes/stratus" /usr/share/sddm/themes/
    sudo ln -sf "$DOTFILES_DIR/sddm/scripts/Xsetup" /usr/share/sddm/scripts/Xsetup
    # Foto de perfil: o SDDM não lê ~/.face.icon com a home em 700
    sudo install -Dm644 "$DOTFILES_DIR/sddm/avatar.png" "/var/lib/AccountsService/icons/$USER"
    mkdir -p "$HOME/Pictures/wallpaper"
    cp "$DOTFILES_DIR/wallpapers/theme.png" "$HOME/Pictures/wallpaper/theme.png"
    echo -e "${GREEN}  sddm: configs aplicadas${NC}"
}

if command -v sddm &>/dev/null; then
    setup_sddm
fi

setup_refind() {
    sudo cp "$DOTFILES_DIR/refind/refind.conf" /boot/EFI/refind/refind.conf
    sudo mkdir -p /boot/EFI/refind/themes/stratus
    sudo cp "$DOTFILES_DIR/refind/themes/stratus/"* /boot/EFI/refind/themes/stratus/
    echo -e "${GREEN}  refind: config e tema Stratus aplicados${NC}"
}

if [ -d /boot/EFI/refind ]; then
    setup_refind
fi

setup_chromium_policies() {
    sudo mkdir -p /etc/chromium/policies/managed
    sudo ln -sf "$DOTFILES_DIR/chromium/policies/managed/extensions.json" /etc/chromium/policies/managed/extensions.json
    echo -e "${GREEN}  chromium: extensões forçadas em todos os perfis${NC}"
}

if command -v chromium &>/dev/null; then
    setup_chromium_policies
fi

setup_udev_rules() {
    # Cópia, não symlink: o udev lê as regras no boot, antes da home estar garantida
    sudo install -Dm644 -t /etc/udev/rules.d "$DOTFILES_DIR/udev/"*.rules
    sudo udevadm control --reload
    sudo udevadm trigger --subsystem-match=hidraw
    echo -e "${GREEN}  udev: regras aplicadas${NC}"
}

setup_udev_rules

echo ""
echo "==> Configurando estrutura Johnny Decimal..."
bash "$DOTFILES_DIR/bin/jd-setup"

echo ""
echo "==> Concluído."
echo ""
echo "Próximos passos manuais:"
echo "  1. Instalar pacotes: zsh git neovim tmux ghostty ranger btop spotifyd"
echo "  2. Instalar Oh My Zsh: https://ohmyz.sh"
echo "  3. Instalar Powerlevel10k: https://github.com/romkatv/powerlevel10k"
echo "  4. Instalar TPM: https://github.com/tmux-plugins/tpm — depois: prefix + I no tmux"
echo "  5. Abrir Neovim — LazyVim instala os plugins automaticamente"
echo "  6. Preencher credenciais em:"
echo "     ~/.config/spotifyd/spotifyd.conf"
echo "     ~/.config/spotify-tui/client.yml"
echo "  7. Wallpaper e SDDM background são aplicados automaticamente pelo install.sh"
echo "     sudo systemctl enable sddm"
