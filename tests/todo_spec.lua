local config = require("lvim-todo.config")
local match = require("lvim-todo.match")

--- The kinds found in `lines`, as "lnum:kind".
local function found(lines, ctx)
    return vim.tbl_map(function(h)
        return h.lnum .. ":" .. h.kind
    end, match.find(lines, ctx or { commentstring = "-- %s" }))
end

describe("matching")

it("takes a word with a colon, its alternatives and an owner", function()
    eq(
        { "1:FIX", "2:TODO", "3:WARN" },
        found({ "-- BUG: sdf", "x = 1 -- TODO(me): later", "# WARNING: careful" })
    )
end)

it("leaves a word without a colon, inside another word or in small letters", function()
    eq({}, found({ "-- BUG here", "-- DEBUG: no", "-- todo: no", "-- MY_TODO: no" }))
end)

it("skips what is not in a comment (no parser: by the marker)", function()
    eq({}, found({ "BUG: plain text", "label BUG: no marker" }))
end)

it("asks the treesitter tree where there is a parser", function()
    local src = 'local s = "-- TODO: in a string"\n-- TODO: in a comment\n--[[\nNOTE: in a block\n]]'
    local ok, parser = pcall(vim.treesitter.get_string_parser, src, "lua")
    if not ok then
        return skip("treesitter", "no lua parser")
    end
    eq({ "2:TODO", "4:NOTE" }, found(vim.split(src, "\n"), { parser = parser }))
end)

describe("buffers")

local buffers = require("lvim-todo.buffers")

local function scratch(lines)
    local buf = vim.api.nvim_create_buf(true, false)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].commentstring = "-- %s"
    vim.api.nvim_set_current_buf(buf)
    return buf
end

it("signs the line and colours the word and the text", function()
    local buf = scratch({ "x = 1", "-- BUG: sdf" })
    buffers.refresh(buf)
    local marks = vim.api.nvim_buf_get_extmarks(buf, buffers.ns, 0, -1, { details = true })
    eq(3, #marks)
    local seen = {}
    for _, m in ipairs(marks) do
        eq(1, m[2], "row")
        seen[m[4].sign_hl_group or m[4].hl_group] = true
    end
    truthy(seen.LvimTodoSignFIX and seen.LvimTodoWordFIX and seen.LvimTodoTextFIX)
    vim.api.nvim_buf_delete(buf, { force = true })
end)

it("jumps forward and back, wrapping around", function()
    local buf = scratch({ "-- TODO: one", "x", "-- NOTE: two" })
    vim.api.nvim_win_set_cursor(0, { 1, 3 })
    buffers.jump(1)
    eq({ 3, 3 }, vim.api.nvim_win_get_cursor(0))
    buffers.jump(1)
    eq({ 1, 3 }, vim.api.nvim_win_get_cursor(0))
    buffers.jump(-1)
    eq({ 3, 3 }, vim.api.nvim_win_get_cursor(0))
    vim.api.nvim_buf_delete(buf, { force = true })
end)

describe("search")

it("finds the project's comments with ripgrep and drops the rest", function()
    if vim.fn.executable("rg") ~= 1 then
        return skip("search", "no ripgrep")
    end
    local search = require("lvim-todo.search")
    local dir = vim.fn.tempname()
    vim.fn.mkdir(dir .. "/sub", "p")
    vim.fn.writefile({ 'local s = "TODO: string"', "-- TODO: real" }, dir .. "/a.lua")
    vim.fn.writefile({ "# FIXME: here", "FIXME: not a comment" }, dir .. "/sub/b.sh")
    local cmd = vim.list_extend({ config.search.command }, config.search.args)
    vim.list_extend(cmd, { "-e", search.pattern(), "." })
    local out = vim.system(cmd, { cwd = dir, text = true }):wait().stdout
    local got = vim.tbl_map(function(it)
        return it.text
    end, search.items(out, dir))
    eq({ "a.lua:2  TODO: real", "sub/b.sh:1  FIXME: here" }, got)
end)
