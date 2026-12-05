-- Things not covered by the LazyVim extras in init.lua.
-- Most languages should be added as an extra there instead of here.
return {
    -- shell scripts (lots of these in the dotfiles): bash-language-server runs
    -- shellcheck for diagnostics; shfmt formatting comes from LazyVim's defaults
    {
        "neovim/nvim-lspconfig",
        opts = {
            servers = {
                bashls = {},
                -- marksman (markdown, from the markdown extra) is .NET and crashes at startup
                -- without libicu; it doesn't need globalization, so run it in invariant mode
                -- rather than depending on a system package
                marksman = {
                    cmd_env = { DOTNET_SYSTEM_GLOBALIZATION_INVARIANT = "1" },
                },
            },
        },
    },
    {
        "mason-org/mason.nvim",
        opts = {
            ensure_installed = {
                "shellcheck",
            },
        },
    },
}
