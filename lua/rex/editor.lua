local M = {}

local function socket(path)
  local core = require("rex.core")
  local session = core.json({ "session", "inspect", core.block(), "--json" }).session_id
  local root = vim.fs.root(path, ".git") or vim.fn.getcwd()
  local key = vim.fn.sha256(session .. "/" .. (vim.uv.fs_realpath(root) or root))
  local dir = vim.fn.stdpath("state") .. "/rex"
  vim.fn.mkdir(dir, "p", 448)
  return dir .. "/" .. key:sub(1, 24) .. ".sock"
end

function M.open(path, line, col)
  vim.api.nvim_cmd({ cmd = "edit", args = { path }, mods = { hide = true }, magic = { file = false } }, {})
  vim.fn.cursor(line or 1, col or 1)
end

function M.setup()
  local core = require("rex.core")
  core.cmd("RexOpen", function(cmd)
    local path = table.concat(cmd.fargs, " ")
    if vim.uv.fs_stat(path) then
      return M.open(path)
    end
    local file, line, col = path:match("^(.+):(%d+):(%d+)$")
    if not file then
      file, line = path:match("^(.+):(%d+)$")
    end
    M.open(file or path, tonumber(line), tonumber(col))
  end, { nargs = "+", complete = "file" })
  if not (vim.env.REX_BLOCK or core.block_id) then
    return
  end
  local address = socket(vim.fn.argc() > 0 and vim.fn.argv(0) or vim.fn.getcwd())
  local ok, err = pcall(vim.fn.serverstart, address)
  if not ok and not vim.uv.fs_stat(address) then
    error(err)
  end
end

local function redirect()
  local path = vim.fn.fnamemodify(arg[1], ":p")
  local channel = vim.fn.sockconnect("pipe", socket(path), { rpc = true })
  if channel == 0 then
    return false
  end
  vim.rpcrequest(
    channel,
    "nvim_exec_lua",
    [[
    local core = require("rex.core")
    core.call({ "focus", "-s", core.block(), core.block() })
    require("rex.editor").open(...)
  ]],
    { path, tonumber(arg[2]), tonumber(arg[3]) }
  )
  return true
end

if ... == nil then
  vim.opt.runtimepath:prepend(vim.fs.dirname(vim.fs.dirname(vim.fs.dirname(arg[0]))))
  local ok, opened = pcall(redirect)
  os.exit(ok and opened and 0 or 1)
end

return M
