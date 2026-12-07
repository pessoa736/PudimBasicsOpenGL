# Roadmap — PudimBasicsGl

> Documento vivo. Prioridades podem mudar conforme o projeto evolui.
> Última revisão: 2026-12-06 (versão publicada: `1.2.0-1`, com as Fases 0 a 4).

## Situação atual

**Pontos fortes**
- API ampla para o tamanho do projeto: janela, primitivas, texturas, texto, áudio, câmera, shaders, UI, math e utilitários de arquivo.
- Anotações LSP completas (`library/PudimBasicsGl.lua`).
- Publicado no LuaRocks, com CI e documentação em PT/EN.

**Pontos fracos**
- ~~Os testes só verificam se as funções existem~~ (incorreto: já havia testes de pixel; ampliados na Fase 2).
- Problemas de robustez no ciclo de vida dos recursos (janela/contexto GL).
- O repositório tem arquivos acumulados e duplicados.
- O versionamento usa a revisão da rockspec (`1.0.0-N`) como se fosse a versão da biblioteca.

---

## Fase 0 — Higiene ✅

- [x] Warnings de `-Wmisleading-indentation` corrigidos; o CI compila com `-Werror` (Linux e release).
- [x] Removidos a `pudimbasicsgl-1.0.0-17.rockspec` da raiz e o `external/glad.zip` (zip corrompido de 207 bytes).
- [x] `scripts/` limpo: as cópias antigas dos exemplos foram apagadas (a de `api_reference.lua` ainda descrevia a API antiga `pudim.*`); `test_oop.lua` virou `tests/test_oop.lua`. `scripts/` agora só tem ferramentas de manutenção.
- [x] Logger com níveis (`src/util/log.c`): `pb.set_log_level` / `get_log_level` e `PB_LOG_LEVEL`. Padrão `warn`, tudo no stderr, nada no stdout.
- [x] `CHANGELOG.md` criado (formato Keep a Changelog).
- [x] Release automatizado: `scripts/new_release.lua` gera o rockspec a partir do `scm` + CHANGELOG; `.github/workflows/release.yml` (tag `v*`) testa, empacota, cria o release no GitHub e envia ao LuaRocks se o secret `LUAROCKS_API_KEY` existir.
- [x] SemVer adotado: as Fases 0–4 saíram juntas em `1.2.0-1` (não houve release `1.1.0`).
- [x] Extra: `time.sleep` travava para sempre antes de criar uma janela (busy-wait em `glfwGetTime`, que retorna 0 sem GLFW) e consumia 100% de CPU. Agora usa relógio monotônico do sistema e sleep real. O teste antigo só passava porque media tempo de CPU.

## Fase 1 — Robustez e correção (`1.1.0`) ✅

- [x] **Ciclo de vida da janela e do GL**
  - O GLFW é inicializado uma vez e só é encerrado quando o estado Lua fecha. Re-inicializar no mesmo processo trava no Wayland (plugin libdecor-gtk).
  - Janelas novas compartilham objetos com as existentes (share group). Os VAOs, que não são compartilháveis, ficam num `GlPipeline` com um slot por contexto (`src/render/gl_context.c`).
  - `Texture`, `Font` e `Shader` guardam o grupo em que foram criados e só chamam `glDelete*` se ele ainda existe. Ganharam `is_valid()`. Fontes re-rasterizam o atlas sozinhas numa janela nova.
- [x] **Coordenadas em float de verdade** na API C e nos bindings (primitivas, texturas, UI).
- [x] **Erros de shader:** `renderer.init()` retorna `true` ou `nil, erro`. `shader.create`/`shader.load` devolvem o log do compilador/linker.
- [x] **Linhas grossas** desenhadas como triângulos. Contornos de `rect` e `circle` não se sobrepõem (alpha uniforme). `set_point_size` agora funciona (`gl_PointSize` no shader).
- [x] **Janela atual explícita:** `window.make_current` / `is_current`. Desenho, input e UI seguem a janela atual; ao destruí-la, outra janela viva assume.
- [x] Extra: chamadas sem janela não causam mais segfault (ponteiros do glad nulos); `window.get_framebuffer_size` para HiDPI.

## Fase 2 — Testes e plataformas ✅

