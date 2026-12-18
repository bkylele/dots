vim.keymap.set('n', '<leader>u',  '<cmd>UndotreeShow | UndotreeFocus<cr>',      { desc = 'Open and focus Undotree' })
vim.keymap.set('n', '<c-w><c-g>', '<cmd>NoNeckPain<cr>',                        { desc = 'Toggle NoNeckPain' })
vim.keymap.set('n', '<leader>g',  '<cmd>G<cr>',                                 { desc = 'Open Git summary' })

local ls = require('luasnip')
require('luasnip.loaders.from_snipmate').lazy_load()
vim.keymap.set({'i'}, '<tab>', function()
    if ls.expand_or_jumpable() then
        ls.expand_or_jump(1)
    else
        local key = vim.api.nvim_replace_termcodes('<tab>', true, false, true)
        vim.api.nvim_feedkeys(key, 'n', false)
    end
end, { silent = true, remap = true })
vim.keymap.set({'i', 's'}, '<s-tab>', function() ls.jump(-1) end, {silent = true})
vim.keymap.set({'i', 's'}, '<c-y>', function()
    if ls.choice_active() then
        ls.change_choice(1)
    end
end, {silent = true})

require('fzf-lua').setup({})

require("no-neck-pain").setup({
    buffers = {
        left = {
            scratchPad = {
                enabled = true,
                fileName = "notes",
                location = "~/dox/",
            },
            bo = {
                filetype = "md"
            },
        }
    },
})

require('oil').setup({
    columns = {
        'icon',
        'permissions',
        'size',
        'mtime',
    },

    skip_confirm_for_simple_edits = true,
    watch_for_changes = true,
    view_options = { show_hidden = true, },
})
vim.keymap.set('n', '<leader>pv', '<cmd>Oil<cr>', { desc = 'Open Oil' })

require('lean').setup({ mappings = true })

vim.g.coqtail_noimap = 1
vim.api.nvim_create_autocmd("FileType", {
  pattern = "coq",
  callback = function()
      vim.keymap.set({'n', 'i'}, '<c-j>', '<cmd>RocqNext<cr>', { buffer = true })
      vim.keymap.set({'n', 'i'}, '<c-k>', '<cmd>RocqUndo<cr>', { buffer = true })
  end,
})

require('render-markdown').setup({
    file_types = { 'markdown', 'codecompanion' },
})

-- -- Chat agent, run over ACP (claude-agent-acp / codex-acp).
-- -- To switch to Codex, swap which `agent` line is commented out.
-- local agent = 'claude_code'
-- -- local agent = 'codex'

-- local function chat_open_file(path, lnum)
--     -- reuse the other split if there's exactly one, otherwise open a new one
--     local chat_win = vim.api.nvim_get_current_win()
--     local others = vim.tbl_filter(function(win)
--         return win ~= chat_win and vim.api.nvim_win_get_config(win).relative == ''
--     end, vim.api.nvim_tabpage_list_wins(0))
--     if #others == 1 then
--         vim.api.nvim_set_current_win(others[1])
--     else
--         -- split next to the last used window so the chat keeps its width
--         local prev = vim.fn.win_getid(vim.fn.winnr('#'))
--         if vim.tbl_contains(others, prev) then vim.api.nvim_set_current_win(prev) end
--         vim.cmd.vsplit()
--     end
--     vim.cmd.edit(vim.fn.fnameescape(path))
--     if lnum then pcall(vim.api.nvim_win_set_cursor, 0, { tonumber(lnum), 0 }) end
-- end

