local M = {}

function M.setup(opts)
  local group = vim.api.nvim_create_augroup("RexTitle", { clear = true })
  local function update()
    local parts = { "%t%m", "%y" }
    local project = vim.fs.root(0, ".git") or vim.fn.getcwd()
    table.insert(parts, vim.fs.basename(project))
    local branch = vim.b.gitsigns_head
    if branch and branch ~= "" then
      table.insert(parts, branch)
    end
    local count = vim.diagnostic.count(0)
    local errors, warnings = count[1] or 0, count[2] or 0
    if errors + warnings > 0 then
      table.insert(parts, ("E%d W%d"):format(errors, warnings))
    end
    for i = 3, #parts do
      parts[i] = parts[i]:gsub("%%", "%%%%"):gsub("%c", "")
    end
    vim.o.titlestring = opts.format or table.concat(parts, " · ")
  end
  vim.o.title = true
  update()
  vim.api.nvim_create_autocmd(
    { "BufEnter", "DirChanged", "FileType", "DiagnosticChanged", "FocusGained" },
    { group = group, callback = update }
  )
  vim.api.nvim_create_autocmd("User", { group = group, pattern = "GitSignsUpdate", callback = update })
end

return M
