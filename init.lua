local keymap = vim.keymap.set
local autocmd = vim.api.nvim_create_autocmd
local augroup = vim.api.nvim_create_augroup

do
	vim.loader.enable()

	vim.g.mapleader = " "
	vim.g.maplocalleader = " "

	vim.g.have_nerd_font = true
	vim.o.cmdheight = 0
	vim.o.number = true
	vim.o.relativenumber = true

	vim.o.mouse = "a"

	vim.o.showmode = false

	vim.schedule(function()
		vim.o.clipboard = "unnamedplus"
	end)

	vim.o.shiftwidth = 2
	vim.o.tabstop = 2
	vim.o.expandtab = true
	vim.o.softtabstop = -1

	vim.o.breakindent = true
	vim.o.linebreak = true
	vim.o.smoothscroll = true
	vim.o.virtualedit = "block"
	vim.o.shiftround = true

	vim.o.undofile = true

	vim.o.ignorecase = true
	vim.o.smartcase = true

	vim.o.signcolumn = "yes"

	vim.o.updatetime = 250

	vim.o.timeoutlen = 300

	vim.o.splitright = true
	vim.o.splitbelow = true
	vim.o.splitkeep = "screen"
	vim.o.winborder = "rounded"

	vim.o.list = true
	vim.opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }

	vim.o.inccommand = "split"

	vim.o.cursorline = true

	vim.o.scrolloff = 10
	vim.o.jumpoptions = "clean,stack"

	vim.o.confirm = true
	vim.opt.swapfile = false
end

do
	vim.api.nvim_create_user_command("W", "write", {})
	vim.api.nvim_create_user_command("Wq", "wq", {})
	vim.api.nvim_create_user_command("Q", "quit", {})

	keymap("n", "<Esc>", "<cmd>nohlsearch<CR>")

	vim.diagnostic.config({
		severity_sort = true,
		float = { border = "rounded", source = "if_many" },
		underline = { severity = { min = vim.diagnostic.severity.WARN } },
		virtual_text = true,

		jump = {
			on_jump = function(_, bufnr)
				vim.diagnostic.open_float({
					bufnr = bufnr,
					scope = "cursor",
					focus = false,
				})
			end,
		},
	})

	keymap("n", "<leader>q", vim.diagnostic.setloclist, { desc = "Open diagnostic location list" })

	keymap("t", "<Esc><Esc>", "<C-\\><C-n>", { desc = "Exit terminal mode" })

	keymap("n", "<C-h>", "<C-w><C-h>", { desc = "Move focus to the left window" })
	keymap("n", "<C-l>", "<C-w><C-l>", { desc = "Move focus to the right window" })
	keymap("n", "<C-j>", "<C-w><C-j>", { desc = "Move focus to the lower window" })
	keymap("n", "<C-k>", "<C-w><C-k>", { desc = "Move focus to the upper window" })

	keymap("x", ">", ">gv")
	keymap("x", "<", "<gv")

	autocmd("TextYankPost", {
		desc = "Highlight when yanking (copying) text",
		group = augroup("kickstart-highlight-yank", { clear = true }),
		callback = function()
			vim.hl.on_yank()
		end,
	})

	autocmd("BufReadPost", {
		callback = function()
			local mark = vim.api.nvim_buf_get_mark(0, '"')
			local line_count = vim.api.nvim_buf_line_count(0)

			if mark[1] > 0 and mark[1] <= line_count then
				vim.api.nvim_win_set_cursor(0, mark)
			end
		end,
	})
end

do
	local function run_build(name, cmd, cwd)
		local result = vim.system(cmd, { cwd = cwd }):wait()
		if result.code ~= 0 then
			local stderr = result.stderr or ""
			local stdout = result.stdout or ""
			local output = stderr ~= "" and stderr or stdout
			if output == "" then
				output = "No output from build command."
			end
			vim.notify(("Build failed for %s:\n%s"):format(name, output), vim.log.levels.ERROR)
		end
	end

	autocmd("PackChanged", {
		callback = function(ev)
			local name = ev.data.spec.name
			local kind = ev.data.kind
			if kind ~= "install" and kind ~= "update" then
				return
			end

			if name == "telescope-fzf-native.nvim" and vim.fn.executable("make") == 1 then
				run_build(name, { "make" }, ev.data.path)
				return
			end

			if name == "nvim-treesitter" then
				if not ev.data.active then
					vim.cmd.packadd("nvim-treesitter")
				end
				vim.cmd("TSUpdate")
				return
			end
		end,
	})
end

