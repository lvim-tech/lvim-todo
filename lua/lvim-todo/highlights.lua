-- lvim-todo.highlights: the groups of every kind, from the shared palette (overridable by a colorscheme).
--
---@module "lvim-todo.highlights"

local config = require("lvim-todo.config")

local M = {}

--- `LvimTodo{Sign,Word,Text}<KIND>` for every kind.
---@param colors table  the live lvim-utils palette
---@return table<string, table>
function M.build(colors)
    local groups = {}
    for kind, k in pairs(config.keywords) do
        local fg = k.color:sub(1, 1) == "#" and k.color or colors[k.color] or colors.blue
        groups["LvimTodoSign" .. kind] = { fg = fg }
        groups["LvimTodoWord" .. kind] = { fg = fg, bold = true }
        groups["LvimTodoText" .. kind] = { fg = fg }
    end
    return groups
end

return M
