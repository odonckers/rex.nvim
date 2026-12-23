local core = require("rex.core")
local M = {}

function M.notify(message, state)
  state = state or "done"
  assert(
    vim.tbl_contains({ "working", "done", "error", "blocked", "idle", "clear" }, state),
    "Unknown Rex state"
  )
  if not vim.api.nvim_ui_send or #vim.api.nvim_list_uis() == 0 then
    return vim.notify(message, state == "error" and vim.log.levels.ERROR or vim.log.levels.INFO)
  end
  local text = vim.base64.encode(vim.fn.strcharpart(message:gsub("%c", " "), 0, 512))
  vim.api.nvim_ui_send("\027]7501;state=" .. state .. ":app=nvim:id=neovim:msg=" .. text .. "\027\\")
end

function M.setup()
  core.activity = true
  core.cmd("RexNotify", function(cmd)
    M.notify(cmd.args)
  end, { nargs = "+" })
  core.cmd("RexClear", function()
    M.notify("", "clear")
  end)
end

return M