---@param repo string
---@return string
local function gh(repo)
	return "https://github.com/" .. repo
end

do
	vim.pack.add({ gh("lewis6991/gitsigns.nvim") })
	require("gitsigns").setup({
		signs = {
			add = { text = "+" }, ---@diagnostic disable-line: missing-fields
			change = { text = "~" }, ---@diagnostic disable-line: missing-fields
			delete = { text = "_" }, ---@diagnostic disable-line: missing-fields
			topdelete = { text = "‾" }, ---@diagnostic disable-line: missing-fields
			changedelete = { text = "~" }, ---@diagnostic disable-line: missing-fields
		},
		on_attach = function(bufnr)
			local gitsigns = require("gitsigns")

			local function map(mode, l, r, opts)
				opts = opts or {}
				opts.buffer = bufnr
				keymap(mode, l, r, opts)
			end

			-- Navigation
			map("n", "]c", function()
				if vim.wo.diff then
					vim.cmd.normal({ "]c", bang = true })
				else
					gitsigns.nav_hunk("next")
				end
			end, { desc = "Jump to next git [c]hange" })

			map("n", "[c", function()
				if vim.wo.diff then
					vim.cmd.normal({ "[c", bang = true })
				else
					gitsigns.nav_hunk("prev")
				end
			end, { desc = "Jump to previous git [c]hange" })

			-- Actions
			-- visual mode
			map("v", "<leader>hs", function()
				gitsigns.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
			end, { desc = "git [s]tage hunk" })
			map("v", "<leader>hr", function()
				gitsigns.reset_hunk({ vim.fn.line("."), vim.fn.line("v") })
			end, { desc = "git [r]eset hunk" })
			-- normal mode
			map("n", "<leader>hs", gitsigns.stage_hunk, { desc = "git [s]tage hunk" })
			map("n", "<leader>hr", gitsigns.reset_hunk, { desc = "git [r]eset hunk" })
			map("n", "<leader>hS", gitsigns.stage_buffer, { desc = "git [S]tage buffer" })
			map("n", "<leader>hR", gitsigns.reset_buffer, { desc = "git [R]eset buffer" })
			map("n", "<leader>hp", gitsigns.preview_hunk, { desc = "git [p]review hunk" })
			map("n", "<leader>hi", gitsigns.preview_hunk_inline, { desc = "git preview hunk [i]nline" })
			map("n", "<leader>hb", function()
				gitsigns.blame_line({ full = true })
			end, { desc = "git [b]lame line" })
			map("n", "<leader>hd", gitsigns.diffthis, { desc = "git [d]iff against index" })
			map("n", "<leader>hD", function()
				gitsigns.diffthis("@")
			end, { desc = "git [D]iff against last commit" })
			map("n", "<leader>hQ", function()
				gitsigns.setqflist("all")
			end, { desc = "git hunk [Q]uickfix list (all files in repo)" })
			map("n", "<leader>hq", gitsigns.setqflist,
				{ desc = "git hunk [q]uickfix list (all changes in this file)" })
			-- Toggles
			map("n", "<leader>tb", gitsigns.toggle_current_line_blame,
				{ desc = "[T]oggle git show [b]lame line" })
			map("n", "<leader>tw", gitsigns.toggle_word_diff,
				{ desc = "[T]oggle git intra-line [w]ord diff" })

			-- Text object
			map({ "o", "x" }, "ih", gitsigns.select_hunk)
		end,
	})

	vim.pack.add({ gh("folke/which-key.nvim") })
	require("which-key").setup({
		delay = 0,
		icons = { mappings = vim.g.have_nerd_font },
		spec = {
			{ "<leader>s", group = "[S]earch",    mode = { "n", "v" } },
			{ "<leader>t", group = "[T]oggle" },
			{ "<leader>h", group = "Git [H]unk",  mode = { "n", "v" } },
			{ "gr",        group = "LSP Actions", mode = { "n" } },
		},
	})

	vim.cmd.colorscheme("catppuccin")
	vim.cmd("highlight Normal guibg=NONE ctermbg=NONE")
	vim.cmd("highlight LineNr guifg=#9aa5ce")

	vim.pack.add({ gh("nvim-mini/mini.nvim") })

	if vim.g.have_nerd_font then
		require("mini.icons").setup()
		require("mini.icons").mock_nvim_web_devicons()
	end

	require("mini.ai").setup({
		mappings = {
			around_next = "aa",
			inside_next = "ii",
		},
		n_lines = 500,
	})
	require("mini.surround").setup({
		mappings = {
			add = "ys",
			delete = "ds",
			replace = "cs",
			find = "",
			find_left = "",
			highlight = "",
		},
	})

	local statusline = require("mini.statusline")
	statusline.setup({ use_icons = vim.g.have_nerd_font })

	---@diagnostic disable-next-line: duplicate-set-field
	statusline.section_location = function()
		return "%2l:%-2v"
	end

	require("mini.indentscope").setup()
	require("mini.pairs").setup()

	-- vim.pack.add {
	--   gh 'hat0uma/csvview.nvim',
	-- }
	-- require('csvview').setup()

	vim.pack.add({ gh("dlyongemallo/diffview-plus.nvim") })
	require("diffview").setup({ enhanced_diff_hl = true })

	-- vim.pack.add {
	--   { src = 'https://github.com/nvim-neo-tree/neo-tree.nvim', version = vim.version.range '*' }
	-- }
	--
	-- vim.keymap.set('n', '\\', '<Cmd>Neotree reveal<CR>', { desc = 'NeoTree reveal', silent = true })
	--
	-- require('neo-tree').setup {
	--   filesystem = {
	--     window = {
	--       mappings = {
	--         ['\\'] = 'close_window',
	--       },
	--     },
	--   },
	-- }
