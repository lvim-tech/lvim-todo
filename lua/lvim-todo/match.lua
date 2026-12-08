-- lvim-todo.match: finding the keywords in text and telling whether a position is inside a comment. Used
-- by both the open buffers and the project search, so the two always agree.
--
---@module "lvim-todo.match"

local config = require("lvim-todo.config")

local M = {}

---@class LvimTodoHit
---@field lnum integer   1-based line
---@field col integer    0-based byte column of the word
---@field fin integer    0-based byte column after the colon
---@field word string    the word as written
---@field kind string    the kind it belongs to

-- Comment markers looked for before the word when neither a parser nor syntax can answer.
local MARKERS = { "--", "//", "/*", "<!--", "#", ";", "%", '"', "*" }

--- word → kind, from the live config.
---@return table<string, string>
function M.words()
    local out = {}
    for kind, k in pairs(config.keywords) do
        out[kind] = kind
        for _, alt in ipairs(k.alt or {}) do
            out[alt] = kind
        end
    end
    return out
end

--- Every `WORD:` / `WORD(name):` of a known word in `lines` (comments not looked at yet).
---@param lines string[]
---@return LvimTodoHit[]
function M.candidates(lines)
    local words = M.words()
    local hits = {}
    for lnum, line in ipairs(lines) do
        if line:find(":", 1, true) then
            local from = 1
            while true do
                local s, e, word = line:find("%f[%w_]([%u_]+)", from)
                if not s then
                    break
                end
                from = e + 1
                local kind = words[word]
                if kind then
                    local fin = line:match("^:()", e + 1) or line:match("^%b():()", e + 1)
                    if fin then
                        hits[#hits + 1] = { lnum = lnum, col = s - 1, fin = fin - 1, word = word, kind = kind }
                    end
                end
            end
        end
    end
    return hits
end

--- Whether the treesitter `parser` has a comment node around (row0, col0). Injected languages count; the
--- "comment" parser (it only marks words inside a comment) is not asked.
---@param parser vim.treesitter.LanguageTree
---@param row integer
---@param col integer
---@return boolean
local function ts_in_comment(parser, row, col)
    local found = false
    parser:for_each_tree(function(tree, ltree)
        if found or ltree:lang() == "comment" then
            return
        end
        local node = tree:root():named_descendant_for_range(row, col, row, col + 1)
        while node do
            if node:type():find("comment") then
                found = true
                return
            end
            node = node:parent()
        end
    end)
    return found
end

--- Whether a comment marker stands before column `col` of `line`.
---@param line string
---@param col integer
---@param commentstring? string
---@return boolean
local function has_marker(line, col, commentstring)
    local head = line:sub(1, col)
    local own = commentstring and vim.trim((commentstring:match("^(.-)%%s") or ""))
    if own and own ~= "" and head:find(own, 1, true) then
        return true
    end
    for _, m in ipairs(MARKERS) do
        -- a bare "*" is a block comment's continuation line only at the line's start
        if m == "*" then
            if head:match("^%s*%*") then
                return true
            end
        elseif head:find(m, 1, true) then
            return true
        end
    end
    return false
end

--- The hits of `lines` that are inside a comment (all of them with `comments_only = false`).
---@param lines string[]
---@param ctx { buf?: integer, parser?: vim.treesitter.LanguageTree, commentstring?: string }
---@return LvimTodoHit[]
function M.find(lines, ctx)
    local hits = M.candidates(lines)
    if #hits == 0 or not config.comments_only then
        return hits
    end
    local parser = ctx.parser
    if parser then
        parser:parse(true)
    end
    local buf = ctx.buf
    local syntax = not parser and buf ~= nil and vim.bo[buf].syntax ~= ""
    return vim.tbl_filter(function(h)
        if parser then
            return ts_in_comment(parser, h.lnum - 1, h.col)
        end
        if syntax then
            local id = vim.api.nvim_buf_call(buf --[[@as integer]], function()
                return vim.fn.synIDtrans(vim.fn.synID(h.lnum, h.col + 1, 1))
            end)
            if vim.fn.synIDattr(id, "name") == "Comment" then
                return true
            end
        end
        return has_marker(lines[h.lnum], h.col, ctx.commentstring)
    end, hits)
end

return M
