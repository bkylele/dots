vim.g.mapleader = ' '
vim.g.maplocalleader = '\\'

vim.cmd('cabbrev W update')
vim.cmd('cabbrev w update')

vim.keymap.set('n', '<c-c>', '<esc>')
vim.keymap.set('t', '<c-[>', '<c-\\><c-n>')
vim.keymap.set('i', 'jk', '<esc>')

vim.keymap.set('v', 'v', 'V')

vim.keymap.set('n', '<a-s-o>', '[<space>', { remap = true })
vim.keymap.set('n', '<a-o>', ']<space>', { remap = true })

-- emacs style movement in insert mode
vim.keymap.set('i', '<c-n>', '<C-o>j')
vim.keymap.set('i', '<c-p>', '<C-o>k')
vim.keymap.set('i', '<c-a>', '<C-o>^')
vim.keymap.set('i', '<c-e>', '<C-o>$')
vim.keymap.set('i', '<c-f>', '<right>')
vim.keymap.set('i', '<c-b>', '<left>')
vim.keymap.set('i', '<m-f>', '<C-o>W')
vim.keymap.set('i', '<m-b>', '<C-o>B')
vim.keymap.set('i', '<c-d>', '<C-o>dl')
vim.keymap.set('i', '<m-d>', '<C-o>dW')
vim.keymap.set('c', '<c-a>', '<home>')
vim.keymap.set('c', '<c-e>', '<end>')
vim.keymap.set('c', '<c-b>', '<left>')
vim.keymap.set('c', '<m-f>', '<c-right>')
vim.keymap.set('c', '<m-b>', '<c-left>')
vim.keymap.set('c', '<c-d>', '<delete>')
vim.keymap.set('c', '<m-d>', '<c-right><c-w><delete>')

vim.keymap.set('n', '<c-d>'     , '<c-d>zz')
vim.keymap.set('n', '<c-u>'     , '<c-u>zz')

vim.keymap.set('i', '<c-s-j>'   , '<c-o><cmd>.move+1<cr>')
vim.keymap.set('i', '<c-s-k>'   , '<c-o><cmd>.move-2<cr>')
vim.keymap.set('v', '<c-j>'     , ':move\'>+1<cr>gv')
vim.keymap.set('v', '<c-k>'     , ':move\'<-2<cr>gv')

vim.keymap.set('n', 'gf'     , 'gF', {desc = '"gf" but take into account line number'})
vim.keymap.set('n', '<c-w><c-f>', '<cmd>vertical wincmd F<cr>', {desc = '"<c-w><c-f>" but split vertically and take into account line number'})

vim.keymap.set('n', 'gyy'       , 'yygcc', { remap = true })
vim.keymap.set('v', 'gy'        , 'ygvgc', { remap = true })

vim.keymap.set('n', '<leader>pv', '<cmd>Ex<cr>')
vim.keymap.set('n', '<leader>pf', '<cmd>FzfLua files<cr>',            { desc = 'Find file' })
vim.keymap.set('n', '<leader>pp', '<cmd>FzfLua blines<cr>',           { desc = 'Search current file lines' })
vim.keymap.set('n', '<leader>pb', '<cmd>FzfLua buffers<cr>',          { desc = 'Search current file lines' })
vim.keymap.set('n', '<leader>ps', '<cmd>FzfLua live_grep<cr>',        { desc = 'Grep in project' })
vim.keymap.set('n', '<leader>pS', 'yiw<cmd>FzfLua live_grep<cr><c-\\><c-n>pa',        { desc = 'Grep in project with word under cursor' })
vim.keymap.set({'n', 'v'}, '<leader>s' , ':s/',                       { desc = 'Start substitue on current selection'})
vim.keymap.set('v', '<leader>n' , ':norm ',                           { desc = 'Start norm on current selection'})

-- `<leader>l` toggles a highlight on the current line; `:noh` clears all of them.
-- Uses extmarks rather than @/ so the nohlsearch package doesn't clear it.
local line_hl_ns = vim.api.nvim_create_namespace('line-highlight')
vim.keymap.set('n', '<leader>l', function()
    local row = vim.fn.line('.') - 1
    local marks = vim.api.nvim_buf_get_extmarks(0, line_hl_ns, { row, 0 }, { row, -1 }, {})
    if #marks > 0 then
        for _, mark in ipairs(marks) do vim.api.nvim_buf_del_extmark(0, line_hl_ns, mark[1]) end
    else
        vim.api.nvim_buf_set_extmark(0, line_hl_ns, row, 0, { line_hl_group = 'Search' })
    end
end, { desc = 'Toggle highlight on current line' })
vim.api.nvim_create_autocmd('CmdlineLeave', {
    pattern = ':',
    callback = function()
        if vim.v.event.abort or not vim.fn.getcmdline():match('^%s*noh') then return end
        for _, buf in ipairs(vim.api.nvim_list_bufs()) do
            vim.api.nvim_buf_clear_namespace(buf, line_hl_ns, 0, -1)
        end
    end,
})

vim.keymap.set('n', '<leader>L', ':noh<cr>')


-- `]q`/`[q` move in quickfix, using `]`/`[` to repeat; any other
-- key restores whatever `]`/`[` mapped to before.
local repeat_active, repeat_running = false, false
local repeat_actions, saved_maps

-- save any pre-existing buffer-local `[`/`]` maps we're about to overwrite
local function save_bracket_maps()
    saved_maps = {}
    for _, map in ipairs(vim.api.nvim_buf_get_keymap(0, 'n')) do
        if map.lhs == '[' or map.lhs == ']' then
            saved_maps[#saved_maps + 1] = map
            vim.keymap.del('n', map.lhs, { buffer = true })
        end
    end
end

local function stop_repeat()
    if not repeat_active then return end
    repeat_active = false
    pcall(vim.keymap.del, 'n', '[')
    pcall(vim.keymap.del, 'n', ']')
    for _, map in ipairs(saved_maps) do
        vim.fn.mapset('n', false, map)
    end
end

local function run_repeat(action)
    repeat_running = true
    local ok, err = pcall(action)
    repeat_running = false
    if not ok then
        stop_repeat()
        error(err)
    end
end

local function start_repeat(previous, next, initial)
    save_bracket_maps()
    repeat_actions, repeat_active = { previous, next }, true

    vim.keymap.set('n', '[', function() run_repeat(repeat_actions[1]) end, { nowait = true, silent = true })
    vim.keymap.set('n', ']', function() run_repeat(repeat_actions[2]) end, { nowait = true, silent = true })
    run_repeat(initial)
end

local function repeatable(suffix, label, previous, next)
    vim.keymap.set('n', '[' .. suffix, function() start_repeat(previous, next, previous) end,
        { desc = label .. ': previous' })
    vim.keymap.set('n', ']' .. suffix, function() start_repeat(previous, next, next) end,
        { desc = label .. ': next' })
end

vim.on_key(function(_, typed)
    if repeat_active and not repeat_running and typed ~= '[' and typed ~= ']' then stop_repeat() end
end, vim.api.nvim_create_namespace('bracket-repeat'))

repeatable('q', 'Quickfix',
    -- :cnext falls back on :cfirst to emulate wrapping, same for :cprev
    function() if not pcall(vim.cmd.cprevious) then vim.cmd.clast() end end,
    function() if not pcall(vim.cmd.cnext) then vim.cmd.cfirst() end end)
repeatable('d', 'Diagnostic',
    function() vim.diagnostic.jump({ count = -1 }) end,
    function() vim.diagnostic.jump({ count = 1 }) end)
