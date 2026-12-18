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
})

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