- [x] **Testes de renderização:** já existiam testes com `read_pixel` (primitivas, gradiente, UI, textura). Foram adicionados `test_render_float.lua` (sub-pixel, linhas grossas, point size, batches grandes) e `test_lifecycle.lua` (recriar janelas, várias janelas, recursos órfãos).
- [x] Testes movidos de `scripts/test_preload.sh` para `tests/test_*.lua`, com `tests/helper.lua` e `tests/run.lua` (um processo por arquivo; `PB_TEST_NO_WINDOW=1` para ambientes sem GPU).
- [x] CI com Lua 5.4 e 5.5 (compilados do fonte) no Linux sob Xvfb.
- [x] Windows (MSYS2) no CI: build + testes sem janela.
- [x] **macOS:** alvo no makefile (`-bundle -undefined dynamic_lookup`, GLFW via pkg-config) e no rockspec de desenvolvimento. No CI é *experimental* (`continue-on-error`) até ser validado em hardware real.
- [x] `lua_studio.c` usa a API Win32 no Windows (compatível com MSVC) e `dirent` no resto.
- [x] Extra: `rockspecs/pudimbasicsgl-scm-1.rockspec` (build do checkout atual, validado no CI). Use-o como base do próximo release: os rockspecs `1.0.0-*` antigos não incluem `src/render/gl_context.c`.
- [x] Extra: o módulo não linka mais a liblua no Linux/macOS (evita duas cópias da VM com interpretadores estáticos).

### Pendências encontradas

- [x] **UI usando fonte liberada (crash):** `ui.set_font` agora guarda a fonte no registry do Lua, o que impede o GC de liberá-la. `font:destroy()` tira a fonte da UI, e `ui.set_font(nil)` limpa. Coberto por `tests/test_ui_font.lua`.
- [x] **`shader:use()` ignorado:** enquanto ativo, o shader do usuário substitui o interno de primitivas e texturas. As uniforms `projection`, `pointSize` e `textureSampler` são preenchidas se o shader as declarar. `use`/`unuse` desenham o que estava pendente antes de trocar. O `shader_demo.lua` foi corrigido. Coberto por `tests/test_shader_custom.lua`.
- [x] **`.src.rock` versionados:** removidos do repositório (~12 MB). Continuam no histórico e no LuaRocks; os próximos vão anexados ao release do GitHub.
- [x] **Publicar:** um release só, `1.2.0-1` (tag `v1.2.0-1`), juntando as seções `[1.1.0]` e `[Unreleased]` do CHANGELOG. Falta configurar o secret `LUAROCKS_API_KEY`; sem ele, o upload ao LuaRocks é pulado.
- [x] **Conferir o CI após o primeiro push:** o `release.yml` criou o release `v1.2.0-1` com a rockspec e o `.src.rock`. O CI quebrou no Windows (o MSYS2 não tem mais `mingw-w64-x86_64-glfw`; o job foi para UCRT64) e no macOS (`st_mtimespec` escondido por `_POSIX_C_SOURCE` em `src/util/fs.c`). Depois das correções, todos os jobs passam.
- [ ] **macOS:** o job passa, mas roda só os testes sem janela. Decidir se tira o `continue-on-error` e testar numa máquina real.

## Fase 3 — Recursos para jogos (`1.2.0`) ✅

| Prioridade | Recurso | Como ficou |
|---|---|---|
| **Alta** | ✅ **Texto UTF-8** | O atlas cobre ASCII, Latin-1, Latin Extended-A, pontuação tipográfica e `€`; o resto vira `?`. O tamanho do atlas acompanha a fonte. `tests/test_text_utf8.lua` |
| **Alta** | ✅ **Input por borda** | `is_key_just_pressed` / `_just_released` / `is_key_repeated`, mouse idem, `get_scroll()`, `get_text()`. O frame é delimitado por `window.poll_events()`. Há `input.inject_*` para simular entrada. `tests/test_input_events.lua` |
| **Alta** | ✅ **Render targets (FBO)** | `texture.create_target`, `renderer.set_target(tex/nil)`; a textura fica com a linha 0 no topo, como as imagens carregadas. `tests/test_render_target.lua` |
| Média | ✅ Gamepad | `get_gamepads`, eixos, botões com borda, constantes `GAMEPAD_*` (ids a partir de 1) |
| Média | ✅ Callbacks de resize e foco | `window.on_resize` / `on_focus`, chamados dentro do `poll_events` (fora dos callbacks do GLFW, então erros Lua propagam com segurança) |
| Média | ✅ Blend modes, filtro e wrap | `renderer.set_blend_mode`, `texture:set_filter`, `texture:set_wrap` |
| Média | ✅ Formas | `polygon`/`polygon_filled` (côncavos via ear clipping, convexos em O(n)), `polyline`, `rect_rounded(_filled)`, `arc(_filled)`, `texture:draw_quad`. `tests/test_shapes.lua` |
| Baixa | ✅ Áudio | `audio.load(path, { stream, group })`, `audio.new_group()`, pan, duração/posição/seek. `audio.shutdown()` com sons vivos não acessa mais memória liberada. `tests/test_audio_ext.lua` |

