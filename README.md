# html-routine-wallpaper

Papel de parede dinâmico que mostra a rotina semanal (seg–dom, 05:00–00:00) ao vivo, sem atraso na virada de cada bloco. Ele é feito em **um único arquivo HTML** e pensado para Hyprland (testado no Omarchy).

![preview](docs/preview.png)

- O bloco atual fica destacado e uma linha marca a hora atual.
- A "água" no fundo baixa ao longo do dia, de 05:00 (cheia) até 00:00 (vazia).
- As cores do céu e da água mudam com o horário: amanhecer, manhã, meio-dia, tarde, pôr do sol e noite.
- Do pôr do sol de sexta até sábado às 18:00, os blocos e o fundo ficam dourados.
- Os ícones são monocromáticos, do [Tabler Icons](https://tabler.io/icons), e já vêm embutidos no HTML.

## Três modos

| | **Qt WebEngine** (padrão) | **WebKitGTK** | **Screenshot** |
|---|---|---|---|
| Programa | `rotina-live-qt` (C++/QML, compilado) | `rotina-live` (Python) | `rotina-wallpaper` + timer systemd |
| Motor | Chromium, via Qt WebEngine | WebKit | Chromium headless → imagem → `awww` |
| Atraso | nenhum | nenhum | ~1–2 s após a virada do minuto |
| CPU, ondas paradas (`#wide-live`) | ~0–1% | ~0,3% | ~0 entre minutos (pico de 1–2 s/min) |
| CPU, ondas a 15 passos/s (`-fps15`) | **~8%** | inviável | — |
| CPU, animação CSS contínua (`-smooth`) | ~22% | 150–390% | — |
| RAM | ~330–400 MB (2 monitores) | ~580 MB | ~0 |
| Dependências (Arch) | `qt6-webengine` `layer-shell-qt` + `g++` `make` | `python-gobject` `gtk4` `gtk4-layer-shell` `webkitgtk-6.0` | `chromium` `jq` `awww`/`swww` |

Medido num notebook com RTX 4060 e dois monitores a 165 Hz (2560x1440 e 1920x1080).

### Como o modo Qt funciona

1. `rotina-live-qt` define `QT_WAYLAND_SHELL_INTEGRATION=layer-shell`: as janelas do processo viram
   superfícies **layer-shell** em vez de janelas comuns. O Hyprland as desenha na camada `background`,
   abaixo de tudo, e elas não aparecem na lista de janelas nem recebem foco.
2. Um QML embutido cria, com um `Instantiator`, uma `Window` por monitor. As propriedades
   `LayerShell.Window.*` (camada, monitor, âncoras nos 4 lados, sem teclado, `exclusionZone: -1`)
   precisam ser aplicadas antes de a superfície existir, por isso ficam no QML e não no C++.
3. Dentro de cada janela há um `WebEngineView` (Chromium) carregando
   `~/.local/share/rotina/rotina.html#wide-live-fps15`, com mouse desativado, sem WebGL e sem plugins.
4. O HTML faz o resto: o JavaScript redesenha a grade e a água na virada exata de cada minuto; as ondas
   andam por uma animação CSS em degraus (15 passos/s), que roda no compositor do Chromium, sem JS.
5. Em NVIDIA com `nvidia_drm.modeset=1`, o programa liga o `QTWEBENGINE_FORCE_USE_GBM=1`, para que os
   quadros do Chromium cheguem ao Qt como texturas na GPU, sem cópia pela CPU (~40% menos CPU na
   animação). Para desligar: `QTWEBENGINE_FORCE_USE_GBM=0`.
6. Ele também recarrega a página quando o HTML instalado muda e recria as janelas quando um monitor é
   conectado ou removido.
7. **Coleta de lixo forçada:** numa webview de papel de parede (quase sempre coberta por janelas), o
   Chromium praticamente não roda o coletor de lixo sozinho, e qualquer atividade da página acumula
   memória sem limite: a primeira versão chegou a ~17 GB em 5 horas. O programa inicia o Chromium com
   `--js-flags=--expose-gc`, e a página chama `gc()` a cada minuto. Com isso a memória fica estável
   (~240 MB nos renderizadores, 2 monitores).

Para trocar o modo das ondas, defina `ROTINA_HASH` no autostart:

```ini
exec-once = ROTINA_HASH=wide-live ~/.local/bin/rotina-live-qt          # ondas mudam só a cada minuto (~0%)
exec-once = ROTINA_HASH=wide-live-smooth ~/.local/bin/rotina-live-qt   # animação contínua (~22%)
```

### Ao fazer outros wallpapers HTML com esse programa

- Chame `if (typeof gc === 'function') gc();` periodicamente (ex.: a cada minuto), senão a memória cresce.
- Para movimento, prefira animações CSS (`transform`/`opacity`, ou `steps(N)` para limitar a taxa) a
  mudar estilos por JS várias vezes por segundo: o JS a 15/s gerava ~110 MB/min de lixo.
- Evite `backdrop-filter`/`filter: blur` sobre áreas que se mexem.

### Por que não animar sempre a 60+ fps?

O custo de uma webview no fundo é por quadro: cada quadro precisa ser composto e entregue ao Hyprland.
Uma animação CSS contínua roda na taxa do monitor (165 Hz aqui, nos dois monitores). No WebKitGTK isso
custou 150–390% de CPU, e no Chromium/Qt ~22%. Mover as ondas 15 vezes por segundo mantém o movimento
com cerca de um terço do custo.

## Instalação

```bash
git clone https://github.com/Pyments/html-routine-wallpaper.git
cd html-routine-wallpaper

sudo pacman -S --needed qt6-webengine layer-shell-qt gcc make pkgconf
./install.sh                # Qt WebEngine (padrão)

# alternativas:
./install.sh --webkit       # WebKitGTK: sudo pacman -S python-gobject gtk4 gtk4-layer-shell webkitgtk-6.0
./install.sh --screenshot   # imagem por minuto: sudo pacman -S chromium jq  (+ awww do AUR, ou swww)
```

> **Omarchy:** se o `pacman` der 404 no `layer-shell-qt` (mirror do Omarchy desatualizado), instale a
> versão que o seu índice pede direto do arquivo do Arch, por exemplo:
> `sudo pacman -U https://archive.archlinux.org/packages/l/layer-shell-qt/layer-shell-qt-6.8.0-1-x86_64.pkg.tar.zst`
> (ou rode `omarchy-update` antes).

| Arquivo | Destino | Modo |
|---|---|---|
| `rotina.html` | `~/.local/share/rotina/rotina.html` | todos |
| `src/rotina-live-qt.cpp` → `bin/rotina-live-qt` | `~/.local/bin/rotina-live-qt` | Qt |
| `bin/rotina-live` | `~/.local/bin/rotina-live` | WebKitGTK |
| `bin/rotina-wallpaper`, `systemd/*` | `~/.local/bin/`, `~/.config/systemd/user/` | screenshot |

### Iniciar com o Hyprland

Em `~/.config/hypr/autostart.conf` (ou no `hyprland.conf`):

```ini
exec-once = ~/.local/bin/rotina-live-qt
# No Omarchy, mate o swaybg, que desenha o papel de parede padrão:
exec-once = sleep 2 && pkill -x swaybg
```

Para o modo WebKitGTK, troque por `~/.local/bin/rotina-live`. Para o modo screenshot:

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
cp rotina.html ~/.local/share/rotina/rotina.html   # modos ao vivo recarregam sozinhos
~/.local/bin/rotina-wallpaper                       # modo screenshot: gera a imagem na hora
```

Você também pode abrir o `rotina.html` direto no navegador.

## Modos (pelo hash da URL)

| Hash | Efeito |
|---|---|
| `#wide` | layout 16:9 (o usado pelo modo screenshot) |
| `#wide-live` | layout 16:9 otimizado para exibição contínua: sem blur, ondas mudam a cada minuto |
| `#wide-live-fpsN` | idem, ondas andam N vezes por segundo (padrão do `rotina-live-qt`: `fps15`) |
| `#wide-live-smooth` | idem, ondas com animação CSS contínua |
| `#phone` | layout vertical 9:16, com legenda (bom para papel de parede de celular) |
| `-static` (ex.: `#wide-static`) | sem destaque, sem água e sem cores dinâmicas |

## Desinstalar

```bash
pkill -f '/.local/bin/rotina-live'   # mata rotina-live e rotina-live-qt
systemctl --user disable --now rotina-wallpaper.timer
rm -f ~/.local/bin/rotina-live-qt ~/.local/bin/rotina-live ~/.local/bin/rotina-wallpaper ~/.config/systemd/user/rotina-wallpaper.{service,timer}
rm -rf ~/.local/share/rotina
```
