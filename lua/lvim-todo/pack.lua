-- lvim-todo.pack: what this plugin takes from other plugins. lvim-pack installs `requires` and loads them first; `optional` is used
-- when it happens to be there and is never installed for this plugin's sake.
---@module "lvim-todo.pack"

return {
    requires = {
        "lvim-tech/lvim-utils",
        "lvim-tech/lvim-fuzzy-picker",
    },
    optional = {
        "lvim-tech/lvim-hud",
        "lvim-tech/lvim-icons",
        "lvim-tech/lvim-ts",
    },
}
