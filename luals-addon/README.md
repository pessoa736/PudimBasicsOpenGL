# LuaLS addon for PudimBasicsGl

An addon for [lua-language-server](https://luals.github.io/) (the "Lua"
extension of VS Code, and the Lua LSP of Neovim, Zed, Helix...). With it the
editor knows the whole `PudimBasicsGl` API:

- **autocomplete** for every module, function, method and constant;
- **hover** shows what is inside each object: the methods of a `Texture`,
  `Window`, `Sound`, `Font`, `Shader`..., the fields of `Color`, `RunConfig`,
  `UiTheme` and of the table `renderer.get_info()` returns, and the **values**
  of the constants (`pb.input.KEY_SPACE = 32`, `pb.renderer.colors.RED = { r = 1.0, ... }`);
- **type checking**: wrong argument types, missing arguments, unknown blend
  modes or misspelled fields are underlined.

`library/PudimBasicsGl.lua` is generated from `api/*.lua`, the same source as
`docs/api.md`, and a test checks it against the compiled module, so it does
not drift from the code.

## Install

**As an addon** (the editor offers to enable it in any project that does
`require("PudimBasicsGl")`): point `userThirdParty` at this `luals-addon`
folder, in your user settings (VS Code `settings.json`):

```jsonc
{
    "Lua.workspace.userThirdParty": ["/path/to/PudimBasicsOpenGL/luals-addon"],
    "Lua.workspace.checkThirdParty": "Ask"   // or "ApplyInMemory" to enable it without asking
}
```

With LuaRocks the folder is installed with the rock, in the directory printed
by `luarocks show --rock-dir pudimbasicsgl`.

**In one project only**: add the `library` folder to the project's
`.luarc.json` (`pbgl new` does this for you):

```json
{
    "workspace.library": ["/path/to/PudimBasicsOpenGL/luals-addon/PudimBasicsGl/library"]
}
```

## Seeing what is inside an object

Hover a variable to see its type and contents; the addon raises
`hover.previewFields` so even `pb.input` (about 140 entries) is listed whole.
At run time, `print(obj)` shows the state of any object:

```lua
print(win)    --> Window(800x600 "My game", current)
print(tex)    --> Texture(64x64)
print(font)   --> Font(24px, line height 28)
print(music)  --> Sound(42.01s, playing, looping, streamed, volume 0.5)
```

---

# Addon do LuaLS para o PudimBasicsGl

Addon para o [lua-language-server](https://luals.github.io/): autocompletar,
hover com o conteúdo de cada objeto (métodos de `Texture`, `Window`, `Sound`...,
campos de `Color`, `RunConfig`, `UiTheme`, e o **valor** das constantes) e
checagem de tipos.

**Como addon:** em `settings.json`, aponte `"Lua.workspace.userThirdParty"`
para esta pasta `luals-addon`; o editor oferece ativá-lo nos projetos que fazem
`require("PudimBasicsGl")`. **Só num projeto:** coloque
`luals-addon/PudimBasicsGl/library` em `"workspace.library"` no `.luarc.json`
(o `pbgl new` já faz isso).

Em tempo de execução, `print(objeto)` mostra o estado: `Texture(64x64)`,
`Window(800x600 "Jogo", current)`, `Sound(42.01s, playing, volume 0.5)`.
