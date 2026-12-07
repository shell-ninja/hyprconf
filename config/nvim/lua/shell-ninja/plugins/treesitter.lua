return { -- Highlight, edit, and navigate code
    "nvim-treesitter/nvim-treesitter",
    branch = "master",
    build = ":TSUpdate",
    main = "nvim-treesitter.configs", -- Sets main module to use for opts
    dependencies = {
        "nvim-treesitter/nvim-treesitter-textobjects",
    },
    init = function()
        -- Restore `all = false` query compatibility removed in Neovim 0.12 for nvim-treesitter (master).
        if vim.fn.has("nvim-0.12") == 1 and not vim.g._hyprc_ts_compat then
            vim.g._hyprc_ts_compat = true
            local tsq = vim.treesitter.query

            local function unwrap_match(match)
                local unwrapped = {}
                for k, v in pairs(match) do
                    unwrapped[k] = type(v) == "table" and v[1] or v
                end
                return unwrapped
            end

            local orig_add_predicate = tsq.add_predicate
            tsq.add_predicate = function(name, handler, opts)
                if type(opts) == "table" and opts.all == false then
                    return orig_add_predicate(name, function(match, pattern, source, pred)
                        return handler(unwrap_match(match), pattern, source, pred)
                    end, opts)
                end
                return orig_add_predicate(name, handler, opts)
            end

            local orig_add_directive = tsq.add_directive
            tsq.add_directive = function(name, handler, opts)
                if type(opts) == "table" and opts.all == false then
                    return orig_add_directive(name, function(match, pattern, source, pred, metadata)
                        return handler(unwrap_match(match), pattern, source, pred, metadata)
                    end, opts)
                end
                return orig_add_directive(name, handler, opts)
            end

            local patched_iter_mt = false
            local function patch_query_mt(q)
                if patched_iter_mt or not q then
                    return q
                end
                local mt = getmetatable(q)
                local target = (mt and mt.iter_matches) and mt
                    or (mt and type(mt.__index) == "table" and mt.__index.iter_matches and mt.__index)
                    or nil
                if target then
                    patched_iter_mt = true
                    local orig_iter = target.iter_matches
                    target.iter_matches = function(self, node, source, start, stop, opts)
                        local iter = orig_iter(self, node, source, start, stop, opts)
                        if type(opts) == "table" and opts.all == false then
                            return function()
                                local pattern, match, metadata, tree = iter()
                                if pattern == nil then
                                    return nil
                                end
                                return pattern, unwrap_match(match), metadata, tree
                            end
                        end
                        return iter
                    end
                end
                return q
            end

            local orig_get = tsq.get
            tsq.get = function(...)
                return patch_query_mt(orig_get(...))
            end

            local orig_parse = tsq.parse
            tsq.parse = function(...)
                return patch_query_mt(orig_parse(...))
            end
        end
    end,
    -- [[ Configure Treesitter ]] See `:help nvim-treesitter`
    opts = {
        ensure_installed = {
            "lua",
            "python",
            "javascript",
            "typescript",
            "vimdoc",
            "vim",
            "regex",
            "terraform",
            "sql",
            "dockerfile",
            "toml",
            "json",
            "java",
            "groovy",
            "go",
            "gitignore",
            "graphql",
            "yaml",
            "make",
            "cmake",
            "markdown",
            "markdown_inline",
            "bash",
            "tsx",
            "css",
            "html",
        },
        auto_install = true,
        highlight = {
            enable = true,
            additional_vim_regex_highlighting = { "ruby" },
        },
        indent = { enable = true, disable = { "ruby" } },
        textobjects = {
            select = {
                enable = true,
                lookahead = true,
                keymaps = {
                    ["a="] = { query = "@assignment.outer", desc = "Select outer part of an assignment" },
                    ["i="] = { query = "@assignment.inner", desc = "Select inner part of an assignment" },
                    ["l="] = { query = "@assignment.lhs", desc = "Select left hand side of an assignment" },
                    ["r="] = { query = "@assignment.rhs", desc = "Select right hand side of an assignment" },

                    ["a:"] = { query = "@property.outer", desc = "Select outer part of an object property" },
                    ["i:"] = { query = "@property.inner", desc = "Select inner part of an object property" },
                    ["l:"] = { query = "@property.lhs", desc = "Select left part of an object property" },
                    ["r:"] = { query = "@property.rhs", desc = "Select right part of an object property" },

                    ["aa"] = { query = "@parameter.outer", desc = "Select outer part of a parameter/argument" },
                    ["ia"] = { query = "@parameter.inner", desc = "Select inner part of a parameter/argument" },

                    ["ai"] = { query = "@conditional.outer", desc = "Select outer part of a conditional" },
                    ["ii"] = { query = "@conditional.inner", desc = "Select inner part of a conditional" },

                    ["al"] = { query = "@loop.outer", desc = "Select outer part of a loop" },
                    ["il"] = { query = "@loop.inner", desc = "Select inner part of a loop" },

                    ["af"] = { query = "@call.outer", desc = "Select outer part of a function call" },
                    ["if"] = { query = "@call.inner", desc = "Select inner part of a function call" },

                    ["am"] = { query = "@function.outer", desc = "Select outer part of a method/function definition" },
                    ["im"] = { query = "@function.inner", desc = "Select inner part of a method/function definition" },

                    ["ac"] = { query = "@class.outer", desc = "Select outer part of a class" },
                    ["ic"] = { query = "@class.inner", desc = "Select inner part of a class" },
                },
            },
            swap = {
                enable = true,
                swap_next = {
                    ["<leader>na"] = "@parameter.inner",
                    ["<leader>n:"] = "@property.outer",
                    ["<leader>nm"] = "@function.outer",
                },
                swap_previous = {
                    ["<leader>pa"] = "@parameter.inner",
                    ["<leader>p:"] = "@property.outer",
                    ["<leader>pm"] = "@function.outer",
                },
            },
            move = {
                enable = true,
                set_jumps = true,
                goto_next_start = {
                    ["]f"] = { query = "@call.outer", desc = "Next function call start" },
                    ["]m"] = { query = "@function.outer", desc = "Next method/function def start" },
                    ["]c"] = { query = "@class.outer", desc = "Next class start" },
                    ["]i"] = { query = "@conditional.outer", desc = "Next conditional start" },
                    ["]l"] = { query = "@loop.outer", desc = "Next loop start" },
                    ["]s"] = { query = "@scope", query_group = "locals", desc = "Next scope" },
                    ["]z"] = { query = "@fold", query_group = "folds", desc = "Next fold" },
                },
                goto_next_end = {
                    ["]F"] = { query = "@call.outer", desc = "Next function call end" },
                    ["]M"] = { query = "@function.outer", desc = "Next method/function def end" },
                    ["]C"] = { query = "@class.outer", desc = "Next class end" },
                    ["]I"] = { query = "@conditional.outer", desc = "Next conditional end" },
                    ["]L"] = { query = "@loop.outer", desc = "Next loop end" },
                },
                goto_previous_start = {
                    ["[f"] = { query = "@call.outer", desc = "Prev function call start" },
                    ["[m"] = { query = "@function.outer", desc = "Prev method/function def start" },
                    ["[c"] = { query = "@class.outer", desc = "Prev class start" },
                    ["[i"] = { query = "@conditional.outer", desc = "Prev conditional start" },
                    ["[l"] = { query = "@loop.outer", desc = "Prev loop start" },
                },
                goto_previous_end = {
                    ["[F"] = { query = "@call.outer", desc = "Prev function call end" },
                    ["[M"] = { query = "@function.outer", desc = "Prev method/function def end" },
                    ["[C"] = { query = "@class.outer", desc = "Prev class end" },
                    ["[I"] = { query = "@conditional.outer", desc = "Prev conditional end" },
                    ["[L"] = { query = "@loop.outer", desc = "Prev loop end" },
                },
            },
        },
    },
}
