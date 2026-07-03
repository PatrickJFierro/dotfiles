" ==================== PLUGINS ==================== "
" Plugin manager initialization - vim-plug manages all plugins
call plug#begin('~/.vim/vim-plug-plugins')

" UI and Visual Enhancements
Plug 'vim-airline/vim-airline'                    " Customizable statusline/tabline
Plug 'folke/tokyonight.nvim'                      " Tokyo Night color scheme (matches tmux)
Plug 'ghifarit53/tokyonight-vim'                  " Provides the 'tokyonight' airline theme
Plug 'scrooloose/nerdtree'                        " File tree explorer
Plug 'ryanoasis/vim-devicons'                     " File type icons for NerdTree

" File Navigation and Search
Plug 'junegunn/fzf', { 'dir': '~/.fzf', 'do': './install --all' }  " Installs fzf binary
Plug 'ibhagwan/fzf-lua'                           " Lua-native fzf UI for nvim

" Code Completion and Snippets
Plug 'neovim/nvim-lspconfig'                      " LSP client configurations
Plug 'williamboman/mason.nvim'                    " LSP/DAP/linter installer
Plug 'williamboman/mason-lspconfig.nvim'          " Bridge mason <-> lspconfig
Plug 'hrsh7th/nvim-cmp'                           " Completion engine
Plug 'hrsh7th/cmp-nvim-lsp'                       " cmp source: LSP
Plug 'hrsh7th/cmp-buffer'                         " cmp source: open buffers
Plug 'hrsh7th/cmp-path'                           " cmp source: filesystem paths
Plug 'sirver/ultisnips'                           " Snippet engine
Plug 'quangnguyen30192/cmp-nvim-ultisnips'        " cmp source: UltiSnips snippets

" Formatting (linting/diagnostics handled by LSP)
Plug 'stevearc/conform.nvim'                      " Formatter runner (prettier, stylua, etc.)

" Visual Feedback and Highlighting
Plug 'OXY2DEV/markview.nvim'                      " Render markdown files

" Text Manipulation and Editing
Plug 'jiangmiao/auto-pairs'                       " Auto-close brackets, quotes, etc.
Plug 'justinmk/vim-sneak'                         " Enhanced motion commands
Plug 'tpope/vim-fugitive'                         " Git wrapper
Plug 'tpope/vim-surround'                         " Manipulate surrounding characters
Plug 'tpope/vim-commentary'                       " Comment/uncomment code easily
Plug 'tpope/vim-repeat'                           " Make . work with plugin maps

" Language Support
Plug 'nvim-treesitter/nvim-treesitter', {'do': ':TSUpdate', 'branch': 'main'}  " AST-based syntax highlighting + indent

" Claude Code Integration
Plug 'nvim-lua/plenary.nvim'                      " Lua utility functions (dependency)
Plug 'greggh/claude-code.nvim'                    " Claude Code Neovim integration

call plug#end()

" Initialize Claude Code plugin
lua require('claude-code').setup()

" ==================== PLUGIN CONFIGURATIONS ==================== "

" Airline (statusline) Settings
let g:airline_powerline_fonts=1                  " Enable powerline font symbols
let g:airline_theme='tokyonight'                 " Airline theme from ghifarit53/tokyonight-vim

" Airline tabline
let g:airline#extensions#tabline#enabled = 1
let g:airline#extensions#tabline#show_buffers = 0     " tabs only, not buffers
let g:airline#extensions#tabline#show_tab_nr = 1
let g:airline#extensions#tabline#tab_nr_type = 1      " show tab number
let g:airline#extensions#tabline#show_splits = 0      " hide split count
let g:airline#extensions#tabline#show_close_button = 0
let g:airline#extensions#tabline#formatter = 'unique_tail_improved'

" Tokyo Night Color Scheme Settings
let g:tokyonight_style = "night"                  " Variants: night (default), storm, moon, day
colorscheme tokyonight-night                      " Apply Tokyo Night color scheme

