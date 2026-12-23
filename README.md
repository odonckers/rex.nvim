# rex.nvim

Use Rex's colors, command palette and terminal panes in Neovim. [Enable integrations](#optional-integrations) to run tasks, route files and send code to other panes.

`rex-system` follows the theme selected in Rex, including switches between light and dark mode. Pick a named colorscheme to keep Neovim on one theme.

## Requirements

- macOS with Rex installed in `/Applications`
- Neovim 0.10 or newer. The built-in `vim.pack` installer requires Neovim 0.12 or newer.

## Installation

### vim.pack

Add this to your `init.lua`. If you already call `vim.pack.add`, put the plugin spec in your existing list and select the colorscheme after the call.

```lua
vim.pack.add({
  { src = "https://github.com/odonckers/rex.nvim", version = vim.version.range("^0.3.0") },
})
vim.cmd.colorscheme("rex-system")
```

Restart Neovim and confirm the installation. Run `:lua vim.pack.update({ "rex.nvim" })` to check for newer 0.3.x releases.

### lazy.nvim

Add this spec to your plugin list.

```lua
{
  "odonckers/rex.nvim",
  version = "^0.3.0",
  lazy = false,
  priority = 1000,
  config = function()
    vim.cmd.colorscheme("rex-system")
  end,
}
```

## Optional integrations

To enable all integrations, add this after loading the plugin.

```lua
require("rex").setup({ integrations = true })
```

Or enable only the modules you want.

```lua
require("rex").setup({
  pickers = true,
  titles = true,
  tasks = { direction = "below", size = 0.3 },
  activity = true,
})
```

Use `{ integrations = true, agent = false }` to enable everything except agent commands. Without options, only colorschemes load. Integrations need the `rex` executable and a Rex terminal. No keymaps are installed.

### Rex pickers

With `pickers = true`, these commands open the Rex app's own controls.

| Command | Rex control |
| --- | --- |
| `:Rex` | Command palette |
| `:RexSessions` | Change session |
| `:RexHosts` | Switch host |
| `:RexThemes` | Change Rex's theme |
| `:RexActivity` | Pane activity |
| `:RexFind` | Terminal search |

`:RexWindows`, `:RexPanes`, and `:RexColors` list tabs, panes, and local Neovim colorschemes. Pane rows include the foreground program, title, and working directory when available.

For these custom lists and agent questions, load the bundled [Rex action](rex/prompt.lua) in `~/.config/rex/init.lua`. This example uses the default `vim.pack` directory. For a checkout, substitute its absolute path.

```lua
dofile(os.getenv("HOME") .. "/.local/share/nvim/site/pack/core/opt/rex.nvim/rex/prompt.lua")
```

Run `rex config check` and then `rex config reload`. Without the action, custom prompts fall back to your existing Neovim UI.

