# lvim-todo

`TODO:`, `FIXME:`, `BUG:`, `NOTE:` … comments: a **sign in the gutter**, the word and the text after it **in the
kind's colour**, **jumps** between them and a **project-wide list** in
[lvim-picker](https://github.com/lvim-tech/lvim-fuzzy-picker) with a filter button per kind.

A word counts when it is written in capitals, followed by a colon (`TODO:` or `TODO(name):`) and stands **inside a
comment** — by the treesitter tree where the language has a parser, otherwise by the syntax group or a comment
marker earlier on the line. A `"TODO: …"` in a string is left alone.

[![License: BSD-3-Clause](https://img.shields.io/badge/License-BSD--3--Clause-blue.svg)](https://github.com/lvim-tech/lvim-todo/blob/main/LICENSE)

## Requirements

- Neovim **>= 0.13**
- [lvim-utils](https://github.com/lvim-tech/lvim-utils)
- [lvim-fuzzy-picker](https://github.com/lvim-tech/lvim-fuzzy-picker) (the list)
- [ripgrep](https://github.com/BurntSushi/ripgrep) (the search)
- optional: [lvim-hud](https://github.com/lvim-tech/lvim-hud) and
  [lvim-icons](https://github.com/lvim-tech/lvim-icons) — the gutter signs as images in `mode = "material"`

## Installation

### lvim-installer (recommended)

```lua
require("lvim-installer").install("lvim-todo")
```

### Native (vim.pack)

lvim-pack reads `lua/lvim-todo/pack.lua` and installs the required plugins by itself; other plugin managers do not,
so list them.

```lua
vim.pack.add({
    "https://github.com/lvim-tech/lvim-utils",
    "https://github.com/lvim-tech/lvim-fuzzy-picker",
    "https://github.com/lvim-tech/lvim-todo",
})
require("lvim-todo").setup()
```

## Kinds

| Kind   | Also written                          | Colour |
| ------ | ------------------------------------- | ------ |
| `FIX`  | `FIXME`, `BUG`                        | red    |
| `TODO` |                                       | blue   |
| `HACK` |                                       | red    |
| `WARN` | `WARNING`                             | orange |
| `PERF` | `OPTIM`, `PERFORMANCE`, `OPTIMIZE`    | orange |
| `NOTE` | `INFO`                                | blue   |
| `TEST` | `TESTING`, `PASSED`, `FAILED`         | cyan   |

## Commands and keys

| Command                     | Action                                                      |
| --------------------------- | ----------------------------------------------------------- |
| `:LvimTodo`                 | List the keywords of the working directory                  |
| `:LvimTodo FIX`             | The same list, filtered to one kind                         |
| `:LvimTodo next [KIND]`     | Jump to the next one in the buffer (`]t`, counts work)      |
| `:LvimTodo prev [KIND]`     | Jump to the previous one (`[t`)                             |
| `:LvimTodo toggle`          | Hide / show the marks                                       |
| `:LvimTodo refresh`         | Read the open buffers again                                 |

The search reads the files on disk, so an unsaved line is listed after the buffer is written.

`]t` / `[t` replace Neovim's built-in `:tnext` / `:tprevious` mappings; set `mappings.next` / `mappings.prev` to
`false` to keep those.

## Setup

The full default configuration:

```lua
require("lvim-todo").setup({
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
})
```

## Highlight groups

`LvimTodoSign<KIND>` (the sign), `LvimTodoWord<KIND>` (the word and its colon), `LvimTodoText<KIND>` (the rest of
the line). They follow the lvim palette and can be overridden by a colorscheme.

## Lua API

`require("lvim-todo")`: `setup(opts)`, `search(kind?)`, `next(kind?)`, `prev(kind?)`, `toggle()`.

## License

BSD-3-Clause.
