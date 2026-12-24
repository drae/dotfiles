local vim = _G.vim

-- gruvbox-material. LazyVim applies it (opts.colorscheme in init.lua); the settings
-- go in `init` so they're set before LazyVim loads the colorscheme at startup.
return {
    "sainnhe/gruvbox-material",
    lazy = true,
    init = function()
        vim.g.gruvbox_material_background = "medium" -- hard, soft, medium
        vim.g.gruvbox_material_foreground = "material" -- original, mix, material
        vim.g.gruvbox_material_enable_italic = 1
        vim.g.gruvbox_material_enable_bold = 1
    end,
}