" NerdTree File Explorer Settings
let NERDTreeMinimalUI=1                           " Clean interface without help text
let NERDTreeShowHidden=1                          " Show hidden files and folders

" UltiSnips Snippet Engine Settings
" cmp + cmp-nvim-ultisnips owns <Tab>/<S-Tab> in insert mode now; disable
" UltiSnips' own mappings so they don't shadow cmp's smart-Tab.
let g:UltiSnipsExpandTrigger       = '<Nul>'
let g:UltiSnipsJumpForwardTrigger  = '<Nul>'
let g:UltiSnipsJumpBackwardTrigger = '<Nul>'

" Auto-Pairs Plugin Settings
let g:AutoPairsShortcutJump = '<C-1>'             " Ctrl+1 to jump between paired characters

" Conform Formatter Settings (replaces ALE)
" Install formatters via mason: :MasonInstall prettier stylua shfmt black
lua << EOF
require('conform').setup({
  formatters_by_ft = {
    javascript      = { 'prettier' },
    typescript      = { 'prettier' },
    javascriptreact = { 'prettier' },
    typescriptreact = { 'prettier' },
    json            = { 'prettier' },
    yaml            = { 'prettier' },
    html            = { 'prettier' },
    css             = { 'prettier' },
    markdown        = { 'prettier' },
    python          = { 'ruff_format' },
    lua             = { 'stylua' },
    go              = { 'goimports', 'gofmt' },
    rust            = { 'rustfmt' },
    sh              = { 'shfmt' },
  },
})
EOF

lua << EOF
require('fzf-lua').setup({
  winopts = {
    backdrop = 100,                       -- disable dim overlay; let terminal transparency show
  },
})
EOF

" Treesitter Settings - AST-based highlighting (replaces vim-polyglot)
"
" nvim-treesitter `main` branch (rewritten for nvim 0.11+). API is
" intentionally minimal: install parsers, then opt in to features per filetype.
" `:TSInstall <lang>` and `:TSUpdate` still work; `install{...}` below is a
" startup-time bootstrap (idempotent, async).
"
" Host dep: requires the `tree-sitter` CLI on $PATH — `main` compiles parsers
" via `tree-sitter build` instead of the master branch's direct cc/make path.
" On macOS install with `brew install tree-sitter-cli` (NOT `tree-sitter`,
" which now ships only the C library). Missing CLI surfaces as
" `ENOENT: 'tree-sitter'` during `:TSUpdate`.
lua << EOF
require('nvim-treesitter').install({
  'lua', 'vim', 'vimdoc', 'query',
  'python', 'javascript', 'typescript', 'tsx',
  'java', 'go', 'rust',
  'html', 'css', 'json', 'yaml', 'toml',
  'markdown', 'markdown_inline',
  'bash',
})

-- Filetypes that get treesitter highlight + indent. Filetype names (not parser
-- names) — nvim core maps `sh→bash`, `help→vimdoc`, `typescriptreact→tsx`, etc.
local ts_filetypes = {
  'lua', 'vim', 'help', 'query',
  'python', 'javascript', 'typescript', 'typescriptreact',
  'java', 'go', 'rust',
  'html', 'css', 'json', 'yaml', 'toml',
  'markdown',
  'sh', 'bash',
}
vim.api.nvim_create_autocmd('FileType', {
  pattern = ts_filetypes,
  callback = function()
    pcall(vim.treesitter.start)
    vim.bo.indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
  end,
})
EOF

" LSP + Completion (replaces YouCompleteMe)
" - mason installs/updates language servers (:Mason to manage)
" - lspconfig wires servers to nvim's built-in LSP client
" - nvim-cmp drives the completion popup; UltiSnips remains the snippet engine
lua << EOF
-- Mason: manages LSP server binaries
require('mason').setup()
require('mason-lspconfig').setup({
  ensure_installed = {
    'lua_ls',         -- Lua
    'pyright',        -- Python
    'ts_ls',          -- TypeScript / JavaScript
    'gopls',          -- Go
    'rust_analyzer',  -- Rust
    'bashls',         -- Bash
    'jsonls',         -- JSON
    'yamlls',         -- YAML
    'html',           -- HTML
    'cssls',          -- CSS
  },
  automatic_installation = true,
})