To also use Rex for plugins that call `vim.ui.select` or `vim.ui.input`, set `pickers = { select = true, input = true }`. Both overrides are opt-in. Rex can show [custom prompts](https://www.superlogical.com/rex/docs/customize/custom-ui) on multiple connected clients. Leave the overrides off for private prompts. Inputs with completion or highlighting stay in Neovim.

### Neovim in the Rex command palette

Load [the Rex action](rex/prompt.lua) as above, then enable `palette = true` in Neovim or use `integrations = true`. Open the Rex command palette with Neovim focused and search for **Neovim**. You can open files, switch buffers, search for symbols, review diagnostics, format the document, run tasks, and save or restore a workspace. **Run Task** also needs the tasks module.

The actions use Neovim RPC in the foreground pane. Both programs need access to the same local Neovim state directory. The actions remain visible in other panes and reject calls outside Neovim.

To use your own mappings, pass a source name to `require("rex").pick`.

```lua
local rex = require("rex")
if rex.is_available() then
  vim.keymap.set("n", "<leader><leader>", function() rex.pick("files") end)
  vim.keymap.set("n", "<leader>/", function() rex.pick("grep") end)
  vim.keymap.set("n", "<leader>bb", function() rex.pick("buffers") end)
  vim.keymap.set("n", "<leader>r", function() rex.pick("resume") end)
end
```

Other sources include `marks`, `oldfiles`, `diagnostics`, `symbols`, `workspace_symbols` and `references`. Symbol and reference searches use the attached language server. Resume reopens a source and repeats the last grep query. Rex does not return the text typed into its list filter.

File and content searches use `rg` in Neovim's working directory. Type a pattern like `setup --*.lua` to limit matches by file type. Rex filters a fixed list of up to 2,000 rows. Set `palette.fallback` to send larger project searches to another picker. This example also makes `rex.pick("live_grep")` available for interactive previews.

```lua
require("rex").setup({
  pickers = { select = true },
  palette = {
    fallback = function(name, query)
      local fzf = require("fzf-lua")
      if name == "grep" or name == "live_grep" then
        return fzf.live_grep({ search = query })
      end
      return fzf[name]()
    end,
  },
})
```

For plugin-specific actions, pass extra names to the Rex script and register the corresponding callbacks in Neovim. For example, replace the `dofile` line in Rex with the following.

```lua
local register = assert(loadfile("/path/to/rex.nvim/rex/prompt.lua"))
register({ test = "Run Nearest Test" })
```

Set `palette.actions.test` to `function() require("neotest").run.run() end` in Neovim. The same table can override built-in actions such as `format`.

### Commands by module

| Module | Usage |
| --- | --- |
| `titles` | Show the file, modified flag, filetype, project, diagnostics and Git branch when Gitsigns supplies it. Set `format` to a Neovim `titlestring` for a custom title. |
| `tasks` | `:RexRun cargo test` opens a Rex split. `:RexRun` prompts locally for a command. `:RexRunLast` repeats it in the same directory. `:RexStop` closes the tracked pane. |
| `activity` | Report tasks through Rex activity. Use `:RexNotify Build complete` and `:RexClear` for manual updates. Rex controls which updates trigger system notifications. |
| `repl` | `:RexSend` sends a range or the current line. Use `:RexSendLine`, `:RexSendBuffer`, or `:RexSendCell` for a block between `%%` markers. Change panes with `:RexReplTarget`. |
| `agent` | Select code and run `:RexAsk Why is this slow?`, `:RexExplain`, `:RexReview`, or `:RexFix`. Change panes with `:RexAgentTarget`. Compare a proposed file using `:RexDiff path`. |
| `editor` | Open a location with `:RexOpen src/main.rs:42:3`. Use the launcher below to route files from other panes. |
| `workspace` | `:RexWorkspaceSave` saves a project session. `:RexWorkspaceRestore` restores files, splits, folds, tabs and the working directory. Save modified buffers before restoring. |

Tasks run in your shell. One task is tracked at a time. Successful panes close by default. Failed panes remain for inspection until the next run. Use `:copen` to inspect errors that match `errorformat`. Set `close_on_success = false`, `focus = true`, or `quickfix = false` in `tasks` to change these defaults. Closing Neovim leaves the Rex process running.

The first REPL and agent sends each ask you to choose a terminal. Select a running REPL or agent carefully. Both submit with Enter by default. Set `submit = false` on either module to send raw input without an extra Enter. A terminal can still execute embedded newlines. Agent prompts include the file path, line range and selected text. Set `agent = { diagnostics = true, diff = true }` to include diagnostics in that range and the current file's unstaged Git diff.

### Open files and restore workspaces

Add the plugin's `bin` directory to your shell's `PATH` to use the optional Bash launcher. It requires `realpath`.

```sh
rex-nvim src/main.rs:42:3
```

The launcher uses Neovim RPC to open one file in an editor started in the same Rex session and Git worktree. Outside Git, the working directory identifies the project. If no editor matches, it starts Neovim. Flags and multiple files go directly to Neovim.

Workspace saves use `:mksession` under `stdpath("state")/rex`. Rex owns terminal layouts and running programs. On Neovim 0.12+, saving also reports a resume command to Rex when supported. Automatic restart depends on your [Rex resume rules](https://www.superlogical.com/rex/docs/customize/resume-rules). To trust only session files in the default plugin state directory, you can add this to Rex's config. Session files contain executable Vim commands, so keep this directory private.

```lua
rex.set("resume.trust.nvim", {
  command = { "nvim", "-S", rex.match.under("~/.local/state/nvim/rex") },
})
```

### Lua API

Use full Rex IDs. Neovim uses its terminal's `REX_BLOCK` by default. For a shared process, pass `block` explicitly to `setup`. Use `client` when several Rex apps are attached.

```lua
local rex = require("rex")
if rex.is_available() then
  local id = rex.pane.split({ direction = "right", focus = false })
  rex.pane.send(id, "pwd", true)
  rex.pane.focus(id)
end
```

- `rex.pane.close(id)`, `rex.window.new({ name = "Logs" })`, `rex.session.switch(id)` and `rex.action(name, args)` delegate to Rex.
- `rex.run(command, opts)` returns a task pane ID. `rex.notify(message, state)` uses Rex activity when enabled on Neovim 0.12+ and Neovim notifications otherwise.
- `rex.theme.current()` returns the selected Rex theme. `rex.on("theme_changed", callback)` watches Neovim colorscheme changes. Other event names subscribe to `rex events` for this session. Call the returned function to unsubscribe.
- `require("rex.repl").operator` works as an expression mapping for sending a motion or text object.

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
for test in tests/*.lua; do nvim --headless -u NONE -i NONE -l "$test" || exit 1; done
# On a Mac with Rex installed
nvim --headless -u NONE -i NONE -l tests/themes.lua live
```
