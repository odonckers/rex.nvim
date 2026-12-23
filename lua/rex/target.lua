local core = require("rex.core")
local M = {}

function M.text(first, last, visual)
  local from, to = vim.fn.getpos("'<"), vim.fn.getpos("'>")
  if visual and first == from[2] and last == to[2] and vim.fn.visualmode() ~= "" then
    return table.concat(vim.fn.getregion(from, to, { type = vim.fn.visualmode() }), "\n")
  end
  return table.concat(vim.api.nvim_buf_get_lines(0, first - 1, last, false), "\n")
end

local function foreground(id)
  local result = core.json({ "block", "call", "-s", core.block(), "-b", id, "process" })
  if type(result.foreground) ~= "table" then
    error("No foreground process in Rex pane")
  end
  return assert(result.foreground.pid, "Missing foreground PID")
end

function M.new(title)
  local block, pid
  local function target(callback)
    core.pick_pane(title, function(id, expected)
      if not id then
        return
      end
      local current = foreground(id)
      assert(not expected or expected == current, "Rex pane process changed. Select the target again.")
      block, pid = id, current
      if callback then
        callback(id)
      end
    end)
  end
  local function send(text, submit)
    if text == "" then
      return
    end
    if not block then
      return target(function(id)
        core.send(id, text, submit)
      end)
    end
    local pinned = block
    block = nil
    if foreground(pinned) ~= pid then
      error("Rex pane process changed. Select the target again.")
    end
    block = pinned
    core.send(block, text, submit)
  end
  return target, send
end

return M