-- nvim-cmp: completion UI
local cmp = require('cmp')
local ultisnips_map = require('cmp_nvim_ultisnips.mappings')

cmp.setup({
  snippet = {
    expand = function(args) vim.fn['UltiSnips#Anon'](args.body) end,
  },
  mapping = cmp.mapping.preset.insert({
    ['<C-Space>'] = cmp.mapping.complete(),
    ['<C-e>']     = cmp.mapping.abort(),
    ['<CR>']      = cmp.mapping.confirm({ select = true }),
    ['<C-d>']     = cmp.mapping.scroll_docs(-4),
    ['<C-f>']     = cmp.mapping.scroll_docs(4),
    -- Smart Tab: navigate completion menu, expand/jump in active snippet, else fallback.
    ['<Tab>']   = cmp.mapping(function(fb) ultisnips_map.expand_or_jump_forwards(fb) end, { 'i', 's' }),
    ['<S-Tab>'] = cmp.mapping(function(fb) ultisnips_map.jump_backwards(fb) end,         { 'i', 's' }),
  }),
  sources = cmp.config.sources({
    { name = 'nvim_lsp' },
    { name = 'ultisnips' },
  }, {
    { name = 'buffer' },
    { name = 'path' },
  }),
})

-- LSP server setup with cmp capabilities
-- Uses nvim 0.11+ API (vim.lsp.config / vim.lsp.enable). nvim-lspconfig
-- now ships per-server defaults in lsp/<server>.lua which vim.lsp.config
-- merges with this wildcard config automatically.
local capabilities = require('cmp_nvim_lsp').default_capabilities()
vim.lsp.config('*', { capabilities = capabilities })
vim.lsp.enable({
  'lua_ls', 'pyright', 'ts_ls', 'gopls', 'rust_analyzer',
  'bashls', 'jsonls', 'yamlls', 'html', 'cssls',
})

-- LSP keymaps (set on attach so they only apply in LSP buffers)
vim.api.nvim_create_autocmd('LspAttach', {
  callback = function(args)
    local opts = { buffer = args.buf, silent = true }
    vim.keymap.set('n', 'gd',         vim.lsp.buf.definition,     opts)
    vim.keymap.set('n', 'gD',         vim.lsp.buf.declaration,    opts)
    vim.keymap.set('n', 'gi',         vim.lsp.buf.implementation, opts)
    vim.keymap.set('n', 'gr',         vim.lsp.buf.references,     opts)
    vim.keymap.set('n', 'K',          vim.lsp.buf.hover,          opts)
    vim.keymap.set('n', '<Leader>rn', vim.lsp.buf.rename,         opts)
    vim.keymap.set('n', '<Leader>ca', vim.lsp.buf.code_action,    opts)
    vim.keymap.set('n', '[d',         vim.diagnostic.goto_prev,   opts)
    vim.keymap.set('n', ']d',         vim.diagnostic.goto_next,   opts)
  end,
})
EOF


" ==================== HOTKEYS ==================== "

" Set Space as the leader key (prefix for custom shortcuts)
map <Space> <Leader>

" Plugin-specific shortcuts
nnoremap <Leader>p <Cmd>FzfLua files<CR>
nnoremap <Leader>P <Cmd>FzfLua live_grep<CR>
nnoremap <Leader>N :NERDTreeToggle<CR>
nnoremap <Leader>F <Cmd>lua require('conform').format({ async = true, lsp_fallback = true })<CR>

" Colemak-friendly arrow keys.
" hjkl stays as-is (it's still 'next match', 'join line', etc. for muscle memory),
" but <A-h/n/e/i> gives Vim-direction motion on the keys that sit under the right
" hand on Colemak: h=left, n=down, e=up, i=right.
" Normal mode cursor movement
nnoremap <A-h> <Left>
nnoremap <A-n> <Down>
nnoremap <A-e> <Up>
nnoremap <A-i> <Right>