end

do
	---@type (string|vim.pack.Spec)[]
	local telescope_plugins = {
		gh("nvim-lua/plenary.nvim"),
		gh("nvim-telescope/telescope.nvim"),
		gh("nvim-telescope/telescope-ui-select.nvim"),
	}

	if vim.fn.executable("make") == 1 then
		table.insert(telescope_plugins, gh("nvim-telescope/telescope-fzf-native.nvim"))
	end

	vim.pack.add(telescope_plugins)

	require("telescope").setup({
		extensions = {
			["ui-select"] = { require("telescope.themes").get_dropdown() },
		},
	})

	pcall(require("telescope").load_extension, "fzf")
	pcall(require("telescope").load_extension, "ui-select")

	local builtin = require("telescope.builtin")
	keymap("n", "<leader>sh", builtin.help_tags, { desc = "[S]earch [H]elp" })
	keymap("n", "<leader>sk", builtin.keymaps, { desc = "[S]earch [K]eymaps" })
	keymap("n", "<leader>sf", builtin.find_files, { desc = "[S]earch [F]iles" })
	keymap("n", "<leader>ss", builtin.builtin, { desc = "[S]earch [S]elect Telescope" })
	keymap({ "n", "v" }, "<leader>sw", builtin.grep_string, { desc = "[S]earch current [W]ord" })
	keymap("n", "<leader>sg", builtin.live_grep, { desc = "[S]earch by [G]rep" })
	keymap("n", "<leader>sd", builtin.diagnostics, { desc = "[S]earch [D]iagnostics" })
	keymap("n", "<leader>sr", builtin.resume, { desc = "[S]earch [R]esume" })
	keymap("n", "<leader>s.", builtin.oldfiles, { desc = '[S]earch Recent Files ("." for repeat)' })
	keymap("n", "<leader>sc", builtin.commands, { desc = "[S]earch [C]ommands" })
	keymap("n", "<leader><leader>", builtin.buffers, { desc = "[ ] Find existing buffers" })

	keymap("n", "<leader>/", function()
		builtin.current_buffer_fuzzy_find(require("telescope.themes").get_dropdown({
			winblend = 10,
			previewer = false,
		}))
	end, { desc = "[/] Fuzzily search in current buffer" })

	keymap("n", "<leader>s/", function()
		builtin.live_grep({
			grep_open_files = true,
			prompt_title = "Live Grep in Open Files",
		})
	end, { desc = "[S]earch [/] in Open Files" })

	keymap("n", "<leader>sn", function()
		builtin.find_files({ cwd = vim.fn.stdpath("config"), follow = true })
	end, { desc = "[S]earch [N]eovim files" })
end

