-- lvim-todo.search: `:LvimTodo` — ripgrep over the working directory for the keywords, the hits that are not
-- in a comment dropped, the rest listed in lvim-picker with a filter button per kind.
--
---@module "lvim-todo.search"

local config = require("lvim-todo.config")
local match = require("lvim-todo.match")

local M = {}

---@class LvimTodoItem
---@field path string
---@field lnum integer
---@field col integer   1-based
---@field kind string
---@field text string
---@field icon string
---@field icon_hl string

--- The ripgrep pattern of every known word.
---@return string
function M.pattern()
    local words = vim.tbl_keys(match.words())
    table.sort(words)
    return ("\\b(%s)(\\([^)]*\\))?:"):format(table.concat(words, "|"))
end

--- The hits of one file, comments only: parsed with its filetype's treesitter parser where there is one.
---@param path string
---@param lines string[]  the whole file, or nil-filled up to the matched lines when too big to parse
---@param whole? string   the file's text, when it was read whole
---@return LvimTodoHit[]
local function file_hits(path, lines, whole)
    local ft = vim.filetype.match({ filename = path, contents = lines }) or ""
    local parser
    local lang = ft ~= "" and (vim.treesitter.language.get_lang(ft) or ft) or nil
    if whole and lang then
        local ok, p = pcall(vim.treesitter.get_string_parser, whole, lang)
        parser = ok and p or nil
    end
    local ok_cs, cs = pcall(vim.filetype.get_option, ft, "commentstring")
    return match.find(lines, { parser = parser, commentstring = ok_cs and cs or nil })
end

--- Turn ripgrep's `--vimgrep` output into the items to list.
---@param out string
---@param cwd string
---@return LvimTodoItem[]
function M.items(out, cwd)
    local files, order = {}, {}
    for line in vim.gsplit(out, "\n", { plain = true }) do
        local path, lnum, _, text = (line:gsub("^%./", "")):match("^(.-):(%d+):(%d+):(.*)$")
        if path then
            if not files[path] then
                files[path] = {}
                order[#order + 1] = path
            end
            files[path][tonumber(lnum)] = (text:gsub("\r$", ""))
        end
    end
    table.sort(order)

    local items = {}
    for _, path in ipairs(order) do
        local full = vim.fs.joinpath(cwd, path)
        local stat = vim.uv.fs_stat(full)
        local lines, whole = {}, nil
        if stat and stat.size <= config.search.max_filesize then
            local fd = io.open(full, "r")
            if fd then
                whole = fd:read("*a")
                fd:close()
                lines = vim.split(whole, "\n", { plain = true })
            end
        end
        if not whole then
            local last = 0
            for lnum in pairs(files[path]) do
                last = math.max(last, lnum)
            end
            for i = 1, last do
                lines[i] = files[path][i] or ""
            end
        end
        for _, h in ipairs(file_hits(full, lines, whole)) do
            items[#items + 1] = {
                path = full,
                lnum = h.lnum,
                col = h.col + 1,
                kind = h.kind,
                text = ("%s:%d  %s"):format(path, h.lnum, vim.trim(lines[h.lnum]:sub(h.col + 1))),
                icon = config.keywords[h.kind].icon,
                icon_hl = "LvimTodoSign" .. h.kind,
            }
        end
    end
    return items
end

--- The finder's filter bar: All, then one button per kind that has hits.
---@param items LvimTodoItem[]
---@param active? string
---@return table[]
local function filters(items, active)
    local present = {}
    for _, it in ipairs(items) do
        present[it.kind] = true
    end
    local buttons = { { id = "all", label = "All", key = "a" } }
    for _, kind in ipairs(config.order) do
        if present[kind] then
            buttons[#buttons + 1] = {
                id = kind,
                label = kind,
                hl = "LvimTodoWord" .. kind,
                hl_active = "LvimTodoWord" .. kind,
                predicate = function(it)
                    return it.kind == kind
                end,
            }
        end
    end
    return { { id = "kind", active = (active and present[active]) and active or "all", buttons = buttons } }
end

--- Open the finder.
---@param items LvimTodoItem[]
---@param kind? string  the filter to start with
local function present(items, kind)
    require("lvim-picker").open({
        title = "TODO",
        key = "lvim-todo",
        layout = config.search.layout,
        items = items,
        filters = filters(items, kind),
        preview_file_of = function(it)
            return { path = it.path, lnum = it.lnum, col = it.col }
        end,
        on_confirm = function(it)
            vim.cmd("normal! m'")
            vim.cmd.edit(vim.fn.fnameescape(it.path))
            pcall(vim.api.nvim_win_set_cursor, 0, { it.lnum, it.col - 1 })
            vim.cmd("normal! zvzz")
        end,
    })
end

--- Search the working directory and list what was found.
---@param kind? string  start filtered to this kind
function M.open(kind)
    local cwd = vim.fn.getcwd()
    local cmd = { config.search.command }
    vim.list_extend(cmd, config.search.args)
    vim.list_extend(cmd, { "-e", M.pattern(), "." })
    if vim.fn.executable(config.search.command) ~= 1 then
        vim.notify("lvim-todo: " .. config.search.command .. " is not installed", vim.log.levels.ERROR)
        return
    end
    vim.system(
        cmd,
        { cwd = cwd, text = true },
        vim.schedule_wrap(function(res)
            -- ripgrep: 0 = hits, 1 = none, anything else is a failure
            if res.code > 1 then
                vim.notify("lvim-todo: " .. vim.trim(res.stderr or ""), vim.log.levels.ERROR)
                return
            end
            local items = M.items(res.stdout or "", cwd)
            if #items == 0 then
                vim.notify("lvim-todo: nothing found", vim.log.levels.INFO)
                return
            end
            present(items, kind)
        end)
    )
end

return M