-- -- the default `gR` only uses <cfile>, so it silently does nothing on markdown
-- -- links like [map.lua](lua/config/map.lua#L41) and `path:line` references
-- local function chat_goto_file()
--     local line, col = vim.api.nvim_get_current_line(), vim.fn.col('.')
--     local target
--     for s, dest, e in line:gmatch('()%[[^%]]*%]%(([^)]+)%)()') do
--         if s <= col and col < e then target = dest break end
--     end
--     target = target or vim.fn.expand('<cWORD>'):gsub('^[`\'"(]+', ''):gsub('[`\'".,)]+$', '')
--     local path, lnum = target:match('^(.-)#L(%d+)')
--     if not path then path, lnum = target:match('^(.-):(%d+)') end
--     path = vim.fs.normalize(path or target)
--     if vim.uv.fs_stat(path) then return chat_open_file(path, lnum) end
--     -- the agent often writes partial paths (`map.lua`, `config/map.lua`), so
--     -- fuzzy-find it, jumping straight there if there's only one match
--     require('fzf-lua').files({
--         query = vim.fn.fnamemodify(path, ':.'),
--         fzf_opts = { ['--select-1'] = true },
--         actions = {
--             ['default'] = function(selected, opts)
--                 local file = require('fzf-lua').path.entry_to_file(selected[1], opts)
--                 chat_open_file(file.path, lnum)
--             end,
--         },
--     })
-- end

-- -- the default `gf` only folds code blocks in your own messages
-- local function chat_fold_code(chat)
--     local query = vim.treesitter.query.parse('markdown', '(fenced_code_block) @code')
--     local tree = vim.treesitter.get_parser(chat.bufnr, 'markdown'):parse()[1]
--     vim.opt_local.foldmethod = 'manual'
--     for _, node in query:iter_captures(tree:root(), chat.bufnr) do
--         local start_row, _, end_row, end_col = node:range()
--         if end_col > 0 then end_row = end_row + 1 end
--         vim.cmd(('%d,%dfold'):format(start_row + 1, end_row))
--     end
-- end

-- require('codecompanion').setup({
--     -- opts = { log_level = "DEBUG" },
--     interactions = {
--         chat = {
--             adapter = { name = "claude_code" },
--             keymaps = {
--                 goto_file_under_cursor = { modes = { n = { 'gR', 'gF' } }, callback = chat_goto_file },
--                 fold_code = { callback = chat_fold_code },
--             },
--         },
--         -- :CodeCompanionCLI runs the agent's TUI in a terminal buffer
--         cli = {
--             agent = "claude_code",
--             agents = {
--                 claude_code = {
--                     cmd = "claude",
--                     args = {},
--                     description = "Claude Code CLI",
--                     provider = "terminal",
--                 },
--             },
--         },
--     },
--     adapters = {
--         acp = {
--             claude_code = function()
--                 local f = vim.fn.expand("~/.local/share/claude-oauth-token")
--                 return require("codecompanion.adapters").extend("claude_code", {
--                     env = { CLAUDE_CODE_OAUTH_TOKEN = vim.fn.filereadable(f) == 1 and vim.fn.readfile(f)[1] or nil },
--                 })
--             end,
--         },
--     },
--     extensions = {
--         history = {
--             enabled = true,
--             opts = {
--                 picker = 'fzf-lua',
--                 auto_generate_title = false,
--             },
--         },
--         spinner = {},
--     },
--     display = {
--         chat = {
--             window = {
--                 layout = 'vertical',
--                 position = 'right',
--                 -- width = 0.35,
--             },
--         },
--     },
-- })
-- vim.keymap.set({'n', 'v'}, '<leader>aa', '<cmd>CodeCompanionChat Toggle<cr>', { desc = 'Toggle CodeCompanion chat' })
-- vim.keymap.set({'n', 'v'}, '<leader>at', '<cmd>CodeCompanionCLI<cr>',         { desc = 'Toggle CodeCompanion chat' })
-- vim.keymap.set('v',        '<leader>as', '<cmd>CodeCompanionChat Add<cr>',    { desc = 'Add selection to chat' })
-- vim.keymap.set({'n', 'v'}, '<leader>ap', '<cmd>CodeCompanionActions<cr>',     { desc = 'CodeCompanion actions' })
-- vim.keymap.set('n',        '<leader>ah', '<cmd>CodeCompanionHistory<cr>',     { desc = 'CodeCompanion history' })
