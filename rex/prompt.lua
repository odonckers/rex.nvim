-- Load in Rex's init.lua. Only server-side actions can open Rex's custom UI.
rex.action({
  name = "rex_nvim_prompt",
  title = "Neovim Prompt",
  args = { title = "string", items = "array?", value = "string?" },
  run = function(_, args)
    local ask = args.items and rex.ui.pick or rex.ui.input
    local value, reason = ask(args)
    return { value = value, reason = reason }
  end,
})