do
	local builtin = require("telescope.builtin")

	autocmd("LspAttach", {
		group = augroup("kickstart-lsp-attach", { clear = true }),
		callback = function(event)
			local function map(keys, func, desc)
				keymap("n", keys, func, { buffer = event.buf, desc = desc })
			end

			map("grr", builtin.lsp_references, "[G]oto [R]eferences")
			map("gri", builtin.lsp_implementations, "[G]oto [I]mplementation")
			map("gd", builtin.lsp_definitions, "[G]oto [D]efinition")
			map("gO", builtin.lsp_document_symbols, "Open Document Symbols")
			map("gW", builtin.lsp_dynamic_workspace_symbols, "Open Workspace Symbols")
			map("grt", builtin.lsp_type_definitions, "[G]oto [T]ype Definition")
			map("grD", vim.lsp.buf.declaration, "LSP: [G]oto [D]eclaration")

			local client = vim.lsp.get_client_by_id(event.data.client_id)
			if client and client:supports_method("textDocument/documentHighlight", event.buf) then
				local highlight_augroup = augroup("kickstart-lsp-highlight", { clear = false })
				vim.api.nvim_clear_autocmds({ group = highlight_augroup, buffer = event.buf })
				autocmd({ "CursorHold", "CursorHoldI" }, {
					buffer = event.buf,
					group = highlight_augroup,
					callback = vim.lsp.buf.document_highlight,
				})

				autocmd({ "CursorMoved", "CursorMovedI" }, {
					buffer = event.buf,
					group = highlight_augroup,
					callback = vim.lsp.buf.clear_references,
				})

				autocmd("LspDetach", {
					buffer = event.buf,
					group = highlight_augroup,
					callback = function(detach)
						local filter = {
							bufnr = detach.buf,
							method =
							"textDocument/documentHighlight"
						}
						for _, other in ipairs(vim.lsp.get_clients(filter)) do
							if other.id ~= detach.data.client_id then
								return
							end
						end
						vim.lsp.util.buf_clear_references(detach.buf)
						vim.api.nvim_clear_autocmds({
							group = highlight_augroup,
							buffer = detach
							    .buf
						})
					end,
				})
			end

			if client and client:supports_method("textDocument/inlayHint", event.buf) then
				map("<leader>th", function()
					local filter = { bufnr = event.buf }
					vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled(filter), filter)
				end, "LSP: [T]oggle Inlay [H]ints")
			end
		end,
	})

	---@type table<string, vim.lsp.Config>
	local servers = {
		clangd = {},
		biome = {},
		pyright = {
			settings = {
				python = {
					pythonPath = ".venv/bin/python",
				},
			},
		},
		rust_analyzer = {},
		svelte = {},
		ts_ls = {},
		tailwindcss = {},

		lua_ls = {
			settings = {
				Lua = {
					runtime = { version = "LuaJIT" },
					workspace = {
						checkThirdParty = false,
						library = { vim.env.VIMRUNTIME },
					},
				},
			},
		},
	}

	vim.pack.add({
		gh("neovim/nvim-lspconfig"),
		gh("mason-org/mason.nvim"),
	})

	require("mason").setup()

	for name, server in pairs(servers) do
		vim.lsp.config(name, server)
		vim.lsp.enable(name)
	end
end

do
	vim.pack.add({ gh("stevearc/conform.nvim") })
	local biome_formatters = { "biome", "biome-organize-imports" }
	require("conform").setup({
		notify_on_error = false,
		format_on_save = { timeout_ms = 500 },
		default_format_opts = {
			lsp_format = "fallback",
		},
		formatters_by_ft = {
			-- Prevent LSP fallback from formatting CSS, JS and JSX.
			css = { lsp_format = "never" },
			javascript = { lsp_format = "never" },
			javascriptreact = { lsp_format = "never" },
			json = { "biome" },
			jsonc = { "biome" },
			rust = { "rustfmt" },
			python = { "ruff_format", "ruff_fix", "ruff_organize_imports" },
			svelte = biome_formatters,
			typescript = biome_formatters,
			typescriptreact = biome_formatters,
		},
	})

	keymap({ "n", "v" }, "<leader>f", function()
		require("conform").format({ async = true })
	end, { desc = "[F]ormat buffer" })
end

do
	vim.pack.add({ { src = gh("saghen/blink.cmp"), version = vim.version.range("1.*") } })
	require("blink.cmp").setup({
		keymap = { preset = "enter" },
		sources = { default = { "lsp", "path", "snippets" } },
		signature = { enabled = true },
	})
end

do
	vim.pack.add({ { src = gh("nvim-treesitter/nvim-treesitter"), version = "main" } })

	local parsers = {
		"cpp",
		"json",
		"python",
		"rust",
		"toml",
		"tsx",
		"typescript",
		"svelte",
		"javascript",
		"css",
		"html",
		"bash",
		"diff",
	}
	require("nvim-treesitter").install(parsers)

	autocmd("FileType", {
		callback = function(args)
			local language = vim.treesitter.language.get_lang(args.match)
			if not language or not vim.treesitter.language.add(language) then
				return
			end

			vim.treesitter.start(args.buf, language)
			if vim.treesitter.query.get(language, "indents") then
				vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
			end
		end,
	})
end
