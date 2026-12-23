local core = require("rex.core")
local target = require("rex.target")
local M = {}
local select_target, send = target.new("Send to coding agent")
local opts = {}

function M.target()
  select_target()
end

local function context(first, last, visual)
  local path = vim.api.nvim_buf_get_name(0)
  local parts = {
    ("%s:%d-%d"):format(path ~= "" and path or "[No Name]", first, last),
    target.text(first, last, visual),
  }
  if opts.diagnostics then
    for _, diagnostic in ipairs(vim.diagnostic.get(0)) do
      local line = diagnostic.lnum + 1
      if line >= first and line <= last then
        table.insert(parts, ("Line %d: %s"):format(line, diagnostic.message))
      end
    end
  end
  if opts.diff and path ~= "" then
    local diff = vim
      .system({
        "git",
        "-C",
        vim.fs.dirname(path),
        "--literal-pathspecs",
        "diff",
        "--no-ext-diff",
        "--no-textconv",
        "--",
        path,
      }, { text = true })
      :wait()
    if diff.code == 0 and diff.stdout ~= "" then
      table.insert(parts, diff.stdout)
    end
  end
  return table.concat(parts, "\n")
end

function M.ask(prompt, first, last, visual)
  first = first or vim.fn.line(".")
  local body = context(first, last or first, visual)
  local function submit(question)
    if question and question:find("%S") then
      send(question .. "\n\n" .. body, opts.submit ~= false)
    end
  end
  if prompt and prompt ~= "" then
    return submit(prompt)
  end
  core.input("Ask coding agent", submit)
end

function M.setup(config)
  opts = config or {}
  core.cmd("RexAgentTarget", M.target)
  core.cmd("RexDiff", function(cmd)
    vim.api.nvim_cmd(
      { cmd = "diffsplit", args = { cmd.fargs[1] }, mods = { vertical = true }, magic = { file = false } },
      {}
    )
  end, { nargs = 1, complete = "file" })
  for _, action in ipairs({ "Ask", "Explain", "Review", "Fix" }) do
    core.cmd("Rex" .. action, function(c)
      local prompt = c.args
      if action ~= "Ask" then
        prompt = action .. " this code. " .. prompt
      end
      M.ask(vim.trim(prompt), c.line1, c.line2, c.range > 0)
    end, { range = true, nargs = "*" })
  end
end

return M
