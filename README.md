# html-routine-wallpaper

Papel de parede dinâmico que mostra a rotina semanal (seg–dom, 05:00–00:00) ao vivo, sem atraso na virada de cada bloco. Ele é feito em **um único arquivo HTML** e pensado para Hyprland (testado no Omarchy).

![preview](docs/preview.png)

- O bloco atual fica destacado e uma linha marca a hora atual.
- A "água" no fundo baixa ao longo do dia, de 05:00 (cheia) até 00:00 (vazia).
- As cores do céu e da água mudam com o horário: amanhecer, manhã, meio-dia, tarde, pôr do sol e noite.
- Do pôr do sol de sexta até sábado às 18:00, os blocos e o fundo ficam dourados.
- Os ícones são monocromáticos, do [Tabler Icons](https://tabler.io/icons), e já vêm embutidos no HTML.

## Dois modos

| | **Ao vivo** (padrão) | **Screenshot** |
|---|---|---|
| Como | o próprio HTML roda na camada de fundo do Wayland (WebKitGTK + gtk4-layer-shell) | Chromium headless tira um screenshot a cada minuto e o `awww` aplica |
| Atraso | nenhum: o bloco atual e a linha da hora viram exatamente em :00 | ~1–2 s após a virada do minuto |
| CPU | ~0,3% (ondas paradas) · ~4–11% com ondas em movimento | ~0 entre minutos, pico de 1–2 s a cada minuto |
| RAM | ~300 MB por monitor | ~0 (só a imagem) |
| Dependências | `python-gobject` `gtk4` `gtk4-layer-shell` `webkitgtk-6.0` | `chromium` `jq` `awww` (ou `swww`) |

Números medidos num notebook com Intel UHD + RTX 4060 e dois monitores.

### Por que as ondas ficam paradas no modo ao vivo?

Qualquer animação contínua (inclusive CSS) faz o WebKit redesenhar e entregar a tela inteira a cada
quadro do monitor: isso custou 150–400% de CPU nos testes. Por isso, no modo ao vivo, o nível da
água, as cores e o céu mudam a cada minuto, e as ondas são deslocadas só nesse momento. Para ondas
em movimento, rode com `ROTINA_HASH=wide-live-fps1 rotina-live` (1 passo por segundo; `fps2` para 2…).

Em notebooks híbridos (Intel/AMD + NVIDIA), o `rotina-live` usa a GPU integrada (Mesa), que entrega os
quadros do WebKit gastando ~2,5× menos CPU. Só com NVIDIA, ele desliga o renderizador DMA-BUF do WebKit,
que nesse caso é mais leve.

## Instalação

No Arch:

```bash
sudo pacman -S python-gobject gtk4 gtk4-layer-shell webkitgtk-6.0   # modo ao vivo
sudo pacman -S chromium jq   # + awww (AUR) ou swww                  # modo screenshot
```

```bash
git clone https://github.com/Pyments/html-routine-wallpaper.git
cd html-routine-wallpaper
./install.sh                # modo ao vivo
./install.sh --screenshot   # ou: modo screenshot
```

| Arquivo | Destino | Modo |
|---|---|---|
| `rotina.html` | `~/.local/share/rotina/rotina.html` | ambos |
| `bin/rotina-live` | `~/.local/bin/rotina-live` | ao vivo |
| `bin/rotina-wallpaper` | `~/.local/bin/rotina-wallpaper` | screenshot |
| `systemd/rotina-wallpaper.{service,timer}` | `~/.config/systemd/user/` | screenshot |

### Iniciar com o Hyprland

Adicione ao `~/.config/hypr/autostart.conf` (ou ao `hyprland.conf`).

Modo ao vivo:

```ini
exec-once = ~/.local/bin/rotina-live
# No Omarchy, mate o swaybg, que desenha o papel de parede padrão:
exec-once = sleep 2 && pkill -x swaybg
```

O `rotina-live` abre uma janela por monitor (e se ajusta se um monitor for conectado ou removido)
e recarrega sozinho quando o `rotina.html` instalado muda.

Modo screenshot:

```ini
exec-once = awww-daemon
exec-once = sleep 2 && pkill -x swaybg
exec-once = sleep 1 && systemctl --user import-environment WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE && systemctl --user enable --now rotina-wallpaper.timer
exec-once = sleep 3 && ~/.local/bin/rotina-wallpaper
```

Para usar `swww` em vez de `awww`, troque o nome no `bin/rotina-wallpaper` e no autostart.

## Personalizar a rotina

Tudo fica no `rotina.html`, no objeto `const D`:

- `days[0..6]` (seg..dom): cada dia é uma lista de `[inicioMin, fimMin, "Atividade"]`, em minutos desde 00:00. Por exemplo, `[480, 720, "Trabalho"]` vai de 08:00 a 12:00.
- `icons`: liga cada atividade a um SVG. O nome da atividade precisa ser **idêntico** à chave. Para trocar um ícone, copie o SVG "outline" de [tabler.io/icons](https://tabler.io/icons).
- `short`: nomes curtos usados na legenda.

Outras constantes:

- `const T`: paleta por horário (minuto + 7 cores: céu topo, água 1, água 2, crista, destaque, céu base, brilho).
- `GOLD` e `SAB_END`: tema e horário de fim do período dourado.

Para aplicar uma mudança:

```bash
cp rotina.html ~/.local/share/rotina/rotina.html   # modo ao vivo recarrega sozinho
~/.local/bin/rotina-wallpaper                       # modo screenshot: gera a imagem na hora
```

Você também pode abrir o `rotina.html` direto no navegador.

## Modos (pelo hash da URL)

| Hash | Efeito |
|---|---|
| `#wide` | layout 16:9 (o usado pelo modo screenshot) |
| `#wide-live` | layout 16:9 otimizado para exibição contínua (usado pelo `rotina-live`); `-fps1`, `-fps2`… movem as ondas |
| `#phone` | layout vertical 9:16, com legenda (bom para papel de parede de celular) |
| `-static` (ex.: `#wide-static`) | sem destaque, sem água e sem cores dinâmicas |

## Desinstalar

```bash
pkill -f '/.local/bin/rotina-live'
systemctl --user disable --now rotina-wallpaper.timer
rm -f ~/.local/bin/rotina-live ~/.local/bin/rotina-wallpaper ~/.config/systemd/user/rotina-wallpaper.{service,timer}
rm -rf ~/.local/share/rotina
```
