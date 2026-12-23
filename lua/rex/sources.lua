local pickers = require("rex.pickers")
local M = {}

local function recent(listed)
  local buffers = vim.fn.getbufinfo(listed and { buflisted = 1 } or vim.empty_dict())
  table.sort(buffers, function(a, b)
    if a.lastused == b.lastused then
      return a.bufnr > b.bufnr
    end
    return a.lastused > b.lastused
  end)
  return buffers
end

local function locations(title, entries)
  local rows = {}
  for i, entry in ipairs(entries) do
    local buf = entry.bufnr
    local name = entry.filename or (buf and vim.api.nvim_buf_get_name(buf)) or ""
    local path = name == "" and "[No Name]" or vim.fn.fnamemodify(name, ":~:.")
    local label = entry.text and vim.trim(entry.text):gsub("%s+", " ") or ""
    local position = entry.lnum and (":%d:%d"):format(entry.lnum, entry.col or 1) or ""
    rows[i] = {
      id = tostring(i),
      title = label ~= "" and label or path,
      subtitle = label ~= "" and path .. position or nil,
      detail = entry.detail or entry.type,
    }
  end
  pickers.pick({ title = title, items = rows }, function(id)
    local entry = entries[tonumber(id)]
    if not entry then
      return
    end
    if entry.bufnr and entry.bufnr > 0 then
      vim.cmd.buffer({ args = { tostring(entry.bufnr) }, mods = { hide = true } })
    else
      vim.api.nvim_cmd(
        { cmd = "edit", args = { entry.filename }, mods = { hide = true }, magic = { file = false } },
        {}
      )
    end
    if entry.lnum then
      vim.fn.cursor(entry.lnum, math.max(1, entry.col or 1))
      vim.cmd("normal! zv")
    end
  end)
end

function M.buffers()
  local entries = {}
  for _, buf in ipairs(recent(true)) do
    table.insert(entries, {
      bufnr = buf.bufnr,
      detail = ("%d%s"):format(buf.bufnr, buf.changed == 1 and " [+]" or ""),
    })
  end
  locations("Buffers", entries)
end

function M.oldfiles()
  local entries, seen = {}, {}
  local function add(name)
    if name == "" or seen[name] or vim.fn.filereadable(name) == 0 then
      return
    end
    seen[name] = true
    table.insert(entries, { filename = name })
  end
  for _, buf in ipairs(recent()) do
    if buf.lastused > 0 then
      add(buf.name)
    end
  end
  for _, name in ipairs(vim.v.oldfiles) do
    add(name)
  end
  locations("Recent files", entries)
end

function M.marks()
  local entries = {}
  for _, mark in
    ipairs(vim.list_extend(vim.fn.getmarklist(vim.api.nvim_get_current_buf()), vim.fn.getmarklist()))
  do
    local buf, line, col = unpack(mark.pos)
    local text = buf > 0 and vim.fn.getbufline(buf, line)[1] or ""
    table.insert(entries, {
      bufnr = buf,
      filename = mark.file,
      lnum = line,
      col = col,
      text = mark.mark .. "  " .. (text or ""),
    })
  end
  locations("Marks", entries)
end

function M.diagnostics()
  locations("Diagnostics", vim.diagnostic.toqflist(vim.diagnostic.get()))
end

local function results(list)
  locations(list.title, list.items)
end

function M.symbols()
  vim.lsp.buf.document_symbol({ loclist = false, on_list = results })
end

function M.workspace_symbols()
  pickers.input({ prompt = "Workspace symbols" }, function(query)
    if query then
      vim.lsp.buf.workspace_symbol(query, { on_list = results })
    end
  end)
end

function M.references()
  vim.lsp.buf.references(nil, { on_list = results })
end

return M
