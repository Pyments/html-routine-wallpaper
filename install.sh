#!/usr/bin/env bash
# Instala o papel de parede da rotina semanal no Hyprland.
#   ./install.sh               ao vivo com Qt WebEngine/Chromium (padrão; compila com make)
#   ./install.sh --webkit      ao vivo com WebKitGTK (script Python, sem compilar)
#   ./install.sh --screenshot  Chromium headless gera uma imagem por minuto (awww)
set -euo pipefail
cd "$(dirname "$0")"

MODE=qt
case "${1:-}" in
  --webkit) MODE=webkit ;;
  --screenshot) MODE=screenshot ;;
  "") ;;
  *) echo "Opção desconhecida: $1"; exit 1 ;;
esac

need() { for c in "$@"; do command -v "$c" >/dev/null || echo "Aviso: '$c' não encontrado no PATH."; done; }
autostart() {
  echo
  echo "Instalado. Adicione ao ~/.config/hypr/autostart.conf:"
  echo
  printf '  %s\n' "$@"
  echo
}

install -Dm644 rotina.html "$HOME/.local/share/rotina/rotina.html"
systemctl --user disable --now rotina-wallpaper.timer 2>/dev/null || true

case $MODE in
qt)
  need g++ make pkg-config
  pkg-config --exists Qt6WebEngineQuick && [ -e /usr/include/LayerShellQt/window.h ] ||
    echo "Aviso: faltam dependências. No Arch: sudo pacman -S qt6-webengine layer-shell-qt"
  make
  install -Dm755 bin/rotina-live-qt "$HOME/.local/bin/rotina-live-qt"
  autostart "exec-once = ~/.local/bin/rotina-live-qt" \
            "exec-once = sleep 2 && pkill -x swaybg   # Omarchy: remove o papel de parede padrão"
  echo "Para iniciar agora sem relogar:  hyprctl dispatch exec ~/.local/bin/rotina-live-qt"
  ;;
webkit)
  python3 - <<'EOF' || echo "Aviso: faltam dependências. No Arch: sudo pacman -S python-gobject gtk4 gtk4-layer-shell webkitgtk-6.0"
import gi
gi.require_version("Gtk", "4.0"); gi.require_version("Gtk4LayerShell", "1.0"); gi.require_version("WebKit", "6.0")
from gi.repository import Gtk, Gtk4LayerShell, WebKit
EOF
  install -Dm755 bin/rotina-live "$HOME/.local/bin/rotina-live"
  autostart "exec-once = ~/.local/bin/rotina-live" \
            "exec-once = sleep 2 && pkill -x swaybg   # Omarchy: remove o papel de parede padrão"
  echo "Para iniciar agora sem relogar:  hyprctl dispatch exec ~/.local/bin/rotina-live"
  ;;
screenshot)
  need chromium jq hyprctl awww
  install -Dm755 bin/rotina-wallpaper "$HOME/.local/bin/rotina-wallpaper"
  install -Dm644 systemd/rotina-wallpaper.service "$HOME/.config/systemd/user/rotina-wallpaper.service"
  install -Dm644 systemd/rotina-wallpaper.timer "$HOME/.config/systemd/user/rotina-wallpaper.timer"
  systemctl --user daemon-reload
  systemctl --user import-environment WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE || true
  systemctl --user enable --now rotina-wallpaper.timer
  "$HOME/.local/bin/rotina-wallpaper" || true
  autostart "exec-once = awww-daemon" \
            "exec-once = sleep 2 && pkill -x swaybg" \
            "exec-once = sleep 1 && systemctl --user import-environment WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE && systemctl --user enable --now rotina-wallpaper.timer" \
            "exec-once = sleep 3 && ~/.local/bin/rotina-wallpaper"
  ;;
esac
