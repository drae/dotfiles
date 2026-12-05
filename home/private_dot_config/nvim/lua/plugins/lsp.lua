-- Mason

return {
    "mason-org/mason.nvim",
    opts = {
        ensure_installed = {
            -- ansible
            "ansible-language-server",
            "ansible-lint",
            -- astro
            "astro-language-server",
            -- lua (stylua comes from LazyVim's defaults - listing it again makes LazyVim
            -- install it twice on a fresh machine: "Package is already installing")
            "lua-language-server",
            -- markdown
            "markdownlint-cli2",
            -- python
            "pyright",
            "ruff",
            -- shell (shfmt comes from LazyVim's defaults, see above)
            "shellcheck",
            -- typescript/javascript (html/css/web/etc.)
            "typescript-language-server",
            "prettierd",
        },
    },
}