" Visual mode cursor movement  
vnoremap <A-h> <Left>
vnoremap <A-n> <Down>
vnoremap <A-e> <Up>
vnoremap <A-i> <Right>

" Operator-pending mode movement
onoremap <A-h> <Left>
onoremap <A-n> <Down>
onoremap <A-e> <Up>
onoremap <A-i> <Right>

" Leader-based movement shortcuts
nnoremap <Leader>h <Left>
nnoremap <Leader>n <Down>
nnoremap <Leader>e <Up>
nnoremap <Leader>i <Right>

" Leader-based visual selection movement
vnoremap <Leader>h <Left>
vnoremap <Leader>n <Down>
vnoremap <Leader>e <Up>
vnoremap <Leader>i <Right>

" Leader-based operator movement
onoremap <Leader>h <Left>
onoremap <Leader>n <Down>
onoremap <Leader>e <Up>
onoremap <Leader>i <Right>

" Window navigation (split-pane focus) on the same Colemak positions.
" Caveat: in terminal nvim, <C-h> and <Backspace> share a byte (0x08) and
" <C-i> and <Tab> share a byte (0x09); these mappings claim those bytes.
nnoremap <C-h> <C-w><Left>
nnoremap <C-n> <C-w><Down>
nnoremap <C-e> <C-w><Up>
nnoremap <C-i> <C-w><Right>

" Tab navigation (normal mode only — cmp uses Tab/S-Tab in insert mode).
" NOTE: <Tab> here collides with <C-i> above on the same byte; only one wins.
"       To use both, enable iTerm "Report modifiers using CSI u" + nvim >= 0.10.
nnoremap <Tab>   gt
nnoremap <S-Tab> gT


" ==================== VIM SETTINGS ==================== "

" Timeout Settings - Faster key sequence recognition
set ttimeout                                      " Enable timeout for key sequences
augroup FastEscape
    autocmd!
    au InsertEnter * set timeoutlen=0             " No delay when entering insert mode
    au InsertLeave * set timeoutlen=1000          " 1 second timeout when leaving insert
augroup END

" Line Number Settings - Smart relative/absolute numbering
set number relativenumber                         " Show both line numbers and relative numbers
augroup numbertoggle
    autocmd!
    autocmd BufEnter,FocusGained,InsertLeave * set relativenumber      " Relative numbers when focused
    autocmd BufLeave,FocusLost,InsertEnter * set norelativenumber      " Absolute numbers when unfocused
augroup END

" Indentation and Tab Settings
set tabstop=4                                     " Display tabs as 4 spaces wide
set softtabstop=4                                 " Tabs feel like 4 spaces when editing
set shiftwidth=4                                  " Indentation width for auto-indent
set expandtab                                     " Convert tabs to spaces

" General Editor Settings
set hidden                                        " Allow switching buffers without saving
set hlsearch                                      " Highlight search results
set encoding=UTF-8                                " Use UTF-8 encoding
set scrolloff=10                                  " Keep 10 lines visible above/below cursor
set autoread                                      " Reload buffers on external changes
au CursorHold * checktime                         " Rerun external change check after idling

" Swap/undo: drop swap files (no ATTENTION spam from stale swaps or tmux-pane
" duplicate opens) and use persistent undo instead. Trade-off: pre-`:w` crash
" recovery is gone, but post-save history survives restarts.
" `//` in undodir encodes the file's full path so /a/foo and /b/foo don't collide.
set noswapfile
set undofile
set undodir=~/.local/state/nvim/undo//

" Appearance Settings
set termguicolors                                 " Enable 24-bit color support
set background=dark                               " Use dark background variant of themes
hi Normal       guibg=NONE ctermbg=NONE           " Transparent background (active window)
hi NormalNC     guibg=NONE ctermbg=NONE           " Transparent background (inactive windows)
hi NormalFloat  guibg=NONE ctermbg=NONE           " Transparent background (floating windows)

