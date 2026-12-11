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
  - [Loop principal com pb.run](#loop-principal-com-pbrun)
  - [Exemplo de Input](#exemplo-de-input)
  - [Exemplo de Áudio](#exemplo-de-áudio)
  - [Exemplo de Texto](#exemplo-de-texto)
- [Referência de API](#referência-de-api)
  - [pb](#pb)
  - [pb.window](#pbwindow)
  - [pb.renderer](#pbrenderer)
  - [pb.texture](#pbtexture)
  - [pb.input](#pbinput)
  - [pb.audio](#pbaudio)
  - [pb.text](#pbtext)
  - [pb.shader](#pbshader)
  - [pb.math](#pbmath)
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

`luals-addon/` é um addon para o [lua-language-server](https://luals.github.io/) (extensão "Lua" do VS Code, Neovim, Zed...). Ele dá autocompletar, checagem de tipos e um **hover que mostra o conteúdo de cada objeto**: os métodos de uma `Texture` ou `Window`, os campos de `Color` ou da tabela que `renderer.get_info()` retorna, e o valor de cada constante (`pb.input.KEY_SPACE = 32`).

Para ativá-lo em todo projeto que faz `require("PudimBasicsGl")` (`settings.json` do usuário no VS Code):

```jsonc
{
    "Lua.workspace.userThirdParty": ["/caminho/para/PudimBasicsOpenGL/luals-addon"],
    "Lua.workspace.checkThirdParty": "Ask"
}
```

ou só num projeto, no `.luarc.json` dele (o `pbgl new` já cria esse arquivo):

```json
{ "workspace.library": ["/caminho/para/PudimBasicsOpenGL/luals-addon/PudimBasicsGl/library"] }
```

Instalado pelo LuaRocks, a pasta fica dentro de `luarocks show --rock-dir pudimbasicsgl`. Veja [luals-addon/README.md](luals-addon/README.md). As anotações (também em `library/PudimBasicsGl.lua`) são geradas a partir de `api/*.lua` e os testes as conferem com o módulo compilado.

Os tipos se chamam `PudimBasicsGl.Window`, `PudimBasicsGl.Texture`, `PudimBasicsGl.Sound`, `PudimBasicsGl.Font`, `PudimBasicsGl.Shader`, `PudimBasicsGl.Color`... (os nomes curtos `Window`, `Texture`... continuam funcionando). O que a API retorna já vem tipado; anote só os seus próprios campos:

```lua
---@class Jogador
---@field sprite PudimBasicsGl.Texture
---@field som_pulo PudimBasicsGl.Sound
```

Em tempo de execução, `print(obj)` mostra o estado do objeto: `Texture(64x64)`, `Window(800x600 "Meu jogo", current)`, `Sound(42.01s, playing, volume 0.5)`.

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

### Loop principal com pb.run

Escrever o loop você mesmo (acima) dá controle total. Para jogos pequenos e protótipos, `pb.run` faz o mesmo com callbacks:

```lua
local pb = require("PudimBasicsGl")
local x = 100

pb.run {
    title = "Meu jogo", width = 800, height = 600,
    load = function(window) end,                -- uma vez, depois que a janela existe
    update = function(dt)                       -- todo frame (ou a cada `fixed_dt`)
        if pb.input.is_key_pressed(pb.input.KEY_RIGHT) then x = x + 200 * dt end
    end,
    draw = function(w, h)                       -- entre renderer.begin e finish
        pb.renderer.rect_filled(x, h / 2, 32, 32, pb.renderer.colors.ORANGE)
    end,
    draw_ui = function(w, h) end,               -- espaço de tela, depois de draw
}
```

É uma camada fina em Lua sobre a API normal: `pb.window`, `pb.renderer` e o resto funcionam como sempre dentro dos callbacks. Campos desconhecidos dão erro (um `updat` digitado errado não passa despercebido). Todas as opções estão em [docs/api.md](docs/api.md#pb).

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

As tabelas abaixo são geradas a partir de `api/*.lua`; a referência completa, com parâmetros, retornos e exemplos de cada função, está em [docs/api.md](docs/api.md) (em inglês).

### pb

<!-- api:pb -->
| Função | Descrição |
|---|---|
| `set_log_level(level)` | Define o quanto é registrado (no stderr) |
| `get_log_level()` | Nível de log atual |
| `run(config)` | Loop principal opcional: abre a janela e chama `load`, `update`, `draw` |
<!-- /api:pb -->

### pb.window

<!-- api:window -->
| Função | Descrição |
|---|---|
| `create(width, height, title)` | Cria uma janela (que vira a atual), retorna handle da janela |
| `destroy(window)` | Destroi a janela e libera recursos (dá para criar outra depois) |
| `should_close(window)` | Verifica se a janela deve fechar |
| `close(window)` | Sinaliza que a janela deve fechar |
| `swap_buffers(window)` | Apresenta o frame renderizado |
| `poll_events()` | Processa os eventos da janela e inicia um novo frame de input (chame uma vez por frame) |
| `make_current(window)` | Faz desenho, input e UI apontarem para esta janela (várias janelas) |
| `is_current(window)` | Verifica se esta janela é a atual |
| `get_framebuffer_size(window)` | Retorna o tamanho desenhável em pixels (maior que `get_size` em telas HiDPI) |
| `get_size(window)` | Retorna as dimensões da janela |
| `set_size(window, width, height)` | Define as dimensões da janela |
| `set_title(window, title)` | Altera o título da janela |
| `get_handle(window)` | Retorna o handle nativo do GLFW |
| `set_vsync(window, enabled)` | Habilita/desabilita VSync |
| `get_vsync(window)` | Verifica se VSync está habilitado |
| `set_fullscreen(window, fullscreen)` | Define fullscreen |
| `is_fullscreen(window)` | Verifica se está em fullscreen |
| `toggle_fullscreen(window)` | Alterna modo fullscreen |
| `get_position(window)` | Retorna posição da janela |
| `set_position(window, x, y)` | Define posição da janela |
| `focus(window)` | Dá foco na janela |
| `is_focused(window)` | Verifica se a janela tem foco |
| `set_resizable(window, resizable)` | Habilita/desabilita redimensionamento |
| `on_resize(window, fn?)` | Chama `fn(largura, altura)` (pixels do framebuffer) após redimensionar; `nil` remove |
| `on_focus(window, fn?)` | Chama `fn(focada)` quando a janela ganha/perde o foco |
<!-- /api:window -->

**Várias janelas:** dá para ter mais de uma janela aberta. Desenho, `pb.input` e `pb.ui` sempre usam a janela *atual* (a última criada, ou a passada para `make_current`). As janelas compartilham texturas, fontes e shaders. Quando todas as janelas são destruídas, texturas e shaders ficam inválidos (`is_valid()` retorna `false` e desenhá-los não faz nada); fontes são reconstruídas automaticamente na próxima janela.

### pb.renderer

<!-- api:renderer -->
| Função | Descrição |
|---|---|
| `init()` | Cria os objetos de GPU do renderer; retorna `true` ou `nil, erro` (opcional, também é feito sob demanda) |
| `clear(r, g, b, a?)` | Limpa a tela com a cor |
| `begin(width, height)` | Inicia um batch de render 2D |
| `finish()` | Finaliza o batch de render |
| `flush()` | Faz flush sem terminar o batch |
| `pixel(x, y, r, g?, b?, a?)` | Desenha um ponto |
| `line(x1, y1, x2, y2, r, g?, b?, a?)` | Desenha uma linha |
| `rect(x, y, width, height, r, g?, b?, a?)` | Desenha contorno de retângulo |
| `rect_filled(x, y, width, height, r, g?, b?, a?)` | Desenha retângulo preenchido |
| `circle(cx, cy, radius, r, g?, b?, a?)` | Desenha contorno de círculo |
| `circle_filled(cx, cy, radius, r, g?, b?, a?)` | Desenha círculo preenchido |
| `triangle(x1, y1, x2, y2, x3, y3, r, g?, b?, a?)` | Desenha contorno de triângulo |
| `triangle_filled(x1, y1, x2, y2, x3, y3, r, g?, b?, a?)` | Desenha triângulo preenchido |
| `set_point_size(size)` | Define o tamanho dos pontos de `pixel` |
| `get_point_size()` | Tamanho atual dos pontos |
| `set_line_width(width)` | Define a largura de linhas e contornos (qualquer largura, desenhada com triângulos) |
| `get_line_width()` | Largura atual das linhas |
| `polyline(points, r, g?, b?, a?)` | Linha aberta por `{x1, y1, x2, y2, ...}` (ou `{{x, y}, ...}`) |
| `polygon(points, r, g?, b?, a?)` | Contorno de polígono |
| `polygon_filled(points, r, g?, b?, a?)` | Polígono preenchido (côncavos funcionam) |
| `arc(cx, cy, radius, start_deg, end_deg, r, g?, b?, a?)` | Arco (0° = direita, sentido horário) |
| `arc_filled(cx, cy, radius, start_deg, end_deg, r, g?, b?, a?)` | Fatia preenchida (0° = direita, sentido horário) |
| `rect_rounded(x, y, w, h, radius, r, g?, b?, a?)` | Contorno de retângulo arredondado |
| `rect_rounded_filled(x, y, w, h, radius, r, g?, b?, a?)` | Retângulo arredondado preenchido |
| `set_blend_mode(mode)` | `"alpha"` (padrão), `"add"`, `"multiply"`, `"premultiplied"` ou `"none"` |
| `get_blend_mode()` | Modo de blend atual |
| `set_target(texture?)` | Desenha numa textura (render target); `nil` volta para a janela |
| `get_target()` | Textura em que se desenha, ou `nil` para a janela |
| `color(r, g?, b?, a?)` | Cria uma tabela de cor (floats 0.0-1.0 ou hex) |
| `color255(r, g, b, a?)` | Cria uma tabela de cor a partir de inteiros 0-255 |
| `color_unpack(color)` | Desempacota Color → r, g, b, a (0.0-1.0) |
| `set_clear_color(r, g, b, a?)` | Define o estado da cor de limpeza do OpenGL |
| `enable_depth_test(enable)` | Habilita/desabilita depth test do OpenGL |
| `enable_blend(enable)` | Atalho para `set_blend_mode("alpha")` / `set_blend_mode("none")` |
| `set_viewport(x, y, width, height)` | Define o viewport do OpenGL |
| `get_info()` | Retorna tabela com info OpenGL (`version`, `renderer`, `vendor`, `glsl_version`) |
| `begin_ui(width, height)` | Inicia o modo UI (espaço de tela, ignora a câmera) |
| `end_ui()` | Encerra o modo UI |
| `rect_gradient(x, y, width, height, top_r, top_g?, top_b?, top_a?, bot_r?, bot_g?, bot_b?, bot_a?)` | Retângulo com gradiente vertical |
| `read_pixel(x, y, screen_height)` | Lê um pixel do framebuffer (retorna r, g, b, a) |
<!-- /api:renderer -->

**Cores prontas:** `pb.renderer.colors.WHITE`, `BLACK`, `RED`, `GREEN`, `BLUE`, `YELLOW`, `CYAN`, `MAGENTA`, `ORANGE`, `PURPLE`, `GRAY`, `DARK_GRAY`, `LIGHT_GRAY`.

Coordenadas e tamanhos aceitam valores fracionários (precisão sub-pixel), então movimento com câmera ou `dt` fica suave.

### pb.texture

<!-- api:texture -->
| Função | Descrição |
|---|---|
| `load(filepath)` | Carrega textura de arquivo (PNG, JPG, BMP, TGA) |
| `load_with_colorkey(filepath, r, g, b)` | Carrega textura e torna uma cor (r, g, b) transparente |
| `create(width, height, data?)` | Cria textura com dados RGBA opcionais |
| `flush()` | Faz flush de desenhos de textura pendentes |
| `create_target(width, height)` | Cria uma textura vazia para desenhar nela (`renderer.set_target`) |
<!-- /api:texture -->

#### Métodos da Texture

<!-- api:Texture -->
| Método | Descrição |
|---|---|
| `texture:draw(x, y, width?, height?)` | Desenha na posição |
| `texture:draw_tinted(x, y, width, height, r, g, b, a?)` | Desenha com tint |
| `texture:draw_rotated(x, y, width, height, angle)` | Desenha rotacionado (graus) |
| `texture:draw_ex(x, y, width, height, angle, origin_x?, origin_y?, r?, g?, b?, a?)` | Desenho com controle total |
| `texture:draw_region(x, y, width, height, src_x, src_y, src_width, src_height)` | Desenha região de sprite sheet |
| `texture:draw_region_ex(x, y, width, height, src_x, src_y, src_width, src_height, angle?, origin_x?, origin_y?, r?, g?, b?, a?)` | Região com rotação/tint |
| `texture:draw_quad(points, uvs?, r?, g?, b?, a?)` | Desenha 4 cantos quaisquer com UVs quaisquer |
| `texture:get_size()` | Retorna largura e altura |
| `texture:get_width()` | Retorna largura |
| `texture:get_height()` | Retorna altura |
| `texture:set_filter(filter)` | Escala pixel art ou suave |
| `texture:set_wrap(wrap)` | O que UVs fora de 0..1 mostram |
| `texture:is_valid()` | `false` depois de `destroy()` ou quando todas as janelas fecharam |
| `texture:is_target()` | `true` para render targets |
| `texture:destroy()` | Libera recursos da textura |
<!-- /api:Texture -->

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

<!-- api:input -->
| Função | Descrição |
|---|---|
| `is_key_pressed(key)` | Verifica se uma tecla está pressionada |
| `is_key_released(key)` | Verifica se uma tecla não está pressionada |
| `is_mouse_button_pressed(button)` | Verifica se um botão do mouse está pressionado |
| `get_mouse_position()` | Retorna posição do cursor (x, y) |
| `set_mouse_position(x, y)` | Define posição do cursor |
| `set_cursor_visible(visible)` | Mostra/esconde o cursor |
| `set_cursor_locked(locked)` | Trava/destrava cursor (estilo FPS) |
| `is_key_just_pressed(key)` | `true` só no frame em que a tecla desceu |
| `is_key_just_released(key)` | `true` só no frame em que a tecla subiu |
| `is_key_repeated(key)` | Desceu ou foi repetida pelo sistema neste frame |
| `is_mouse_button_just_pressed(button)` | `true` só no frame em que o botão desceu |
| `is_mouse_button_just_released(button)` | `true` só no frame em que o botão subiu |
| `get_scroll()` | Movimento da roda/touchpad neste frame (dx, dy) |
| `get_text()` | Texto UTF-8 digitado neste frame |
| `inject_key(key, down)` | Simula uma tecla (testes, replays, controles na tela) |
| `inject_mouse_button(button, down)` | Simula um botão do mouse |
| `inject_mouse_position(x, y)` | Simula o mouse indo para (x, y) |
| `inject_scroll(dx, dy?)` | Simula a rodinha do mouse |
| `inject_text(text)` | Simula texto digitado (UTF-8) |
| `get_gamepads()` | Ids dos gamepads conectados (a partir de 1) |
| `is_gamepad_connected(id?)` | Verifica se um gamepad está conectado |
| `get_gamepad_name(id?)` | Nome do gamepad, ou `nil` |
| `get_gamepad_axis(id, axis)` | Valor de analógico/gatilho (-1..1) |
| `is_gamepad_button_pressed(id, button)` | Botões do gamepad |
| `is_gamepad_button_just_pressed(id, button)` | `true` só no frame em que o botão do gamepad desceu |
| `is_gamepad_button_just_released(id, button)` | `true` só no frame em que o botão do gamepad subiu |
<!-- /api:input -->

Um frame é o intervalo entre duas chamadas de `pb.window.poll_events()`, então chame-a uma vez por frame.

#### Constantes de Tecla

`KEY_A` a `KEY_Z`, `KEY_0` a `KEY_9`, `KEY_F1` a `KEY_F12`, `KEY_SPACE`, `KEY_ESCAPE`, `KEY_ENTER`, `KEY_KP_ENTER`, `KEY_TAB`, `KEY_BACKSPACE`, `KEY_DELETE`, `KEY_INSERT`, `KEY_HOME`, `KEY_END`, `KEY_PAGE_UP`, `KEY_PAGE_DOWN`, `KEY_UP`, `KEY_DOWN`, `KEY_LEFT`, `KEY_RIGHT`, `KEY_LEFT_SHIFT`, `KEY_RIGHT_SHIFT`, `KEY_LEFT_CTRL`, `KEY_RIGHT_CTRL`, `KEY_LEFT_ALT`, `KEY_RIGHT_ALT`, `KEY_LEFT_SUPER`, `KEY_RIGHT_SUPER`

#### Constantes de Mouse e Gamepad

`MOUSE_LEFT`, `MOUSE_RIGHT`, `MOUSE_MIDDLE`, `MOUSE_4`, `MOUSE_5`

`GAMEPAD_A`, `GAMEPAD_B`, `GAMEPAD_X`, `GAMEPAD_Y` (apelidos `GAMEPAD_CROSS`, `GAMEPAD_CIRCLE`, `GAMEPAD_SQUARE`, `GAMEPAD_TRIANGLE`), `GAMEPAD_LEFT_BUMPER`, `GAMEPAD_RIGHT_BUMPER`, `GAMEPAD_BACK`, `GAMEPAD_START`, `GAMEPAD_GUIDE`, `GAMEPAD_LEFT_THUMB`, `GAMEPAD_RIGHT_THUMB`, `GAMEPAD_DPAD_UP/RIGHT/DOWN/LEFT`, `GAMEPAD_AXIS_LEFT_X/LEFT_Y/RIGHT_X/RIGHT_Y/LEFT_TRIGGER/RIGHT_TRIGGER`

### pb.audio

<!-- api:audio -->
| Função | Descrição |
|---|---|
| `load(filepath, options?)` | Carrega arquivo de áudio (WAV, MP3, FLAC), retorna Sound. `opcoes = { stream = true, group = g }` |
| `new_group()` | Cria um grupo de volume (ex.: música / efeitos) com `set_volume`, `get_volume`, `pause`, `resume`, `is_paused`, `destroy` |
| `set_master_volume(volume)` | Define volume master (0.0–2.0) |
| `get_master_volume()` | Retorna volume master atual |
| `shutdown()` | Encerra o engine de áudio |
<!-- /api:audio -->

#### Métodos do Sound

<!-- api:Sound -->
| Método | Descrição |
|---|---|
| `sound:play()` | Toca do início |
| `sound:stop()` | Para e rebobina |
| `sound:pause()` | Pausa na posição atual |
| `sound:resume()` | Retoma de onde pausou |
| `sound:is_playing()` | Verifica se está tocando |
| `sound:set_looping(loop)` | Habilita/desabilita loop |
| `sound:is_looping()` | Verifica se está em loop |
| `sound:set_volume(volume)` | Define volume (0.0 = mudo, 1.0 = normal) |
| `sound:get_volume()` | Retorna volume atual |
| `sound:set_pitch(pitch)` | Define pitch (1.0 = normal, 0.5 = lento, 2.0 = rápido) |
| `sound:get_pitch()` | Retorna pitch atual |
| `sound:set_pan(pan)` | Posição estéreo (-1 esquerda, 0 centro, 1 direita) |
| `sound:get_pan()` | Posição estéreo atual |
| `sound:get_duration()` | Duração em segundos |
| `sound:get_position()` | Posição de reprodução em segundos |
| `sound:seek(seconds)` | Pula para uma posição |
| `sound:is_streamed()` | Carregado com `stream = true` |
| `sound:destroy()` | Libera recursos do som |
<!-- /api:Sound -->

### pb.text

<!-- api:text -->
| Função | Descrição |
|---|---|
| `load(filepath, size?)` | Carrega fonte TrueType (.ttf) no tamanho em pixels (padrão 24), retorna Font |
| `flush()` | Faz flush de desenhos de texto pendentes |
<!-- /api:text -->

#### Métodos da Font

<!-- api:Font -->
| Método | Descrição |
|---|---|
| `font:draw(text, x, y, r, g?, b?, a?)` | Desenha texto UTF-8 na posição com cor (latim com acentos, `€`, travessões e aspas; outros caracteres aparecem como `?`) |
| `font:measure(text)` | Retorna largura e altura do texto sem desenhar |
| `font:set_size(size)` | Altera tamanho da fonte (re-rasteriza atlas) |
| `font:get_size()` | Retorna tamanho atual da fonte em pixels |
| `font:get_line_height()` | Retorna altura da linha em pixels |
| `font:destroy()` | Libera recursos da fonte |
<!-- /api:Font -->

A ordem entre primitivas, texturas e texto é preservada automaticamente (o batch anterior é desenhado quando o tipo muda).

### pb.shader

<!-- api:shader -->
| Função | Descrição |
|---|---|
| `create(vertex_src, fragment_src)` | Compila shader de strings GLSL, retorna Shader |
| `load(vertex_path, fragment_path)` | Carrega e compila shader de arquivos, retorna Shader (aceita `shader:reload()` e `shader:reload_if_changed()`) |
| `unuse()` | Volta aos shaders internos |
<!-- /api:shader -->

#### Métodos do Shader

<!-- api:Shader -->
| Método | Descrição |
|---|---|
| `shader:use()` | Desenha primitivas e texturas com este shader até `unuse()` |
| `shader:unuse()` | Volta aos shaders internos |
| `shader:set_int(name, value)` | Define um uniform inteiro |
| `shader:set_float(name, value)` | Define um uniform float |
| `shader:set_vec2(name, x, y)` | Define um uniform vec2 |
| `shader:set_vec3(name, x, y, z)` | Define um uniform vec3 |
| `shader:set_vec4(name, x, y, z, w)` | Define um uniform vec4 |
| `shader:set_mat4(name, matrix)` | Define um uniform mat4 (16 floats, column-major) |
| `shader:get_id()` | Retorna o ID do programa OpenGL |
| `shader:is_valid()` | Verifica se o shader compilou com sucesso |
| `shader:reload()` | Recompila a partir dos arquivos (só para `shader.load`); se der erro, mantém o programa antigo |
| `shader:reload_if_changed()` | `true` se os arquivos mudaram e recompilou, `false` se nada mudou, `nil, erro` se a edição não compila |
| `shader:destroy()` | Libera recursos GPU do shader |
<!-- /api:Shader -->

### pb.math

<!-- api:math -->
| Função | Descrição |
|---|---|
| `lerp(a, b, t)` | Interpolação linear (números, vetores, matrizes) |
| `clamp(value, min, max)` | Limita um valor entre mínimo e máximo |
| `radians(degrees)` | Converte graus em radianos |
| `degrees(radians)` | Converte radianos em graus |
| `vec(...)` | Cria um vetor de N componentes |
| `mat(rows, cols, ...)` | Cria uma matriz linhas x colunas (lista plana) |
| `identity(n)` | Matriz identidade n x n |
| `add(a, b)` | a + b (números, vetores, matrizes) |
| `sub(a, b)` | a - b (números, vetores, matrizes) |
| `mul(a, b)` | a * b (produto de matrizes, matriz x vetor, escala) |
| `div(a, b)` | a / b (elemento a elemento) |
| `dot(a, b)` | Produto escalar |
| `cross(a, b)` | Produto vetorial (3D, ou 2D como número) |
| `length(v)` | Comprimento do vetor |
| `normalize(v)` | Normaliza o vetor |
| `distance(a, b)` | Distância entre dois pontos |
| `transpose(m)` | Matriz transposta |
| `determinant(m)` | Determinante de uma matriz quadrada |
| `inverse(m)` | Inversa de uma matriz quadrada |
| `vec2(x?, y?)` | Cria um vetor 2D (obsoleto) |
| `vec3(x?, y?, z?)` | Cria um vetor 3D (obsoleto) |
| `vec4(x?, y?, z?, w?)` | Cria um vetor 4D (obsoleto) |
| `vec_add(v1, v2)` | Soma vetores (obsoleto) |
| `vec_sub(v1, v2)` | Subtrai vetores (obsoleto) |
| `vec_scale(v, scalar)` | Multiplica um vetor por um escalar (obsoleto) |
| `vec_length(v)` | Comprimento do vetor (obsoleto) |
| `vec_normalize(v)` | Normaliza o vetor (obsoleto) |
| `vec_dot(v1, v2)` | Produto escalar (obsoleto) |
<!-- /api:math -->

**Constantes:** `pb.math.PI`, `pb.math.TAU`, `pb.math.HALF_PI`

### pb.studio

<!-- api:studio -->
| Função | Descrição |
|---|---|
| `list_dir(path)` | Lista os nomes dos arquivos de um diretório |
| `get_file_modified_time(path)` | Data de modificação (segundos) |
| `copy_file(src, dest)` | Copia um arquivo |
| `make_dir(path)` | Cria um diretório e os pais que faltarem |
| `exists(path)` | `true/false` e `"file"` ou `"directory"` |
| `watch(paths)` | Observa arquivos/pastas: `watcher:poll()` devolve os arquivos alterados desde a última chamada |
<!-- /api:studio -->

### pb.ui

GUI imediata. Chame `set_font` antes do primeiro frame e `pb.window.poll_events()` uma vez por frame.

<!-- api:ui -->
| Função | Descrição |
|---|---|
| `set_font(font?)` | Fonte usada pelos widgets (`nil` limpa) |
| `begin_frame()` | Inicia um frame de UI (lê o mouse automaticamente) |
| `end_frame()` | Encerra o frame de UI e desenha tudo |
| `label(text, x?, y?, r?, g?, b?, a?)` | Texto |
| `panel(title?, x, y, w, h)` | Painel com barra de título; retorna a área de conteúdo (x, y, w, h) |
| `button(id, label, x?, y?, w?, h?, r?, g?, b?)` | Botão (retorna `true` ao clicar ou com Enter/Espaço em foco) |
| `slider(id, label, x?, y?, w?, h?, value, min, max)` | Slider (retorna o valor; setas mexem quando em foco) |
| `checkbox(id, label, checked, x?, y?, size?)` | Checkbox (retorna o novo estado) |
| `text_input(id, text, x?, y?, w?, h?)` | Campo de texto (retorna texto, mudou, enviado) |
| `begin_layout(x?, y?, w?, options?)` | Layout automático em coluna/linha; widgets sem coordenadas ocupam o próximo espaço |
| `end_layout()` | Encerra o layout mais interno (retorna o tamanho usado) |
| `layout_next(w?, h?)` | Reserva o próximo espaço (para desenho próprio) |
| `spacer(size?)` | Espaço vazio no layout |
| `get_focus()` | Id do widget com o foco do teclado (Tab, Shift+Tab, Enter/Espaço, setas, Esc) |
| `set_focus(id?)` | Dá o foco do teclado a um widget (`nil` limpa) |
| `wants_keyboard()` | `true` enquanto um campo de texto tem foco (ignore atalhos do jogo) |
| `set_theme(theme?)` | Altera cores, espaçamentos e `corner_radius` |
| `get_theme()` | Cópia do tema atual |
<!-- /api:ui -->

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

<!-- api:time -->
| Função | Descrição |
|---|---|
| `get()` | Tempo total desde a inicialização |
| `delta()` | Tempo desde o último frame |
| `update()` | Atualiza o sistema de tempo (chamar por frame) |
| `fps()` | FPS atual |
| `sleep(seconds)` | Pausa o programa (sleep de verdade, sem busy-wait) |
<!-- /api:time -->

### pb.camera

<!-- api:camera -->
| Função | Descrição |
|---|---|
| `set_position(x, y)` | Define offset da câmera (0,0 = sem offset) |
| `get_position()` | Retorna posição da câmera → x, y |
| `move(dx, dy)` | Move a câmera por um delta |
| `set_zoom(zoom)` | Define nível de zoom (1.0 = normal, >1 = zoom in) |
| `get_zoom()` | Retorna nível de zoom atual |
| `set_rotation(angle)` | Define rotação em graus |
| `get_rotation()` | Retorna rotação em graus |
| `look_at(x, y, screen_width, screen_height)` | Centraliza câmera em ponto do mundo |
| `reset()` | Reseta para padrões (pos=0,0  zoom=1  rot=0) |
| `screen_to_world(sx, sy)` | Converte coordenadas tela → mundo |
| `world_to_screen(wx, wy)` | Converte coordenadas mundo → tela |
<!-- /api:camera -->

### Formato de Cores

Cores podem ser passadas como:
- Tabela: `{r=1.0, g=0.5, b=0.0, a=1.0}`
- Valores individuais: `r, g, b, a` (alpha opcional, padrão 1.0)

As funções de desenho só leem os campos com nome: uma lista como `{1, 0, 0}` não é cor para elas (desenha preto). As opções de `pb.ui`, o `ui.set_theme` e o `clear_color` do `pb.run` aceitam as duas formas.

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

### Mudando a API

A API é descrita uma vez só, em `api/*.lua`. `lua scripts/gen_api.lua` (ou `make docs`) gera a partir dela as anotações do LuaLS (`library/` e `luals-addon/`), o [docs/api.md](docs/api.md) e as tabelas de API dos dois READMEs. O `tests/test_api.lua` falha quando uma função, método ou constante do C não está descrita lá (ou o contrário), quando uma constante tem outro valor, quando um arquivo gerado está desatualizado, ou quando um README, o guia para agentes ou um exemplo usa uma função `pb.*` que não existe. Veja [api/README.md](api/README.md).

## Scripts de Exemplo

- `examples/main.lua` - Demo básico de render
- `examples/minimal.lua` - Exemplo mínimo
- `examples/run_demo.lua` - O loop principal opcional `pb.run` (callbacks, passo de tempo fixo)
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
