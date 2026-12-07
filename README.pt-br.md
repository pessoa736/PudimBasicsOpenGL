# PudimBasicsGl - Pudim Basics OpenGL 

Uma biblioteca 2D mínima para Lua usando OpenGL. O PudimBasicsGl foca no essencial: **gestão de janelas**, **renderização 2D**, **texturas**, **input**, **áudio**, **texto**, **tempo** e **câmera**.

> [!WARNING]
> Este projeto está em estado *experimental*. APIs e funcionalidades podem mudar sem aviso — use com cautela.

## Sumário

- [Recursos](#recursos)
- [Compilação](#compilação)
- [Suporte LSP](#suporte-lsp)
- [Instalação via LuaRocks](#instalação-via-luarocks)
- [Logs](#logs)
- [Uso](#uso)
  - [Exemplo de Input](#exemplo-de-input)
  - [Exemplo de Áudio](#exemplo-de-áudio)
  - [Exemplo de Texto](#exemplo-de-texto)
- [Referência de API](#referência-de-api)
  - [pb.window](#pbwindow)
  - [pb.renderer](#pbrenderer)
  - [pb.texture](#pbtexture)
  - [pb.input](#pbinput)
  - [pb.audio](#pbaudio)
  - [pb.text](#pbtext)
  - [pb.shader](#pbshader)
  - [pb.studio](#pbstudio)
  - [pb.ui](#pbui)
  - [pb.time](#pbtime)
  - [pb.camera](#pbcamera)
  - [Formato de Cores](#formato-de-cores)
  - [Exemplo de Shader](#exemplo-de-shader)
- [Dependências](#dependências)
- [Compilando](#compilando)
  - [Linux](#linux)
  - [macOS (experimental)](#macos-experimental)
  - [Windows (MSYS2/MinGW)](#windows-msys2mingw)
- [Testes](#testes)
- [Scripts de Exemplo](#scripts-de-exemplo)
- [Ferramenta de linha de comando (pbgl)](#ferramenta-de-linha-de-comando-pbgl)
- [Troubleshooting](#troubleshooting)
- [Publicando uma versão](#publicando-uma-versão)
- [Créditos](#créditos)
- [Licença](#licença)

## Recursos

- **Janela**: Criação e gerenciamento de janelas OpenGL com VSync, fullscreen e suporte a redimensionamento
- **Renderer**: Desenho de primitivas 2D (pontos, linhas, retângulos, retângulos arredondados, círculos, arcos, triângulos, polígonos, gradientes), blend modes e render targets (desenhar numa textura)
- **Texturas**: Carregamento de imagens (PNG, JPG, BMP, etc.) e renderização com rotação, tint e suporte a sprites
- **Input**: Teclado, mouse e gamepads: teclas seguradas, "acabou de apertar/soltar" por frame, scroll, texto digitado em UTF-8 e input simulado para testes
- **Áudio**: Carregamento e reprodução de áudio (WAV, MP3, FLAC) com volume, pitch, pan, looping, seek, streaming para músicas longas e grupos de volume via [miniaudio](https://github.com/mackron/miniaudio)
- **Texto**: Carregamento de fontes TrueType (.ttf) e renderização de texto UTF-8 (com acentos: "ação", "pão", "você") com tamanho, cor e medição personalizáveis via [stb_truetype](https://github.com/nothings/stb)
- **Tempo**: Delta time, FPS e utilitários de tempo
- **Câmera**: Controles de câmera 2D (posição, zoom, rotação, look_at e conversão tela/mundo)
- **Shader**: Shaders GLSL customizados — compile de strings ou carregue de arquivos, defina uniforms (int, float, vec2-4, mat4), recarregue ao salvar
- **Studio**: Utilitários de arquivo (listar, criar pastas, copiar) e observação de arquivos para hot-reload
- **UI**: GUI imediata (painéis, labels, botões, sliders, checkboxes, campos de texto) com layout automático, foco por teclado e temas

## Compilação

A forma recomendada de instalar é via LuaRocks (veja abaixo). Para desenvolvimento local:

```bash
make
```

Isso cria `PudimBasicsGl.so`, um módulo Lua que você pode carregar com `require("PudimBasicsGl")`.

> Nota: em versões antigas era necessário iniciar o intérprete com `LD_PRELOAD=/usr/lib/libglfw.so.3 ./lua init.lua`. A biblioteca agora tenta carregar o `libglfw` automaticamente em tempo de execução quando disponível, então isso não deve ser mais necessário. Se houver problemas em ambientes específicos, consulte a seção de troubleshooting abaixo.

## Suporte LSP

As definições LSP (arquivo `PudimBasicsGl.lua`) agora são instaladas automaticamente com o pacote e o módulo tenta carregá-las quando disponíveis — isso permite que editores com `lua-language-server` mostrem autocompletar e tipos sem configuração adicional. Se preferir usar localmente no workspace, adicione `library/` ao caminho da `lua-language-server`:

```json
// .vscode/settings.json
{
    "Lua.workspace.library": ["./library"]
}
```

Ou copie `library/PudimBasicsGl.lua` para a pasta de addons global do `lua-language-server`.

## Instalação via LuaRocks

```bash
luarocks install pudimbasicsgl
```

Ou compile o checkout atual com o rockspec de desenvolvimento:

```bash
luarocks make rockspecs/pudimbasicsgl-scm-1.rockspec
```

O rockspec usa o build type `builtin` — o LuaRocks compila todos os `.c` diretamente em `.so` (Linux) ou `.dll` (Windows), sem precisar do makefile. O comando `make` só é necessário para desenvolvimento local.

## Logs

A biblioteca nunca escreve no stdout. Avisos e erros vão para o stderr; mais detalhes sob demanda:

```lua
pb.set_log_level("info")   -- "none" | "error" | "warn" (padrão) | "info" | "debug"
print(pb.get_log_level())
```

Ou use a variável de ambiente `PB_LOG_LEVEL`, por exemplo `PB_LOG_LEVEL=info lua jogo.lua` (mostra a versão do OpenGL e os assets carregados).

## Uso

```lua
local pb = require("PudimBasicsGl")

-- Cria uma janela
local window = pb.window.create(800, 600, "My App")
pb.renderer.init()

-- Carrega uma textura (opcional)
local texture = pb.texture.load("sprite.png")

-- Loop principal (você controla!)
while not pb.window.should_close(window) do
    pb.time.update()
    local dt = pb.time.delta()
    
    -- Sua lógica de jogo aqui
    
    -- Pega o tamanho atual da janela (lida com resize)
    local w, h = pb.window.get_size(window)
    
    -- Render
    pb.renderer.clear(0.1, 0.1, 0.15, 1.0)
    pb.renderer.begin(w, h)
    
    -- Desenha primitivas
    pb.renderer.rect_filled(100, 100, 50, 50, pb.renderer.colors.RED)
    pb.renderer.circle_filled(400, 300, 30, {r=0, g=1, b=0.5, a=1})
    pb.renderer.flush()  -- Flush de primitivas antes de texturas
    
    -- Desenha texturas
    if texture then
        texture:draw(200, 200)  -- Desenho simples
        texture:draw_rotated(400, 400, 64, 64, 45)  -- Rotacionado 45 graus
    end
    pb.texture.flush()
    
    pb.renderer.finish()
    
    pb.window.swap_buffers(window)
    pb.window.poll_events()
end

if texture then texture:destroy() end
pb.window.destroy(window)
```

### Exemplo de Input

```lua
-- Teclado
if pb.input.is_key_pressed(pb.input.KEY_W) then
    player.y = player.y - speed * dt
end
if pb.input.is_key_pressed(pb.input.KEY_ESCAPE) then
    break
end

-- Mouse
local mx, my = pb.input.get_mouse_position()
if pb.input.is_mouse_button_pressed(pb.input.MOUSE_LEFT) then
    -- trata clique
end
```

### Exemplo de Áudio

```lua
local music = pb.audio.load("music.mp3")
music:set_looping(true)
music:set_volume(0.8)
music:play()

-- Depois...
music:pause()
music:resume()
music:stop()
music:destroy()

pb.audio.set_master_volume(0.5)
pb.audio.shutdown()
```

### Exemplo de Texto

```lua
-- Carrega uma fonte TrueType a 32px
local font = pb.text.load("minha_fonte.ttf", 32)

-- Desenha texto (flush primitivas antes, shader diferente)
pb.renderer.flush()
font:draw("Olá, Mundo!", 100, 100, 1, 1, 1) -- texto branco
font:draw("Colorido!", 100, 150, {r=1, g=0.5, b=0, a=1}) -- texto laranja

-- Mede dimensões do texto
local w, h = font:measure("Olá, Mundo!")

-- Altera tamanho da fonte dinamicamente
font:set_size(48)

-- Flush texto antes de desenhar primitivas novamente
pb.text.flush()

-- Limpeza
font:destroy()
```

## Referência de API

### pb.window

| Função | Descrição |
|--------|-----------|
| `create(width, height, title)` | Cria uma janela (que vira a atual), retorna handle da janela |
| `destroy(window)` | Destroi a janela e libera recursos (dá para criar outra depois) |
| `should_close(window)` | Verifica se a janela deve fechar |
| `close(window)` | Sinaliza que a janela deve fechar |
| `swap_buffers(window)` | Apresenta o frame renderizado |
| `poll_events()` | Processa os eventos da janela e inicia um novo frame de input (chame uma vez por frame) |
| `get_size(window)` | Retorna as dimensões da janela |
| `get_framebuffer_size(window)` | Retorna o tamanho desenhável em pixels (maior que `get_size` em telas HiDPI) |
| `make_current(window)` | Faz desenho, input e UI apontarem para esta janela (várias janelas) |
| `is_current(window)` | Verifica se esta janela é a atual |
| `on_resize(window, fn)` | Chama `fn(largura, altura)` (pixels do framebuffer) após redimensionar; `nil` remove |
| `on_focus(window, fn)` | Chama `fn(focada)` quando a janela ganha/perde o foco |
| `set_size(window, w, h)` | Define as dimensões da janela |
| `set_title(window, title)` | Altera o título da janela |
| `get_handle(window)` | Retorna o handle nativo do GLFW |
| `set_vsync(window, enabled)` | Habilita/desabilita VSync |
| `get_vsync(window)` | Verifica se VSync está habilitado |
| `set_fullscreen(window, bool)` | Define fullscreen |
| `is_fullscreen(window)` | Verifica se está em fullscreen |
| `toggle_fullscreen(window)` | Alterna modo fullscreen |
| `get_position(window)` | Retorna posição da janela |
| `set_position(window, x, y)` | Define posição da janela |
| `focus(window)` | Dá foco na janela |
| `is_focused(window)` | Verifica se a janela tem foco |
| `set_resizable(window, bool)` | Habilita/desabilita redimensionamento |

**Várias janelas:** dá para ter mais de uma janela aberta. Desenho, `pb.input` e `pb.ui` sempre usam a janela *atual* (a última criada, ou a passada para `make_current`). As janelas compartilham texturas, fontes e shaders. Quando todas as janelas são destruídas, texturas e shaders ficam inválidos (`is_valid()` retorna `false` e desenhá-los não faz nada); fontes são reconstruídas automaticamente na próxima janela.

### pb.renderer

| Função | Descrição |
|--------|-----------|
| `init()` | Cria os objetos de GPU do renderer; retorna `true` ou `nil, erro` (opcional, também é feito sob demanda) |
| `clear(r, g, b, a)` | Limpa a tela com a cor |
| `begin(width, height)` | Inicia um batch de render 2D |
| `finish()` | Finaliza o batch de render |
| `flush()` | Faz flush sem terminar o batch |
| `pixel(x, y, color)` | Desenha um ponto |
| `line(x1, y1, x2, y2, color)` | Desenha uma linha |
| `rect(x, y, w, h, color)` | Desenha contorno de retângulo |
| `rect_filled(x, y, w, h, color)` | Desenha retângulo preenchido |
| `circle(x, y, radius, color)` | Desenha contorno de círculo |
| `circle_filled(x, y, radius, color)` | Desenha círculo preenchido |
| `triangle(...)` | Desenha contorno de triângulo |
| `triangle_filled(...)` | Desenha triângulo preenchido |
| `set_point_size(size)` / `get_point_size()` | Define/retorna o tamanho dos pontos de `pixel` |
| `set_line_width(width)` / `get_line_width()` | Define/retorna a largura de linhas e contornos (qualquer largura, desenhada com triângulos) |
| `color(r, g, b, a)` | Cria uma tabela de cor (floats 0.0-1.0 ou hex) |
| `color255(r, g, b, a)` | Cria uma tabela de cor a partir de inteiros 0-255 |
| `color_unpack(color)` | Desempacota Color → r, g, b, a (0.0-1.0) |
| `set_clear_color(r, g, b, a?)` | Define o estado da cor de limpeza do OpenGL |
| `enable_depth_test(enabled)` | Habilita/desabilita depth test do OpenGL |
| `enable_blend(enabled)` | Atalho para `set_blend_mode("alpha")` / `set_blend_mode("none")` |
| `set_blend_mode(modo)` / `get_blend_mode()` | `"alpha"` (padrão), `"add"`, `"multiply"`, `"premultiplied"`, `"none"` |
| `polyline(pontos, cor)` | Linha aberta por `{x1, y1, x2, y2, ...}` (ou `{{x, y}, ...}`) |
| `polygon(pontos, cor)` / `polygon_filled(pontos, cor)` | Contorno / preenchimento de polígono (côncavos funcionam) |
| `rect_rounded(x, y, w, h, raio, cor)` / `rect_rounded_filled(...)` | Retângulo arredondado |
| `arc(cx, cy, raio, inicio_graus, fim_graus, cor)` / `arc_filled(...)` | Arco / fatia (0° = direita, sentido horário) |
| `set_target(textura\|nil)` / `get_target()` | Desenha numa textura (render target); `nil` volta para a janela |
| `set_viewport(x, y, width, height)` | Define o viewport do OpenGL |
| `get_info()` | Retorna tabela com info OpenGL (`version`, `renderer`, `vendor`, `glsl_version`) |
| `read_pixel(x, y, screen_height)` | Lê um pixel do framebuffer (retorna r, g, b, a) |
| `colors.WHITE`, `colors.RED`, etc. | Cores pré-definidas |

Coordenadas e tamanhos aceitam valores fracionários (precisão sub-pixel), então movimento com câmera ou `dt` fica suave.

### pb.texture

| Função | Descrição |
|--------|-----------|
| `load(filepath)` | Carrega textura de arquivo (PNG, JPG, BMP, TGA) |
| `create(w, h, data?)` | Cria textura com dados RGBA opcionais |
| `create_target(w, h)` | Cria uma textura vazia para desenhar nela (`renderer.set_target`) |
| `flush()` | Faz flush de desenhos de textura pendentes |

#### Métodos da Texture

| Método | Descrição |
|--------|-----------|
| `texture:draw(x, y, w?, h?)` | Desenha na posição |
| `texture:draw_tinted(x, y, w, h, r, g, b, a?)` | Desenha com tint |
| `texture:draw_rotated(x, y, w, h, angle)` | Desenha rotacionado (graus) |
| `texture:draw_ex(x, y, w, h, angle, ox, oy, r, g, b, a?)` | Desenho com controle total |
| `texture:draw_region(x, y, w, h, sx, sy, sw, sh)` | Desenha região de sprite sheet |
| `texture:draw_region_ex(...)` | Região com rotação/tint |
| `texture:get_size()` | Retorna largura e altura |
| `texture:get_width()` | Retorna largura |
| `texture:get_height()` | Retorna altura |
| `texture:destroy()` | Libera recursos da textura |
| `texture:is_valid()` | `false` depois de `destroy()` ou quando todas as janelas foram fechadas |
| `texture:is_target()` | `true` para render targets |
| `texture:set_filter("nearest"\|"linear")` | Escala pixel art ou suave |
| `texture:set_wrap("clamp"\|"repeat"\|"mirror")` | O que aparece com UVs fora de 0..1 |
| `texture:draw_quad(pontos, uvs?, r?, g?, b?, a?)` | Desenha quaisquer 4 cantos com quaisquer UVs |

Exemplo de render target (jogo em baixa resolução escalado para a janela):

```lua
local tela = pb.texture.create_target(320, 180)
tela:set_filter("nearest")
-- a cada frame
pb.renderer.begin(w, h)
pb.renderer.set_target(tela)
pb.renderer.clear(0, 0, 0, 0)
desenhar_mundo()                 -- desenhado em 320x180
pb.renderer.set_target(nil)
tela:draw(0, 0, w, h)            -- escalado para a janela
pb.renderer.finish()
```

### pb.input

| Função | Descrição |
|--------|----------|
| `is_key_pressed(key)` | Verifica se uma tecla está pressionada |
| `is_key_released(key)` | Verifica se uma tecla não está pressionada |
| `is_mouse_button_pressed(button)` | Verifica se um botão do mouse está pressionado |
| `get_mouse_position()` | Retorna posição do cursor (x, y) |
| `set_mouse_position(x, y)` | Define posição do cursor |
| `set_cursor_visible(visible)` | Mostra/esconde o cursor |
| `set_cursor_locked(locked)` | Trava/destrava cursor (estilo FPS) |
| `is_key_just_pressed(key)` / `is_key_just_released(key)` | `true` só no frame em que a tecla desceu / subiu |
| `is_key_repeated(key)` | Desceu ou foi repetida pelo sistema neste frame |
| `is_mouse_button_just_pressed(b)` / `is_mouse_button_just_released(b)` | Igual, para botões do mouse |
| `get_scroll()` | Movimento da roda/touchpad neste frame (dx, dy) |
| `get_text()` | Texto UTF-8 digitado neste frame |
| `inject_key`, `inject_mouse_button`, `inject_mouse_position`, `inject_scroll`, `inject_text` | Simulam input (testes, replays, controles na tela) |
| `get_gamepads()` | Ids dos gamepads conectados (a partir de 1) |
| `is_gamepad_connected(id)` / `get_gamepad_name(id)` | Informações do gamepad |
| `get_gamepad_axis(id, eixo)` | Valor de analógico/gatilho (-1..1) |
| `is_gamepad_button_pressed(id, b)` / `_just_pressed` / `_just_released` | Botões do gamepad |

Um frame é o intervalo entre duas chamadas de `pb.window.poll_events()`, então chame-a uma vez por frame.

#### Constantes de Tecla

`KEY_A` a `KEY_Z`, `KEY_0` a `KEY_9`, `KEY_F1` a `KEY_F12`, `KEY_SPACE`, `KEY_ESCAPE`, `KEY_ENTER`, `KEY_KP_ENTER`, `KEY_TAB`, `KEY_BACKSPACE`, `KEY_DELETE`, `KEY_INSERT`, `KEY_HOME`, `KEY_END`, `KEY_PAGE_UP`, `KEY_PAGE_DOWN`, `KEY_UP`, `KEY_DOWN`, `KEY_LEFT`, `KEY_RIGHT`, `KEY_LEFT_SHIFT`, `KEY_RIGHT_SHIFT`, `KEY_LEFT_CTRL`, `KEY_RIGHT_CTRL`, `KEY_LEFT_ALT`, `KEY_RIGHT_ALT`, `KEY_LEFT_SUPER`, `KEY_RIGHT_SUPER`

#### Constantes de Mouse e Gamepad

`MOUSE_LEFT`, `MOUSE_RIGHT`, `MOUSE_MIDDLE`, `MOUSE_4`, `MOUSE_5`

`GAMEPAD_A`, `GAMEPAD_B`, `GAMEPAD_X`, `GAMEPAD_Y` (apelidos `GAMEPAD_CROSS`, `GAMEPAD_CIRCLE`, `GAMEPAD_SQUARE`, `GAMEPAD_TRIANGLE`), `GAMEPAD_LEFT_BUMPER`, `GAMEPAD_RIGHT_BUMPER`, `GAMEPAD_BACK`, `GAMEPAD_START`, `GAMEPAD_GUIDE`, `GAMEPAD_LEFT_THUMB`, `GAMEPAD_RIGHT_THUMB`, `GAMEPAD_DPAD_UP/RIGHT/DOWN/LEFT`, `GAMEPAD_AXIS_LEFT_X/LEFT_Y/RIGHT_X/RIGHT_Y/LEFT_TRIGGER/RIGHT_TRIGGER`

### pb.audio

| Função | Descrição |
|--------|----------|
| `load(filepath, opcoes?)` | Carrega arquivo de áudio (WAV, MP3, FLAC), retorna Sound. `opcoes = { stream = true, group = g }` |
| `new_group()` | Cria um grupo de volume (ex.: música / efeitos) com `set_volume`, `get_volume`, `pause`, `resume`, `is_paused`, `destroy` |
| `set_master_volume(volume)` | Define volume master (0.0–2.0) |
| `get_master_volume()` | Retorna volume master atual |
| `shutdown()` | Encerra o engine de áudio |

#### Métodos do Sound

| Método | Descrição |
|--------|----------|
| `sound:play()` | Toca do início |
| `sound:stop()` | Para e rebobina |
| `sound:pause()` | Pausa na posição atual |
| `sound:resume()` | Retoma de onde pausou |
| `sound:is_playing()` | Verifica se está tocando |
| `sound:set_looping(bool)` | Habilita/desabilita loop |
| `sound:is_looping()` | Verifica se está em loop |
| `sound:set_volume(vol)` | Define volume (0.0 = mudo, 1.0 = normal) |
| `sound:get_volume()` | Retorna volume atual |
| `sound:set_pitch(pitch)` | Define pitch (1.0 = normal, 0.5 = lento, 2.0 = rápido) |
| `sound:get_pitch()` | Retorna pitch atual |
| `sound:set_pan(pan)` / `sound:get_pan()` | Posição estéreo (-1 esquerda, 0 centro, 1 direita) |
| `sound:get_duration()` / `sound:get_position()` | Duração e posição em segundos |
| `sound:seek(segundos)` | Pula para uma posição |
| `sound:is_streamed()` | Carregado com `stream = true` |
| `sound:destroy()` | Libera recursos do som |

### pb.text

| Função | Descrição |
|--------|-----------|
| `load(filepath, size?)` | Carrega fonte TrueType (.ttf) no tamanho em pixels (padrão 24), retorna Font |
| `flush()` | Faz flush de desenhos de texto pendentes |

#### Métodos da Font

| Método | Descrição |
|--------|-----------|
| `font:draw(text, x, y, color)` | Desenha texto UTF-8 na posição com cor (latim com acentos, `€`, travessões e aspas; outros caracteres aparecem como `?`) |
| `font:measure(text)` | Retorna largura e altura do texto sem desenhar |
| `font:set_size(size)` | Altera tamanho da fonte (re-rasteriza atlas) |
| `font:get_size()` | Retorna tamanho atual da fonte em pixels |
| `font:get_line_height()` | Retorna altura da linha em pixels |
| `font:destroy()` | Libera recursos da fonte |

A ordem entre primitivas, texturas e texto é preservada automaticamente (o batch anterior é desenhado quando o tipo muda).

### pb.shader

| Função | Descrição |
|--------|-----------|
| `create(vertex_src, fragment_src)` | Compila shader de strings GLSL, retorna Shader |
| `load(vertex_path, fragment_path)` | Carrega e compila shader de arquivos, retorna Shader (aceita `shader:reload()` e `shader:reload_if_changed()`) |
| `unuse()` | Volta aos shaders internos |

#### Métodos do Shader

| Método | Descrição |
|--------|-----------|
| `shader:use()` | Desenha primitivas e texturas com este shader até `unuse()` |
| `shader:unuse()` | Volta aos shaders internos |
| `shader:set_int(name, value)` | Define um uniform inteiro |
| `shader:set_float(name, value)` | Define um uniform float |
| `shader:set_vec2(name, x, y)` | Define um uniform vec2 |
| `shader:set_vec3(name, x, y, z)` | Define um uniform vec3 |
| `shader:set_vec4(name, x, y, z, w)` | Define um uniform vec4 |
| `shader:set_mat4(name, {m1..m16})` | Define um uniform mat4 (16 floats, column-major) |
| `shader:get_id()` | Retorna o ID do programa OpenGL |
| `shader:is_valid()` | Verifica se o shader compilou com sucesso |
| `shader:reload()` | Recompila a partir dos arquivos (só para `shader.load`); se der erro, mantém o programa antigo |
| `shader:reload_if_changed()` | `true` se os arquivos mudaram e recompilou, `false` se nada mudou, `nil, erro` se a edição não compila |
| `shader:destroy()` | Libera recursos GPU do shader |

### pb.studio

| Função | Descrição |
|--------|-----------|
| `list_dir(caminho)` | Lista os nomes dos arquivos de um diretório |
| `get_file_modified_time(caminho)` | Data de modificação (segundos) |
| `copy_file(origem, destino)` | Copia um arquivo |
| `make_dir(caminho)` | Cria um diretório e os pais que faltarem |
| `exists(caminho)` | `true/false` e `"file"` ou `"directory"` |
| `watch(caminhos)` | Observa arquivos/pastas: `watcher:poll()` devolve os arquivos alterados desde a última chamada |

### pb.ui

GUI imediata. Chame `set_font` antes do primeiro frame e `pb.window.poll_events()` uma vez por frame.

| Função | Descrição |
|--------|-----------|
| `set_font(font)` | Fonte usada pelos widgets (`nil` limpa) |
| `begin_frame()` / `end_frame()` | Início e fim de um frame de UI |
| `label(texto, x?, y?, cor)` | Texto |
| `panel(titulo, x, y, w, h)` | Painel com barra de título; retorna a área de conteúdo (x, y, w, h) |
| `button(id, label, x?, y?, w?, h?, cor?)` | Botão (retorna `true` ao clicar ou com Enter/Espaço em foco) |
| `slider(id, label, x, y, w, h, valor, min, max)` | Slider (retorna o valor; setas mexem quando em foco) |
| `checkbox(id, label, marcado, x?, y?, tamanho?)` | Checkbox (retorna o novo estado) |
| `text_input(id, texto, x?, y?, w?, h?)` | Campo de texto (retorna texto, mudou, enviado) |
| `begin_layout(x?, y?, w?, opcoes?)` / `end_layout()` | Layout automático em coluna/linha; widgets sem coordenadas ocupam o próximo espaço |
| `layout_next(w?, h?)` / `spacer(tamanho?)` | Reserva um espaço / adiciona espaço vazio |
| `get_focus()` / `set_focus(id)` / `wants_keyboard()` | Foco do teclado (Tab, Shift+Tab, Enter/Espaço, setas, Esc) |
| `set_theme(t)` / `get_theme()` | Cores, espaçamentos e `corner_radius` |

Todo widget também aceita uma tabela de opções:

```lua
local x, y, w = pb.ui.panel("Configurações", 20, 20, 260, 200)
pb.ui.begin_layout(x, y, w)
volume = pb.ui.slider{ id = "vol", label = "Volume", value = volume }
mudo = pb.ui.checkbox{ id = "mudo", label = "Mudo", checked = mudo }
nome = pb.ui.text_input{ id = "nome", text = nome, placeholder = "Seu nome" }
pb.ui.begin_layout(nil, nil, nil, { direction = "row", columns = 2 })
if pb.ui.button("ok", "OK") then aplicar() end
if pb.ui.button("cancelar", "Cancelar") then fechar() end
pb.ui.end_layout()
pb.ui.end_layout()
```

### pb.time

| Função | Descrição |
|--------|-----------|
| `update()` | Atualiza o sistema de tempo (chamar por frame) |
| `delta()` | Tempo desde o último frame |
| `get()` | Tempo total desde a inicialização |
| `fps()` | FPS atual |
| `sleep(seconds)` | Sleep (busy-wait) |

### pb.camera

| Função | Descrição |
|--------|-----------|
| `set_position(x, y)` | Define offset da câmera (0,0 = sem offset) |
| `get_position()` | Retorna posição da câmera → x, y |
| `move(dx, dy)` | Move a câmera por um delta |
| `set_zoom(zoom)` | Define nível de zoom (1.0 = normal, >1 = zoom in) |
| `get_zoom()` | Retorna nível de zoom atual |
| `set_rotation(angle)` | Define rotação em graus |
| `get_rotation()` | Retorna rotação em graus |
| `look_at(x, y, sw, sh)` | Centraliza câmera em ponto do mundo |
| `reset()` | Reseta para padrões (pos=0,0  zoom=1  rot=0) |
| `screen_to_world(sx, sy)` | Converte coordenadas tela → mundo |
| `world_to_screen(wx, wy)` | Converte coordenadas mundo → tela |

### Formato de Cores

Cores podem ser passadas como:
- Tabela: `{r=1.0, g=0.5, b=0.0, a=1.0}`
- Valores individuais: `r, g, b, a` (alpha opcional, padrão 1.0)

### Exemplo de Shader

```lua
-- Enquanto ativo, um shader customizado substitui o shader interno
-- de primitivas e texturas (o texto continua com o interno).
local vs = [[
#version 330 core
layout(location = 0) in vec2 aPos;    // posição em pixels
layout(location = 1) in vec4 aColor;  // cor do vértice
uniform mat4 projection;              // preenchida pelo renderer (respeita câmera/UI)
out vec4 vColor;
void main() { vColor = aColor; gl_Position = projection * vec4(aPos, 0.0, 1.0); }
]]
local fs = [[
#version 330 core
in vec4 vColor;
out vec4 FragColor;
uniform float uTime;
void main() { FragColor = vColor * vec4(sin(uTime)*0.5+0.5, 0.3, 0.8, 1.0); }
]]

local shader = assert(pb.shader.create(vs, fs))
shader:use()                                -- desenha o que estava pendente antes
shader:set_float("uTime", pb.time.get())
pb.renderer.rect_filled(0, 0, 200, 200, 1, 1, 1, 1)   -- desenhado com o shader
shader:unuse()                              -- volta ao shader interno
shader:destroy()
```

Layout de vértices que um shader customizado recebe:

| Desenho | Atributos | Uniforms preenchidas (se declaradas) |
|---------|------------|----------------------------------|
| Primitivas | `0: vec2 aPos`, `1: vec4 aColor` | `mat4 projection`, `float pointSize` |
| Texturas | `0: vec2 aPos`, `1: vec2 aTexCoord`, `2: vec4 aColor` | `mat4 projection`, `sampler2D textureSampler` |

## Dependências

- GLFW3
- OpenGL 3.3+
- Lua 5.4 ou 5.5

## Compilando

### Linux

```bash
make
```

O `makefile` detecta automaticamente sua versão do Lua. Para compilar para uma versão específica:

```bash
make LUA_VERSION=5.4   # Força Lua 5.4
make LUA_VERSION=5.5   # Força Lua 5.5
```

### macOS (experimental)

```bash
brew install glfw lua pkgconf
make
```

O suporte a macOS é compilado e testado no CI sem display; relate problemas.

### Windows (MSYS2/MinGW)

1. Instale o MSYS2 e abra o terminal UCRT64
2. Instale as dependências:
```bash
pacman -S make mingw-w64-ucrt-x86_64-gcc mingw-w64-ucrt-x86_64-glfw mingw-w64-ucrt-x86_64-lua
```
3. Compile:
```bash
make
```

Isso cria `PudimBasicsGl.dll`. Use com:
```lua
-- Windows
package.cpath = ".\\?.dll;" .. package.cpath
local pb = require("PudimBasicsGl")
```

## Testes

```bash
make test            # compila e roda tests/test_*.lua (precisa de display)
./run_tests.sh       # o mesmo, iniciando Xvfb sozinho em Linux sem display
./run_tests.sh render              # só arquivos cujo nome contém "render"
PB_TEST_NO_WINDOW=1 make test      # só os testes que não precisam de janela OpenGL
make test LUA=lua5.4               # escolhe o interpretador
```

Cada `tests/test_*.lua` é um script independente que usa `tests/helper.lua`; os testes de renderização desenham e conferem o resultado com `renderer.read_pixel`. O CI roda a suíte completa no Linux (Lua 5.4 e 5.5, sob Xvfb), compila o rockspec de desenvolvimento do LuaRocks e roda os testes sem janela no Windows (MSYS2) e no macOS.

Para compilar o checkout atual via LuaRocks: `luarocks make rockspecs/pudimbasicsgl-scm-1.rockspec`.

## Scripts de Exemplo

- `examples/main.lua` - Demo básico de render
- `examples/minimal.lua` - Exemplo mínimo
- `examples/texture_demo.lua` - Carregamento e desenho de texturas
- `examples/window_demo.lua` - Demonstração de VSync e funcionalidades de janela
- `examples/input_demo.lua` - Demo de input de teclado e mouse
- `examples/audio_demo.lua` - Demo de carregamento e reprodução de áudio
- `examples/oop_demo.lua` - Demo com estilo orientado a objetos
- `examples/text_demo.lua` - Demo de renderização de texto e carregamento de fontes
- `examples/camera_demo.lua` - Demo de câmera 2D: pan, zoom, rotação e conversão de coordenadas
- `examples/shader_demo.lua` - Shader GLSL customizado com efeito de onda de cor animada
- `examples/ui_demo.lua` - Layout de UI, campo de texto, checkbox, foco e temas, além de render target, blend modes e polígonos
- `examples/api_reference.lua` - Exemplo completo de referência da API

## Ferramenta de linha de comando (pbgl)

Uma pequena CLI chamada `pbgl` é instalada com o rock (Linux, macOS e Windows):

- `pbgl new <nome>`: cria um projeto. O `main.lua` abre a janela e roda o loop; o `game.lua` guarda o seu jogo e é **recarregado quando você salva**, mostrando erros sem fechar a janela. Também cria `assets/` e um `.luarc.json` para autocompletar.
- `pbgl run [pasta|arquivo.lua]`: roda um projeto (o `main.lua` dele) a partir da própria pasta.
- `pbgl show-examples`: copia os exemplos para `./demos/`.
- `pbgl version`: mostra `PudimBasicsGl.VERSION`.

```bash
pbgl new meujogo
pbgl run meujogo
```

Certifique-se de que `~/.luarocks/bin` está no seu PATH para poder chamar `pbgl` diretamente:

```bash
export PATH="$HOME/.luarocks/bin:$PATH"
```

## Troubleshooting

- Teste rápido: rode `./run_tests.sh preload`. O teste `tests/test_preload.lua` tenta criar uma janela 1x1 sem precisar de `LD_PRELOAD`. Em ambientes sem display o script tenta usar `Xvfb` automaticamente.
- Se o teste falhar, execute manualmente para coletar informações:
  - `ldd ./PudimBasicsGl.so` — mostra dependências dinâmicas
  - `ldd /usr/lib/libglfw.so.3` — verifica se o GLFW está instalado e resolvível
  - Tente executar com `LD_PRELOAD=/usr/lib/libglfw.so.3 lua examples/main.lua` como fallback (modo de diagnóstico somente).
- CI: há um workflow de GitHub Actions (`.github/workflows/ci.yml`) que roda `make test` sob Xvfb no Ubuntu (Lua 5.4 e 5.5) e os testes sem janela no Windows e macOS; use-o como referência para configurar runners ou debug remoto.

Se você ainda tiver problemas em uma distribuição específica, cole a saída de `make test` e eu ajudo a diagnosticar.
## Publicando uma versão

Veja o [CHANGELOG.md](CHANGELOG.md). As versões seguem `MAJOR.MINOR.PATCH-REVISÃO` (SemVer + revisão do LuaRocks).

1. Renomeie `## [Unreleased]` no `CHANGELOG.md` para `## [X.Y.Z] - data`.
2. `lua scripts/new_release.lua X.Y.Z-1` cria `rockspecs/pudimbasicsgl-X.Y.Z-1.rockspec` a partir do rockspec de desenvolvimento.
3. Faça o commit e depois `git tag vX.Y.Z-1 && git push origin master vX.Y.Z-1`.

O workflow `Release` testa a tag, cria o release no GitHub com o `.src.rock` anexado e envia para o LuaRocks quando o secret `LUAROCKS_API_KEY` está configurado.

## Créditos

- Arquivo de áudio de exemplo (`examples/example.mp3`) do [file-examples.com](https://file-examples.com/index.php/sample-audio-files/sample-mp3-download/) — usado apenas para testes/demonstração.
- [miniaudio](https://github.com/mackron/miniaudio) — biblioteca de áudio single-header por David Reid (domínio público / MIT-0).
- [stb_image](https://github.com/nothings/stb) — carregador de imagens single-header por Sean Barrett (domínio público / MIT).
- [stb_truetype](https://github.com/nothings/stb) — rasterizador de fontes TrueType single-header por Sean Barrett (domínio público / MIT).
- [GLAD](https://glad.dav1d.de/) — gerador de loader OpenGL.

## Licença

MIT