" Extend transparent background to fzf-lua's floating window + preview pane.
hi FzfLuaNormal        guibg=NONE ctermbg=NONE
hi FzfLuaPreviewNormal guibg=NONE ctermbg=NONE
hi FzfLuaBorder        guibg=NONE ctermbg=NONE
hi FzfLuaPreviewBorder guibg=NONE ctermbg=NONE
hi FzfLuaTitle         guibg=NONE ctermbg=NONE
hi FzfLuaPreviewTitle  guibg=NONE ctermbg=NONE

" UI Settings
set shm+=I                                        " Don't show intro message on startup

" Briefly highlight yanked text (replaces vim-highlightedyank).
au TextYankPost * silent! lua vim.highlight.on_yank{timeout=200}

" Python Provider Configuration for Neovim
let g:python3_host_prog = expand('~/.local/bin/pynvim-python')


" ==================== CUSTOM COMMANDS ==================== "

" :Diff [staged|unstaged|all] [path]
"   Open every uncommitted changed file in the repo, one per tab.
"   The first match replaces the current tab's buffer; remaining matches each
"   open in a new tab. Cursor lands on the first match.
"
"   Filters (positional, any order; both optional):
"     staged     -> only files with staged changes (index column non-space)
"     unstaged   -> only files with worktree changes, including untracked
"     all        -> both (default)
"     <path>     -> repo-root-relative directory prefix; limits to files under it
"
"   Examples:
"     :Diff                       " all uncommitted changes
"     :Diff staged                " only staged
"     :Diff src/api               " all changes under src/api/
"     :Diff staged src/api        " staged changes under src/api/
function! s:GitDiffFiles(...) abort
  let l:filter = 'all'
  let l:path = ''
  for l:arg in a:000
    if l:arg ==# 'staged' || l:arg ==# 'unstaged' || l:arg ==# 'all'
      let l:filter = l:arg
    else
      let l:path = substitute(l:arg, '/\+$', '', '')
    endif
  endfor

  let l:root = trim(system('git rev-parse --show-toplevel'))
  if v:shell_error
    echohl ErrorMsg | echom ':Diff -- not in a git repository' | echohl None
    return
  endif

  let l:porcelain = systemlist('git -C ' . shellescape(l:root) . ' status --porcelain')
  if v:shell_error
    echohl ErrorMsg | echom ':Diff -- git status failed' | echohl None
    return
  endif

  let l:files = []
  for l:line in l:porcelain
    if len(l:line) < 4 | continue | endif
    let l:idx  = l:line[0]
    let l:work = l:line[1]
    let l:rest = l:line[3:]

    if l:filter ==# 'staged'
      if l:idx ==# ' ' || l:idx ==# '?' | continue | endif
    elseif l:filter ==# 'unstaged'
      if l:work ==# ' ' | continue | endif
    endif

    " Renames are reported as 'old -> new'; keep the new path.
    let l:arrow = stridx(l:rest, ' -> ')
    if l:arrow >= 0
      let l:rest = l:rest[l:arrow + 4:]
    endif

    " Strip git's quoting for paths with unusual characters.
    if l:rest =~# '^".*"$'
      let l:rest = l:rest[1:-2]
    endif

    if !empty(l:path) && stridx(l:rest, l:path . '/') != 0 && l:rest !=# l:path
      continue
    endif

    call add(l:files, l:root . '/' . l:rest)
  endfor

  if empty(l:files)
    echom ':Diff -- no matching changed files'
    return
  endif

  execute 'edit ' . fnameescape(l:files[0])
  for l:i in range(1, len(l:files) - 1)
    execute 'tabedit ' . fnameescape(l:files[l:i])
  endfor
  tabfirst
  echom printf(':Diff -- opened %d file(s) (filter=%s%s)',
        \ len(l:files), l:filter, empty(l:path) ? '' : ', path=' . l:path)
endfunction

command! -nargs=* -complete=dir Diff call s:GitDiffFiles(<f-args>)
