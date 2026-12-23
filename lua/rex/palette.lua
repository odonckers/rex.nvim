local core = require("rex.core")
local M = {}
local options, last = {}, nil

local actions = {
  definition = function()
    vim.lsp.buf.definition()
  end,
  code_action = function()
    vim.lsp.buf.code_action()
  end,
  format = function()
    vim.lsp.buf.format({ async = true })
  end,
  workspace_save = function()
    require("rex.workspace").save()
  end,
  workspace_restore = function()
    require("rex.workspace").restore()
  end,
  run = function()
    vim.cmd.RexRun()
  end,
  terminal = function()
    require("rex").pane.split({ direction = "below" })
  end,
}

function M.pick(name)
  local fallback = options.fallback
  if not require("rex").is_available() then
    assert(fallback, "No picker fallback configured")
    return fallback(name)
  end
  if name == "resume" then
    if last then
      return last()
    end
    return vim.notify("No previous picker")
  end
  local overflow = fallback
    and function(query)
      last = function()
        fallback("resume")
      end
      fallback(name, query)
    end
  local function start(open)
    last = open
    open()
  end
  if name == "live_grep" and overflow then
    return overflow()
  end
  if name == "files" then
    return start(function()
      require("rex.search").files(overflow)
    end)
  end
  if name == "grep" then
    return require("rex.pickers").input({ prompt = "Search project" }, function(query)
      if query and query:find("%S") then
        start(function()
          require("rex.search").grep(overflow, query)
        end)
      end
    end)
  end
  local source = assert(require("rex.sources")[name], "Unknown picker: " .. name)
  start(source)
end

-- Return from the Rex action before requesting another palette prompt.
function M.dispatch(name)
  vim.schedule(core.safe(function()
    local action = (options.actions or {})[name] or actions[name]
    if action then
      return action()
    end
    M.pick(name)
  end))
  return 1
end

function M.setup(opts)
  options = opts or {}
  local dir = vim.fn.stdpath("state") .. "/rex"
  vim.fn.mkdir(dir, "p", 448)
  -- A nested editor can share a block with a suspended one.
  local address = ("%s/%s-%d.sock"):format(dir, core.block():sub(7), vim.uv.os_getppid())
  if not vim.tbl_contains(vim.fn.serverlist(), address) then
    vim.fn.serverstart(address)
  end
end

return M
