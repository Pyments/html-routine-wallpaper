#!/usr/bin/env bash
# Instala o papel de parede da rotina semanal no Hyprland.
#   ./install.sh               modo ao vivo (padrão): o HTML roda direto no fundo, sem atraso
#   ./install.sh --screenshot  modo screenshot: Chromium gera uma imagem por minuto (awww)
set -euo pipefail
cd "$(dirname "$0")"

MODE=live
[[ "${1:-}" == "--screenshot" ]] && MODE=screenshot

need() { for c in "$@"; do command -v "$c" >/dev/null || echo "Aviso: '$c' não encontrado no PATH."; done; }

install -Dm644 rotina.html "$HOME/.local/share/rotina/rotina.html"

if [[ $MODE == live ]]; then
  need python3
  python3 - <<'EOF' || echo "Aviso: faltam dependências. No Arch: sudo pacman -S python-gobject gtk4 gtk4-layer-shell webkitgtk-6.0"
import gi
gi.require_version("Gtk", "4.0"); gi.require_version("Gtk4LayerShell", "1.0"); gi.require_version("WebKit", "6.0")
from gi.repository import Gtk, Gtk4LayerShell, WebKit
EOF
  install -Dm755 bin/rotina-live "$HOME/.local/bin/rotina-live"
  systemctl --user disable --now rotina-wallpaper.timer 2>/dev/null || true
  cat <<'EOF'

Instalado (modo ao vivo). Adicione ao ~/.config/hypr/autostart.conf:

  exec-once = ~/.local/bin/rotina-live
  # No Omarchy, mate o swaybg (papel de parede padrão):
  exec-once = sleep 2 && pkill -x swaybg

Para iniciar agora sem relogar:  hyprctl dispatch exec ~/.local/bin/rotina-live
EOF
else
  need chromium jq hyprctl awww
  install -Dm755 bin/rotina-wallpaper "$HOME/.local/bin/rotina-wallpaper"
  install -Dm644 systemd/rotina-wallpaper.service "$HOME/.config/systemd/user/rotina-wallpaper.service"
  install -Dm644 systemd/rotina-wallpaper.timer "$HOME/.config/systemd/user/rotina-wallpaper.timer"
  systemctl --user daemon-reload
  systemctl --user import-environment WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE || true
  systemctl --user enable --now rotina-wallpaper.timer
  "$HOME/.local/bin/rotina-wallpaper" || true
  cat <<'EOF'

Instalado (modo screenshot). Adicione ao ~/.config/hypr/autostart.conf:

  exec-once = awww-daemon
  exec-once = sleep 2 && pkill -x swaybg
  exec-once = sleep 1 && systemctl --user import-environment WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE && systemctl --user enable --now rotina-wallpaper.timer
  exec-once = sleep 3 && ~/.local/bin/rotina-wallpaper
EOF
fi
