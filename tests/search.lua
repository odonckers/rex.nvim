vim.opt.runtimepath:prepend(vim.fn.getcwd())
local temp = vim.fn.tempname()
vim.fn.mkdir(temp .. "/.git", "p")
temp = vim.uv.fs_realpath(temp)
vim.cmd.cd(temp)
vim.o.swapfile = false

local spec, choose, overflow
package.loaded["rex.pickers"] = {
  pick = function(rows, done)
    spec, choose = rows, done
  end,
}
local search = require("rex.search")
local function fallback(query)
  overflow = query or "files"
end
local function wait()
  assert(
    vim.wait(5000, function()
      return spec or overflow
    end),
    "search did not complete"
  )
end
local file = "file % # | :15:3.lua"
vim.fn.writefile({ "top", "  Needle", "needle" }, file)
vim.fn.writefile({ "needle" }, ".hidden.txt")
vim.fn.writefile({ "needle" }, ".git/ignored")
search.files(fallback)
wait()
assert(#spec.items == 2)
for _, row in ipairs(spec.items) do
  if row.title == file then
    choose(row.id)
  end
end
assert(vim.api.nvim_buf_get_name(0) == temp .. "/" .. file)
spec = nil
search.grep(fallback, "needle --*.lua")
wait()
assert(#spec.items == 2)
choose(spec.items[1].id)
assert(vim.deep_equal(vim.api.nvim_win_get_cursor(0), { 2, 2 }))
spec = nil
search.grep(fallback, "Needle")
wait()
assert(#spec.items == 1)
spec = nil
vim.fn.writefile(vim.fn["repeat"]({ "test" }, 2001), "many")
search.grep(fallback, "test")
wait()
assert(overflow == "test" and not spec)
overflow = nil
search.grep(nil, "test")
wait()
assert(#spec.items == 2001)
spec = nil
for i = 1, 2001 do
  assert(vim.uv.fs_close(assert(vim.uv.fs_open("file" .. i, "w", 384))))
end
search.files(fallback)
wait()
assert(overflow == "files" and not spec)
print("Rex file search, grep, globs, navigation and overflow passed")
