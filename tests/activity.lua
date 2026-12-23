vim.opt.runtimepath:prepend(vim.fn.getcwd())
local out = {}
vim.api.nvim_ui_send = function(data)
  table.insert(out, data)
end
vim.api.nvim_list_uis = function()
  return { {} }
end
vim.env.OSC7577_TOKEN = "dummy-token-replace-me"
vim.env.XDG_STATE_HOME = vim.fn.tempname()
local core = require("rex.core")
require("rex.activity").setup()
core.notify("ready", "done")
assert(out[1] == "\027]7501;state=done:app=nvim:id=neovim:msg=" .. vim.base64.encode("ready") .. "\027\\")
vim.cmd.RexClear()
assert(out[2]:find("state=clear:app=nvim:id=neovim", 1, true))
require("rex.workspace").save()
local body, mac = out[3]:match("^\027%]7577;(.+):mac=(%x+)\027\\$")
assert(body:find("pid=" .. vim.uv.os_getppid() .. ":", 1, true))
assert(mac == vim.fn.sha256(body .. ":dummy-token-replace-me"))
assert(body:find(vim.base64.encode(vim.v.this_session), 1, true))
print("Rex activity and workspace resume passed")
