#!/usr/bin/env bash
# Instala o papel de parede dinâmico da rotina semanal (Hyprland + awww/swww).
set -euo pipefail
cd "$(dirname "$0")"

for cmd in chromium jq hyprctl awww; do
  command -v "$cmd" >/dev/null || echo "Aviso: '$cmd' não encontrado no PATH."
done

install -Dm644 rotina.html "$HOME/.local/share/rotina/rotina.html"
install -Dm755 bin/rotina-wallpaper "$HOME/.local/bin/rotina-wallpaper"
install -Dm644 systemd/rotina-wallpaper.service "$HOME/.config/systemd/user/rotina-wallpaper.service"
install -Dm644 systemd/rotina-wallpaper.timer "$HOME/.config/systemd/user/rotina-wallpaper.timer"

systemctl --user daemon-reload
systemctl --user import-environment WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE || true
systemctl --user enable --now rotina-wallpaper.timer

echo "Pronto. Gerando o primeiro papel de parede..."
"$HOME/.local/bin/rotina-wallpaper"
