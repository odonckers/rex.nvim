# rex.nvim

Use Rex's colors in Neovim. `rex-system` follows the theme selected in Rex, including switches between light and dark mode. Pick a named colorscheme to keep Neovim on one theme.

## Requirements

- macOS with Rex installed in `/Applications`
- Neovim 0.10 or newer. The built-in `vim.pack` installer requires Neovim 0.12 or newer.

## Installation

### vim.pack

Add this to your `init.lua`. If you already call `vim.pack.add`, put the plugin spec in your existing list and select the colorscheme after the call.

```lua
vim.pack.add({
  { src = "https://github.com/odonckers/rex.nvim", version = vim.version.range("^0.1.0") },
})
vim.cmd.colorscheme("rex-system")
```

Restart Neovim and confirm the installation. Run `:lua vim.pack.update({ "rex.nvim" })` to check for newer 0.1.x releases.

### lazy.nvim

Add this spec to your plugin list.

```lua
{
  "odonckers/rex.nvim",
  version = "^0.1.0",
  lazy = false,
  priority = 1000,
  config = function()
    vim.cmd.colorscheme("rex-system")
  end,
}
```

## Choosing a theme

Type `:colorscheme rex-` and press Tab to see the available themes. Pick a light or dark theme to pin it. Select `rex-system` to resume sync.

```vim
:colorscheme rex-light-newsprint-fog
:colorscheme rex-dark-charcoal-atelier
:colorscheme rex-system
```

To pin a theme at startup, replace `vim.cmd.colorscheme("rex-system")` with these lines. Calling `setup()` registers the names before Neovim loads plugin scripts.

```lua
require("rex").setup()
vim.cmd.colorscheme("rex-dark-charcoal-atelier")
```

If Rex is installed elsewhere, call `require("rex").setup({ themes_path = "/path/to/themes.json" })` before selecting a colorscheme. The catalog lives under `Contents/Resources/SuperUI_SuperDesignTokens.bundle/Contents/Resources/` in Rex.app.

## How sync works

The plugin reads Rex's installed catalog and local macOS preferences. It registers temporary colorscheme files for this Neovim process. Loading the plugin alone keeps your existing colorscheme.

- `rex-system` checks preferences when Neovim regains focus and watches preference file timestamps every two seconds. If Rex follows macOS, the system appearance selects Rex's light or dark theme. When a theme ID is unset, the plugin assumes Silver Point for that appearance.
- `rex-light-<name>` and `rex-dark-<name>` stay pinned until you select another colorscheme. Restart Neovim to rediscover themes after a Rex update.
- Imported themes are experimental. The plugin recognizes JSON entries in `Workspace.customThemes` with a name, ID, appearance, and 16-color palette. Duplicate names get a numeric suffix.

Neovim uses Rex's RGB values for text, background, cursor, selection, and terminal colors. Syntax, diagnostics, and diffs use the ANSI palette. The plugin blends foreground and background for borders, comments, and popup menus.

## Run the tests

```sh
nvim --headless -u NONE -i NONE -l tests/themes.lua
# On a Mac with Rex installed
nvim --headless -u NONE -i NONE -l tests/themes.lua live
```