## Fase 4 — UI e ferramentas ✅

- [x] **Novos widgets de UI:** `ui.checkbox` e `ui.text_input` (UTF-8, Backspace, Ctrl+V, Enter = enviar).
- [x] **Layout e interação na UI:**
  - `ui.begin_layout` / `end_layout` (coluna, linha, colunas fixas, aninhamento), `layout_next`, `spacer`. Todos os widgets aceitam tabela de opções e coordenadas opcionais.
  - Foco por teclado: Tab/Shift+Tab, Enter/Espaço, setas no slider, Esc.
  - Temas com `ui.set_theme` / `get_theme` (cores, espaçamentos, `corner_radius`).
  - Cobertos por `tests/test_ui_widgets.lua`.
- [x] **`pbgl new <projeto>`:** gera `main.lua` (loop + recarga do `game.lua` ao salvar, erro na tela sem fechar a janela), `game.lua`, `assets/` e `.luarc.json` apontando para as anotações LSP.
- [x] **`pbgl run [dir|arquivo]`:** roda o projeto no diretório dele e repassa o código de saída. `pbgl version` também foi adicionado.
- [x] **`pbgl` no Windows:** usa `pb.studio` (`make_dir`, `exists`, `list_dir`) em vez de `ls`/`mkdir -p`, e quoting de shell por plataforma.
- [x] **Hot-reload de scripts e shaders:**
  - `studio.watch(caminhos)` + `watcher:poll()` (mtime em ns + tamanho; diretórios com um nível de profundidade).
  - `shader:reload()` e `shader:reload_if_changed()`, que mantêm o programa antigo se a edição não compila.
  - Testes em `tests/test_hot_reload.lua` e `tests/test_pbgl.lua`.

### Observações das Fases 3 e 4

- A UI passou a ler o mouse do estado de input por frame: chame `window.poll_events()` uma vez por frame (os exemplos já fazem isso).
- `PudimBasicsGl.VERSION` vem de `PB_VERSION` em `src/main.c` (hoje `1.2.0`). O `scripts/new_release.lua` recusa gerar um release com versão diferente.
- O watcher não é recursivo. Para subpastas, passe cada uma em `studio.watch{...}`.
- Texto: sem kerning nem fallback entre fontes. Escrita da direita para a esquerda e CJK ficam fora.

## Fase 5 — Rumo ao `2.0` (longo prazo)

- [ ] Gerar automaticamente o `library/PudimBasicsGl.lua` (~1.400 linhas mantidas à mão) e a referência da API a partir de uma única fonte, para a documentação não se desalinhar do código.
- [ ] Avaliar mudanças de API que quebram compatibilidade e juntá-las numa só versão:
  - renderer orientado a objetos (`win:draw(...)`);
  - cores sempre em tabela ou `vec4`;
  - remover a duplicação entre a forma `função(obj)` e a forma `obj:método`.
- [ ] Opcional: um framework de loop leve em Lua (`pb.run{ load, update, draw }`) como camada separada, mantendo a API de baixo nível.

---

## Próximos passos recomendados

1. Configurar o secret `LUAROCKS_API_KEY` (ou enviar a rock à mão). A rock `1.2.0-1` não compila no macOS; a correção sai no próximo release.
2. Fase 5: gerar `library/PudimBasicsGl.lua` a partir de uma fonte única. A API cresceu bastante nas Fases 3–4 e a manutenção manual fica cada vez mais propensa a erro.
