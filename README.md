# html-routine-wallpaper

Papel de parede dinâmico que mostra a rotina semanal (seg–dom, 05:00–00:00) e se atualiza a cada minuto. Ele é feito em **um único arquivo HTML** e pensado para Hyprland (testado no Omarchy).

![preview](docs/preview.png)

- O bloco atual fica destacado e uma linha marca a hora atual.
- A "água" no fundo baixa ao longo do dia, de 05:00 (cheia) até 00:00 (vazia).
- As cores do céu e da água mudam com o horário: amanhecer, manhã, meio-dia, tarde, pôr do sol e noite.
- Do pôr do sol de sexta até sábado às 18:00, os blocos e o fundo ficam dourados.
- Os ícones são monocromáticos, do [Tabler Icons](https://tabler.io/icons), e já vêm embutidos no HTML.

## Como funciona

Papéis de parede no Wayland são imagens, então um timer do systemd roda, a cada minuto, o script `rotina-wallpaper`. O script:

1. lê a resolução do monitor com `hyprctl monitors -j`;
2. abre `rotina.html#wide` no **Chromium headless** e tira um screenshot;
3. aplica a imagem com `awww img` (o [awww](https://codeberg.org/LGFae/awww) é o sucessor do `swww`).

## Requisitos

- Hyprland
- `chromium`, `jq`, `awww` (ou `swww`; veja abaixo)

No Arch: `sudo pacman -S chromium jq` e `awww` pelo AUR (ou `sudo pacman -S swww`).

## Instalação

```bash
git clone https://github.com/Pyments/html-routine-wallpaper.git
cd html-routine-wallpaper
./install.sh
```

O `install.sh` copia os arquivos para estes lugares:

| Arquivo | Destino |
|---|---|
| `rotina.html` | `~/.local/share/rotina/rotina.html` |
| `bin/rotina-wallpaper` | `~/.local/bin/rotina-wallpaper` |
| `systemd/rotina-wallpaper.{service,timer}` | `~/.config/systemd/user/` |

Depois ele ativa o timer e gera o primeiro papel de parede.

### Iniciar com o Hyprland

Adicione ao `~/.config/hypr/autostart.conf` (ou ao `hyprland.conf`):

```ini
exec-once = awww-daemon
# No Omarchy, mate o swaybg, que desenha o papel de parede padrão por cima:
exec-once = sleep 2 && pkill -x swaybg
exec-once = sleep 1 && systemctl --user import-environment WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE && systemctl --user enable --now rotina-wallpaper.timer
exec-once = sleep 3 && ~/.local/bin/rotina-wallpaper
```

### Usando swww em vez de awww

Troque `awww` por `swww` no `bin/rotina-wallpaper` e no autostart.

## Personalizar a rotina

Tudo fica no `rotina.html`, no objeto `const D`:

- `days[0..6]` (seg..dom): cada dia é uma lista de `[inicioMin, fimMin, "Atividade"]`, em minutos desde 00:00. Por exemplo, `[480, 720, "Trabalho"]` vai de 08:00 a 12:00.
- `icons`: liga cada atividade a um SVG. O nome da atividade precisa ser **idêntico** à chave. Para trocar um ícone, copie o SVG "outline" de [tabler.io/icons](https://tabler.io/icons).
- `short`: nomes curtos usados na legenda.

Outras constantes:

- `const T`: paleta por horário (minuto + 7 cores: céu topo, água 1, água 2, crista, destaque, céu base, brilho).
- `GOLD` e `SAB_END`: tema e horário de fim do período dourado.

Para testar uma mudança na hora:

```bash
cp rotina.html ~/.local/share/rotina/rotina.html && ~/.local/bin/rotina-wallpaper
```

Você também pode abrir o `rotina.html` direto no navegador.

## Modos (pelo hash da URL)

| Hash | Efeito |
|---|---|
| `#wide` | layout 16:9 (o usado pelo script) |
| `#phone` | layout vertical 9:16, com legenda (bom para papel de parede de celular) |
| `-static` (ex.: `#wide-static`) | sem destaque, sem água e sem cores dinâmicas |

## Desinstalar

```bash
systemctl --user disable --now rotina-wallpaper.timer
rm -f ~/.local/bin/rotina-wallpaper ~/.config/systemd/user/rotina-wallpaper.{service,timer}
rm -rf ~/.local/share/rotina
```
