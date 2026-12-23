vim.opt.runtimepath:prepend(vim.fn.getcwd())
local temp = vim.fn.tempname()
vim.fn.mkdir(temp .. "/.git", "p")
temp = vim.uv.fs_realpath(temp)
vim.env.XDG_STATE_HOME = temp
vim.env.REX_BLOCK = "block:123"
local calls = {}
package.loaded["rex.core"] = {
  block = function()
    return vim.env.REX_BLOCK
  end,
  json = function()
    return { session_id = "session:abc" }
  end,
  call = function(args)
    table.insert(calls, args)
  end,
  cmd = function(name, callback, opts)
    vim.api.nvim_create_user_command(name, callback, opts or {})
  end,
}
vim.o.swapfile = false
local root = vim.fn.getcwd()
vim.cmd.cd(temp)
vim.fn.mkdir(temp .. "/lua/rex", "p")
vim.fn.mkdir(temp .. "/bin", "p")
local function copy(path)
  assert(vim.uv.fs_copyfile(root .. "/" .. path, temp .. "/" .. path))
end
copy("bin/rex-nvim")
copy("lua/rex/editor.lua")
vim.fn.writefile({
  'return {block=function() return "block:234" end,json=function() return {session_id=vim.env.FAKE_SESSION or "session:abc"} end}',
}, temp .. "/lua/rex/core.lua")
vim.fn.writefile({
  "#!/bin/sh",
  '[ "$1" = "-l" ] || exit 2',
  'exec "' .. vim.v.progpath .. '" "$@"',
}, temp .. "/bin/nvim")
vim.fn.setfperm(temp .. "/bin/nvim", "rwx------")
local file = temp .. "/one # | % ' example.lua"
vim.fn.writefile({ "hello", "world" }, file)
local editor = require("rex.editor")
editor.setup()
local job = vim.system(
  { temp .. "/bin/rex-nvim", file .. ":2:3" },
  { env = { PATH = temp .. "/bin:" .. vim.env.PATH } }
)
assert(vim.wait(3000, function()
  return not not calls[1] or job:is_closing()
end))
local result = job:wait(1000)
assert(result.code == 0, result.stderr .. result.code)
assert(vim.deep_equal(calls[1], { "focus", "-s", "block:123", "block:123" }))
assert(vim.api.nvim_buf_get_name(0) == file, vim.api.nvim_buf_get_name(0))
assert(vim.deep_equal(vim.api.nvim_win_get_cursor(0), { 2, 2 }))
local other = vim
  .system(
    { temp .. "/bin/rex-nvim", file },
    { env = { PATH = temp .. "/bin:" .. vim.env.PATH, FAKE_SESSION = "session:def" } }
  )
  :wait(3000)
assert(other.code == 2, "expected a new Neovim in a different session")
assert(#calls == 1)
local workspace = require("rex.workspace")
workspace.setup()
vim.cmd.vsplit()
local options = vim.o.sessionoptions
vim.cmd.RexWorkspaceSave()
assert(vim.o.sessionoptions == options)
vim.cmd.only()
vim.cmd.RexWorkspaceRestore()
assert(#vim.api.nvim_tabpage_list_wins(0) == 2)
assert(vim.api.nvim_buf_get_name(0) == file)
print("Rex file handling and workspace restore passed")
