-- lvim-todo: :checkhealth lvim-todo.
--
---@module "lvim-todo.health"

local config = require("lvim-todo.config")

local M = {}

--- Run the health report.
function M.check()
    local health = vim.health
    health.start("lvim-todo")

    if vim.fn.has("nvim-0.13") == 1 then
        health.ok("Neovim >= 0.13")
    else
        health.error("Neovim >= 0.13 is required")
    end
    for _, mod in ipairs({ "lvim-utils.utils", "lvim-picker" }) do
        if pcall(require, mod) then
            health.ok(mod .. " found")
        else
            health.error(mod .. " not found (required)")
        end
    end
    if vim.fn.executable(config.search.command) == 1 then
        health.ok(config.search.command .. " found (:LvimTodo)")
    else
        health.error(config.search.command .. " not found — :LvimTodo cannot search")
    end

    local bad = 0
    for kind, k in pairs(config.keywords) do
        if type(k.icon) ~= "string" or type(k.color) ~= "string" or not kind:match("^[%u_]+$") then
            health.error(("keywords.%s needs a capital name, an icon and a color"):format(kind))
            bad = bad + 1
        end
        if not vim.tbl_contains(config.order, kind) then
            health.warn(("keywords.%s is not in `order` — it gets no filter button"):format(kind))
        end
    end
    if bad == 0 then
        health.ok("keywords valid")
    end
end

return M
