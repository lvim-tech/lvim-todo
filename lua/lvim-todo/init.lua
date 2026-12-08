-- lvim-todo: TODO / FIXME / BUG / NOTE … comments — a sign in the gutter and the word in its colour, jumps
-- between them, and `:LvimTodo` listing every one of the project in lvim-picker.
--
---@module "lvim-todo"

local api = vim.api
local config = require("lvim-todo.config")
local buffers = require("lvim-todo.buffers")
local highlights = require("lvim-todo.highlights")
local utils = require("lvim-utils.utils")
local hl = require("lvim-utils.highlight")

local M = {}

--- Move to the next keyword of the buffer.
---@param kind? string
function M.next(kind)
    buffers.jump(1, kind)
end

--- Move to the previous keyword of the buffer.
---@param kind? string
function M.prev(kind)
    buffers.jump(-1, kind)
end

--- List the project's keywords in the finder.
---@param kind? string  start filtered to this kind
function M.search(kind)
    require("lvim-todo.search").open(kind)
end

--- Show or hide the marks in the buffers.
function M.toggle()
    buffers.enabled = not buffers.enabled
    buffers.refresh_all()
end

---@param args string[]
local function command(args)
    local sub = args[1] or "search"
    local kind = args[2] and args[2]:upper() or nil
    if config.keywords[sub:upper()] then
        sub, kind = "search", sub:upper()
    end
    if sub == "search" then
        M.search(kind)
    elseif sub == "next" then
        M.next(kind)
    elseif sub == "prev" then
        M.prev(kind)
    elseif sub == "toggle" then
        M.toggle()
    elseif sub == "refresh" then
        buffers.refresh_all()
    else
        vim.notify("lvim-todo: unknown subcommand " .. sub, vim.log.levels.WARN)
    end
end

--- Configure lvim-todo. Idempotent.
---@param opts? table  see lvim-todo.config
function M.setup(opts)
    utils.merge(config, opts or {})
    hl.bind(highlights.build)

    local group = api.nvim_create_augroup("LvimTodo", { clear = true })
    api.nvim_create_autocmd({ "BufReadPost", "BufWinEnter", "FileType", "TextChanged", "TextChangedI" }, {
        group = group,
        callback = function(ev)
            buffers.schedule(ev.buf)
        end,
    })
    api.nvim_create_autocmd("BufWipeout", {
        group = group,
        callback = function(ev)
            buffers.forget(ev.buf)
        end,
    })

    api.nvim_create_user_command("LvimTodo", function(cmd)
        command(cmd.fargs)
    end, {
        nargs = "*",
        desc = "TODO comments: search (default) | next | prev | toggle | refresh | <KIND>",
        complete = function()
            return vim.list_extend({ "search", "next", "prev", "toggle", "refresh" }, vim.deepcopy(config.order))
        end,
    })

    if config.mappings.next then
        vim.keymap.set("n", config.mappings.next, function()
            M.next()
        end, { desc = "Next TODO comment" })
    end
    if config.mappings.prev then
        vim.keymap.set("n", config.mappings.prev, function()
            M.prev()
        end, { desc = "Previous TODO comment" })
    end

    -- the plugin may be loaded after files are already open
    buffers.refresh_all()
end

return M
