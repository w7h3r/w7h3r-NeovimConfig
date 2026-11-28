local web_filetypes = {
  'javascript', 'javascriptreact', 'javascript.jsx',
  'typescript', 'typescriptreact', 'typescript.tsx',
}

local web_servers = { ts_ls = true, eslint = true, jsonls = true }

local function safe_hover()
  local clients = vim.lsp.get_clients({ bufnr = 0, method = 'textDocument/hover' })
  if #clients == 0 then
    vim.notify('Hover: bu buffer için LSP yok', vim.log.levels.WARN)
    return
  end
  vim.lsp.buf.hover()
end

vim.keymap.set('n', '<leader>k', safe_hover, { desc = 'LSP Hover' })

pcall(vim.lsp.enable, 'vtsls', false)

local registry_ok, registry = pcall(require, 'mason-registry')
if registry_ok then
  local function ensure(pkg_name)
    local ok, pkg = pcall(registry.get_package, pkg_name)
    if ok and not pkg:is_installed() then
      pkg:install()
    end
  end
  registry.refresh(function()
    ensure('typescript-language-server') -- ts_ls
    ensure('eslint-lsp')                 -- eslint
    ensure('json-lsp')                   -- jsonls
  end)
end

local capabilities = vim.lsp.protocol.make_client_capabilities()
local cmp_ok, cmp_nvim_lsp = pcall(require, 'cmp_nvim_lsp')
if cmp_ok and cmp_nvim_lsp.default_capabilities then
  capabilities = cmp_nvim_lsp.default_capabilities(capabilities)
end

vim.lsp.config('ts_ls', {
  capabilities = capabilities,
  flags = { debounce_text_changes = 150 },
  root_markers = { 'tsconfig.json', 'jsconfig.json', 'package.json', '.git' },
})

vim.lsp.config('eslint', {
  capabilities = capabilities,
  flags = { debounce_text_changes = 150 },
})

vim.lsp.config('jsonls', {
  capabilities = capabilities,
  flags = { debounce_text_changes = 150 },
  settings = {
    json = {
      validate = { enable = true },
      schemas = {
        { fileMatch = { 'package.json' }, url = 'https://json.schemastore.org/package.json' },
        { fileMatch = { 'tsconfig.json', 'tsconfig.*.json' }, url = 'https://json.schemastore.org/tsconfig.json' },
        { fileMatch = { 'jsconfig.json', 'jsconfig.*.json' }, url = 'https://json.schemastore.org/jsconfig.json' },
        { fileMatch = { '.eslintrc', '.eslintrc.json' }, url = 'https://json.schemastore.org/eslintrc.json' },
        { fileMatch = { '.prettierrc', '.prettierrc.json' }, url = 'https://json.schemastore.org/prettierrc.json' },
      },
    },
  },
})

vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('WebLspAttach', { clear = true }),
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if not client or not web_servers[client.name] then return end
    local bufnr = args.buf

    if client.name == 'ts_ls' then
      local sig_ok, lsp_signature = pcall(require, 'lsp_signature')
      if sig_ok then
        lsp_signature.on_attach({
          bind = true,
          hint_enable = true,
          floating_window = true,
          handler_opts = { border = 'rounded' },
        }, bufnr)
      end

      local bufopts = { noremap = true, silent = true, buffer = bufnr }
      vim.keymap.set('n', 'gd', vim.lsp.buf.definition, bufopts)
      vim.keymap.set('n', 'K', safe_hover, bufopts)
    end

    if client.name == 'jsonls' then
      vim.keymap.set('n', 'K', safe_hover, { noremap = true, silent = true, buffer = bufnr })
    end
  end,
})

vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('WebIndent', { clear = true }),
  pattern = vim.list_extend(vim.deepcopy(web_filetypes), { 'json', 'jsonc', 'html', 'css', 'scss' }),
  callback = function()
    vim.bo.expandtab = true
    vim.bo.tabstop = 2
    vim.bo.shiftwidth = 2
    vim.bo.softtabstop = 2
  end,
})
