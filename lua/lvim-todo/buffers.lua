-- lvim-todo.buffers: the marks of the open buffers — a sign on the line, the coloured word and text — kept
-- up to date after edits, and the jumps between them. The signs are persistent extmarks (not drawn by a
-- decoration provider) so that any gutter, lvim-hud's included, can read them.
--
---@module "lvim-todo.buffers"

local api = vim.api
local config = require("lvim-todo.config")
local match = require("lvim-todo.match")

local M = {}

M.ns = api.nvim_create_namespace("lvim-todo")

---@type table<integer, uv.uv_timer_t>
local timers = {}

---@param buf integer
---@return boolean
local function wanted(buf)
    return api.nvim_buf_is_loaded(buf)
        and vim.bo[buf].buftype == ""
        and not vim.tbl_contains(config.exclude.filetype, vim.bo[buf].filetype)
        and api.nvim_buf_line_count(buf) <= config.max_lines
end

--- The keywords of a loaded buffer.
---@param buf integer
---@return LvimTodoHit[]
function M.hits(buf)
    local ok, parser = pcall(vim.treesitter.get_parser, buf, nil, { error = false })
    return match.find(api.nvim_buf_get_lines(buf, 0, -1, false), {
        buf = buf,
        parser = ok and parser or nil,
        commentstring = vim.bo[buf].commentstring,
    })
end

--- Read `buf` again and replace its marks.
---@param buf integer
function M.refresh(buf)
    if not api.nvim_buf_is_valid(buf) then
        return
    end
    api.nvim_buf_clear_namespace(buf, M.ns, 0, -1)
    if not M.enabled or not wanted(buf) then
        return
    end
    for _, h in ipairs(M.hits(buf)) do
        local row = h.lnum - 1
        if config.signs then
            api.nvim_buf_set_extmark(buf, M.ns, row, 0, {
                sign_text = config.keywords[h.kind].icon,
                sign_hl_group = "LvimTodoSign" .. h.kind,
                priority = config.sign_priority,
            })
        end
        if config.highlight.keyword then
            api.nvim_buf_set_extmark(buf, M.ns, row, h.col, {
                end_col = h.fin,
                hl_group = "LvimTodoWord" .. h.kind,
                priority = 200, -- over treesitter's own comment highlights
            })
        end
        if config.highlight.text then
            local line = api.nvim_buf_get_lines(buf, row, row + 1, false)[1]
            if #line > h.fin then
                api.nvim_buf_set_extmark(buf, M.ns, row, h.fin, {
                    end_col = #line,
                    hl_group = "LvimTodoText" .. h.kind,
                    priority = 200,
                })
            end
        end
    end
end

--- Refresh `buf` after `config.debounce` ms without another request.
---@param buf integer
function M.schedule(buf)
    local timer = timers[buf]
    if not timer then
        timer = assert(vim.uv.new_timer())
        timers[buf] = timer
    end
    timer:stop()
    timer:start(
        config.debounce,
        0,
        vim.schedule_wrap(function()
            M.refresh(buf)
        end)
    )
end

--- Drop the timer of a wiped buffer.
---@param buf integer
function M.forget(buf)
    local timer = timers[buf]
    if timer then
        timer:stop()
        timer:close()
        timers[buf] = nil
    end
end

M.enabled = true

--- Mark every loaded buffer again (after setup, a toggle, a config change).
function M.refresh_all()
    for _, buf in ipairs(api.nvim_list_bufs()) do
        M.refresh(buf)
    end
end

--- Move to the next (`dir` = 1) or previous (-1) keyword of the current buffer, wrapping around.
---@param dir 1|-1
---@param kind? string  only this kind
function M.jump(dir, kind)
    local buf = api.nvim_get_current_buf()
    local hits = vim.tbl_filter(function(h)
        return not kind or h.kind == kind
    end, M.hits(buf))
    if #hits == 0 then
        vim.notify("lvim-todo: nothing in this buffer", vim.log.levels.INFO)
        return
    end
    local row, col = unpack(api.nvim_win_get_cursor(0))
    for _ = 1, vim.v.count1 do
        local target
        for i = 1, #hits do
            local h = hits[dir == 1 and i or #hits - i + 1]
            if (dir == 1 and (h.lnum > row or (h.lnum == row and h.col > col)))
                or (dir == -1 and (h.lnum < row or (h.lnum == row and h.col < col)))
            then
                target = h
                break
            end
        end
        target = target or hits[dir == 1 and 1 or #hits]
        row, col = target.lnum, target.col
    end
    vim.cmd("normal! m'")
    api.nvim_win_set_cursor(0, { row, col })
    vim.cmd("normal! zv")
end

return M
