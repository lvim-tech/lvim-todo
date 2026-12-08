-- lvim-todo: the live configuration table. setup() merges user overrides into it in place, so every
-- require("lvim-todo.config") reader sees the effective values.
--
---@module "lvim-todo.config"

---@class LvimTodoKeyword
---@field icon string    the sign (a Nerd glyph; an image where lvim-icons draws UI icons as images)
---@field color string   a lvim-utils palette name ("red", "blue", …) or "#rrggbb"
---@field alt string[]   other words that mean the same

---@class LvimTodoConfig
---@field keywords table<string, LvimTodoKeyword>  the kinds, by their main word
---@field order string[]            the order of the kinds in the finder's filter bar
---@field signs boolean             a sign in the gutter on the keyword's line
---@field sign_priority integer     the sign's priority against other signs
---@field highlight { keyword: boolean, text: boolean }  colour the word itself / the rest of the line
---@field comments_only boolean     match only inside comments
---@field debounce integer          ms of quiet after an edit before a buffer is read again
---@field max_lines integer         a longer buffer is left alone
---@field exclude { filetype: string[] }  filetypes that are never read
---@field search { command: string, args: string[], layout?: string, max_filesize: integer }
---@field mappings { next: string|false, prev: string|false }

---@type LvimTodoConfig
return {
    -- A kind is matched as `WORD:` or `WORD(name):`, the word in capitals exactly as written here.
    keywords = {
        FIX = { icon = "\u{f188}", color = "red", alt = { "FIXME", "BUG" } },
        TODO = { icon = "\u{f00c}", color = "blue", alt = {} },
        HACK = { icon = "\u{f490}", color = "red", alt = {} },
        WARN = { icon = "\u{f071}", color = "orange", alt = { "WARNING" } },
        PERF = { icon = "\u{f0520}", color = "orange", alt = { "OPTIM", "PERFORMANCE", "OPTIMIZE" } },
        NOTE = { icon = "\u{f082e}", color = "blue", alt = { "INFO" } },
        TEST = { icon = "\u{f45e}", color = "cyan", alt = { "TESTING", "PASSED", "FAILED" } },
    },
    order = { "FIX", "TODO", "HACK", "WARN", "PERF", "NOTE", "TEST" },
    signs = true,
    sign_priority = 8,
    highlight = { keyword = true, text = true },
    -- Inside comments only: by the treesitter tree where the buffer has a parser, else by the syntax group or a
    -- comment marker earlier on the line.
    comments_only = true,
    debounce = 150,
    max_lines = 20000,
    exclude = { filetype = {} },
    -- `:LvimTodo` — ripgrep over the working directory, shown in lvim-picker.
    search = {
        command = "rg",
        args = { "--vimgrep", "--no-heading", "--color=never", "--hidden", "--glob=!.git" },
        layout = nil, -- "area" | "float" | "bottom"; nil follows lvim-picker
        max_filesize = 1024 * 1024, -- bytes; a bigger file is listed by its comment markers, not parsed
    },
    -- Jump to the next / previous keyword of the buffer; `false` leaves the key alone.
    mappings = { next = "]t", prev = "[t" },
}
