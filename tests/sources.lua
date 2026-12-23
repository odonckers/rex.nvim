vim.opt.runtimepath:prepend(vim.fn.getcwd())
vim.o.swapfile = false
vim.o.hidden = false
local tmp = vim.fn.tempname()
vim.fn.mkdir(tmp, "p")
vim.env.XDG_STATE_HOME = tmp
vim.cmd.cd(tmp)
tmp = vim.fn.getcwd()

local first, second = tmp .. "/a | % # name.lua", tmp .. "/b.lua"
vim.fn.writefile({ "first", "second" }, first)
vim.fn.writefile({ "abc", "def" }, second)
local last, choose, query
package.loaded["rex.pickers"] = {
  pick = function(spec, done)
    last = spec
    for _, row in ipairs(spec.items) do
      if row.title:find(choose, 1, true) then
        return done(row.id)
      end
    end
    error("Missing " .. choose .. ": " .. vim.inspect(spec))
  end,
  input = function(_, done)
    done(query)
  end,
}
local sources = require("rex.sources")
vim.cmd.edit("b.lua")
local b = vim.api.nvim_get_current_buf()
vim.api.nvim_buf_set_lines(b, 0, 1, false, { "changed" })
vim.v.oldfiles = { first, first, tmp .. "/missing" }
choose = "a | % #"
sources.oldfiles()
assert(#last.items == 2 and last.items[1].title == "b.lua")
assert(vim.api.nvim_buf_get_name(0) == first)
assert(vim.bo[b].modified and vim.fn.readfile(second)[1] == "abc")
vim.cmd("normal! 2G2lma")
choose = "'a"
vim.cmd("normal! gg")
sources.marks()
assert(vim.deep_equal(vim.api.nvim_win_get_cursor(0), { 2, 2 }))
choose = "b.lua"
sources.buffers()
assert(vim.api.nvim_get_current_buf() == b)
local ns = vim.api.nvim_create_namespace("sources")
vim.diagnostic.set(ns, b, { { lnum = 1, col = 1, message = "a\ndiagnostic", severity = 1 } })
choose = "a diagnostic"
sources.diagnostics()
assert(vim.deep_equal(vim.api.nvim_win_get_cursor(0), { 2, 1 }))
local function show(opts)
  opts.on_list({ title = "LSP", items = { { filename = first, lnum = 2, col = 3, text = "needle" } } })
end
vim.lsp.buf.document_symbol = show
vim.lsp.buf.references = function(_, opts)
  show(opts)
end
vim.lsp.buf.workspace_symbol = function(value, opts)
  assert(value == query)
  show(opts)
end
choose = "needle"
query = "name"
for _, fn in ipairs({ sources.symbols, sources.references, sources.workspace_symbols }) do
  vim.cmd.buffer(b)
  fn()
  assert(vim.api.nvim_buf_get_name(0) == first)
  assert(vim.deep_equal(vim.api.nvim_win_get_cursor(0), { 2, 2 }))
end
print("Rex editor locations passed")
