local M = {}
local token = vim.env.OSC7577_TOKEN

local function session()
  local root = vim.fs.root(0, ".git") or vim.fn.getcwd()
  local dir = vim.fn.stdpath("state") .. "/rex"
  vim.fn.mkdir(dir, "p", 448)
  return dir .. "/" .. vim.fn.sha256(root) .. ".vim"
end

local function resume(file)
  if not token or not vim.api.nvim_ui_send or #vim.api.nvim_list_uis() == 0 then
    return
  end
  local command = "clear=1"
  if file then
    command = "argv=" .. table.concat(vim.tbl_map(vim.base64.encode, { "nvim", "-S", file }), ",")
  end
  -- Rex tracks the TUI process, which is the parent of Neovim's server.
  local body = ("pid=%d:time=%d:%s"):format(vim.uv.os_getppid(), os.time(), command)
  vim.api.nvim_ui_send("\027]7577;" .. body .. ":mac=" .. vim.fn.sha256(body .. ":" .. token) .. "\027\\")
end

function M.save()
  local file = session()
  local previous = vim.o.sessionoptions
  vim.o.sessionoptions = "buffers,curdir,folds,tabpages,winsize"
  local ok, err = pcall(vim.cmd.mksession, { args = { file }, bang = true })
  vim.o.sessionoptions = previous
  if not ok then
    error(err)
  end
  resume(file)
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = vim.api.nvim_create_augroup("RexResume", { clear = true }),
    callback = function()
      resume()
    end,
  })
end

function M.restore()
  local file = session()
  assert(vim.fn.filereadable(file) == 1, "No saved Rex workspace for this project")
  assert(#vim.fn.getbufinfo({ bufmodified = 1 }) == 0, "Save changes before restoring this workspace")
  vim.cmd.source(vim.fn.fnameescape(file))
end

function M.setup()
  local core = require("rex.core")
  core.cmd("RexWorkspaceSave", M.save)
  core.cmd("RexWorkspaceRestore", M.restore)
end

return M
