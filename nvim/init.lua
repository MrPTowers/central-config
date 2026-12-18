-- ==========================================
-- 1. LEADER KEY
-- ==========================================
-- Set <Space> as the leader key (must happen before plugins are loaded)
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- ==========================================
-- 2. PLUGIN MANAGER & THEME
-- ==========================================
-- Bootstrap lazy.nvim (automatically installs it if you don't have it)
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.loop.fs_stat(lazypath) then
  vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable",
    lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

-- Setup plugins
require("lazy").setup({
  -- Tokyonight is a clean, modern dark theme that matches your cyan/gray tmux vibe
  {
    "folke/tokyonight.nvim",
    lazy = false,
    priority = 1000,
    config = function()
      vim.cmd([[colorscheme tokyonight-night]])
    end,
  },

  -- Telescope: fuzzy finder for files, text, buffers and help
  -- (live grep needs ripgrep; the install scripts install it)
  {
    "nvim-telescope/telescope.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    cmd = "Telescope",
    keys = {
      { "<leader>ff", "<cmd>Telescope find_files<cr>", desc = "Find files" },
      { "<leader>fg", "<cmd>Telescope live_grep<cr>", desc = "Search text in project" },
      { "<leader>fb", "<cmd>Telescope buffers<cr>", desc = "Open buffers" },
      { "<leader>fh", "<cmd>Telescope help_tags<cr>", desc = "Help" },
      { "<leader>fd", "<cmd>Telescope diagnostics<cr>", desc = "Diagnostics" },
    },
  },

  -- Mason: installs language servers and tools into Neovim's data folder,
  -- on Linux and Windows alike
  {
    "mason-org/mason.nvim",
    opts = {},
    config = function(_, opts)
      require("mason").setup(opts)
      -- Everything Mason should install (Mason's package names):
      -- language servers, plus tree-sitter-cli, which builds the
      -- Treesitter parsers so no system install is needed.
      local tools = {
        "pyright",                    -- Python
        "clangd",                     -- C / C++
        "typescript-language-server", -- JavaScript / TypeScript
        "lua-language-server",        -- Lua (this config)
        "tree-sitter-cli",
      }
      local registry = require("mason-registry")
      registry.refresh(function()
        for _, name in ipairs(tools) do
          local ok, pkg = pcall(registry.get_package, name)
          if ok and not pkg:is_installed() then
            pkg:install()
          end
        end
      end)
    end,
  },

  -- Language servers: configs from nvim-lspconfig. mason-lspconfig turns on
  -- every server Mason has installed (the list is in the Mason spec above).
  {
    "mason-org/mason-lspconfig.nvim",
    dependencies = { "mason-org/mason.nvim", "neovim/nvim-lspconfig" },
    opts = {},
  },

  -- Treesitter: better syntax highlighting. Parsers are compiled, so this
  -- needs a C compiler (gcc on Linux); without one Neovim keeps its
  -- built-in highlighting.
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    -- Mason first, so its bin folder (with tree-sitter) is on PATH
    dependencies = { "mason-org/mason.nvim" },
    config = function()
      local parsers = {
        "python", "c", "cpp", "javascript", "typescript", "tsx",
        "html", "css", "json", "lua", "bash", "markdown", "markdown_inline",
      }
      local function install_parsers()
        require("nvim-treesitter").install(parsers)
      end
      if vim.fn.executable("tree-sitter") == 1 then
        install_parsers()
      else
        -- First launch: wait for Mason to finish installing tree-sitter-cli
        require("mason-registry"):on("package:install:success", vim.schedule_wrap(function(pkg)
          if pkg.name == "tree-sitter-cli" then
            install_parsers()
          end
        end))
      end
      vim.api.nvim_create_autocmd("FileType", {
        callback = function(args)
          -- Start highlighting only if the parser for this filetype exists
          pcall(vim.treesitter.start, args.buf)
        end,
      })
    end,
  },
})

-- Language server behaviour once one attaches to a buffer.
-- Neovim already maps K (hover), grn (rename), gra (code action),
-- grr (references) and [d / ]d (diagnostics).
vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    local buf = args.buf
    vim.keymap.set("n", "gd", vim.lsp.buf.definition, { buffer = buf, desc = "Go to definition" })
    vim.keymap.set("n", "<leader>e", vim.diagnostic.open_float, { buffer = buf, desc = "Show diagnostic" })
    -- Built-in completion as you type (<C-y> accepts, <C-n>/<C-p> move)
    if client and client:supports_method("textDocument/completion") then
      vim.lsp.completion.enable(true, client.id, buf, { autotrigger = true })
    end
  end,
})
vim.diagnostic.config({ virtual_text = true })
vim.opt.completeopt = { "menuone", "noselect", "popup" }

-- ==========================================
-- 3. SENSIBLE OPTIONS (BEHAVIOR & UI)
-- ==========================================
local opt = vim.opt

-- Line numbers
opt.number = true         -- Show absolute line number on current line
opt.relativenumber = true -- Show relative line numbers for easy jumping

-- Clipboard
opt.clipboard = "unnamedplus" -- Sync Neovim clipboard with your OS clipboard

-- Indentation (4 spaces by default)
opt.expandtab = true      -- Convert tabs to spaces
opt.shiftwidth = 4        -- The number of spaces inserted for each indentation
opt.tabstop = 4           -- Insert 4 spaces for a tab
opt.smartindent = true    -- Auto-indent new lines

-- UI & Search
opt.termguicolors = true  -- Enable 24-bit RGB colors (looks great with tmux)
opt.cursorline = true     -- Highlight the current line
opt.ignorecase = true     -- Ignore case in search patterns
opt.smartcase = true      -- Override ignorecase if search contains capitals
opt.hlsearch = false      -- Clear search highlights after searching
opt.wrap = false          -- Don't wrap long lines

-- Window Splits (matches natural reading flow)
opt.splitbelow = true     -- Force new splits to open below current window
opt.splitright = true     -- Force new splits to open to the right of current window

-- ==========================================
-- 4. KEYMAPS (QoL Tweaks)
-- ==========================================
local map = vim.keymap.set

-- Easy window navigation (Use Ctrl + h/j/k/l to move between Neovim splits)
map("n", "<C-h>", "<C-w>h", { desc = "Go to left window" })
map("n", "<C-j>", "<C-w>j", { desc = "Go to lower window" })
map("n", "<C-k>", "<C-w>k", { desc = "Go to upper window" })
map("n", "<C-l>", "<C-w>l", { desc = "Go to right window" })

-- Easy window splitting
map("n", "<leader>v", "<cmd>vsplit<cr>", { desc = "Vertical Split" })
map("n", "<leader>h", "<cmd>split<cr>", { desc = "Horizontal Split" })

-- Clear search highlights easily
map("n", "<Esc>", "<cmd>nohlsearch<CR>", { desc = "Clear search highlights" })

-- Better indenting in visual mode (keeps text selected after indenting)
map("v", "<", "<gv")
map("v", ">", ">gv")

-- Save file with Ctrl+s
map({ "i", "x", "n", "s" }, "<C-s>", "<cmd>w<cr><esc>", { desc = "Save file" })
