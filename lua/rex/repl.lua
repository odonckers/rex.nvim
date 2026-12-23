local core = require("rex.core")
local target = require("rex.target")
local M = {}
local select_target, send = target.new("Send to REPL")
local opts = {}

function M.target()
  select_target()
end

function M.send(text)
  send(text, opts.submit ~= false)
end

function M.operator(kind)
  if not kind then
    vim.go.operatorfunc = "v:lua.require'rex.repl'.operator"
    return "g@"
  end
  local types = { char = "v", line = "V", block = "\22" }
  local region =
    vim.fn.getregion(vim.fn.getpos("'["), vim.fn.getpos("']"), { type = types[kind], exclusive = false })
  M.send(table.concat(region, "\n"))
end

local function cell()
  local marker = [[^\s*[#/-]*\s*%%]]
  local first = vim.fn.search(marker, "bcnW") + 1
  local next_marker = vim.fn.search(marker, "nW")
  M.send(target.text(first, next_marker == 0 and -1 or next_marker - 1))
end

function M.setup(config)
  opts = config or {}
  core.cmd("RexReplTarget", M.target)
  core.cmd("RexSend", function(c)
    M.send(target.text(c.line1, c.line2, c.range > 0))
  end, { range = true })
  core.cmd("RexSendLine", function()
    M.send(vim.api.nvim_get_current_line())
  end)
  core.cmd("RexSendBuffer", function()
    M.send(target.text(1, -1))
  end)
  core.cmd("RexSendCell", cell)
end

return M
