{
  config,
  pkgs,
  lib,
  ...
}:
{
  plugins = {
    lsp-lines = {
      enable = true;
    };
    lsp-format = {
      enable = false;
    };
    helm = {
      enable = true;
    };
    lsp = {
      enable = true;
      inlayHints = true;
      servers = {
        omnisharp = {
          enable = true;
        };
        clangd = {
          enable = true;
        };
        superhtml = {
          enable = true;
        };
        sqls = {
          enable = true;
        };
        nushell = {
          enable = true;
        };
        lua_ls = {
          enable = true;
        };
        nil_ls = {
          enable = true;
        };
        ts_ls = {
          enable = true;
        };
        marksman = {
          enable = true;
        };
        pyright = {
          enable = true;
        };
        # gopls = {
        #   enable = true;
        # };
        svelte = {
          enable = true;
        };
        terraformls = {
          enable = true;
        };
        # ansiblels = {
        #   enable = true;
        # };
        jsonls = {
          enable = true;
        };
        # helm_ls = {
        #   enable = true;
        #   extraOptions = {
        #     settings = {
        #       "helm_ls" = {
        #         yamlls = {
        #           path = "${pkgs.yaml-language-server}/bin/yaml-language-server";
        #         };
        #       };
        #     };
        #   };
        # };
        yamlls = {
          enable = true;
          extraOptions = {
            settings = {
              yaml = {
                schemas = {
                  kubernetes = "'*.yaml";
                  "http://json.schemastore.org/github-workflow" = ".github/workflows/*";
                  "http://json.schemastore.org/github-action" = ".github/action.{yml,yaml}";
                  "http://json.schemastore.org/ansible-stable-2.9" = "roles/tasks/*.{yml,yaml}";
                  "http://json.schemastore.org/kustomization" = "kustomization.{yml,yaml}";
                  "http://json.schemastore.org/ansible-playbook" = "*play*.{yml,yaml}";
                  "http://json.schemastore.org/chart" = "Chart.{yml,yaml}";
                  "https://json.schemastore.org/dependabot-v2" = ".github/dependabot.{yml,yaml}";
                  "https://raw.githubusercontent.com/compose-spec/compose-spec/master/schema/compose-spec.json" =
                    "*docker-compose*.{yml,yaml}";
                  "https://raw.githubusercontent.com/argoproj/argo-workflows/master/api/jsonschema/schema.json" =
                    "*flow*.{yml,yaml}";
                };
              };
            };
          };
        };
      };

      keymaps = {
        silent = true;
        lspBuf = {
          gd = {
            action = "definition";
            desc = "Goto Definition";
          };
          gr = {
            action = "references";
            desc = "Goto References";
          };
          gD = {
            action = "declaration";
            desc = "Goto Declaration";
          };
          gI = {
            action = "implementation";
            desc = "Goto Implementation";
          };
          gT = {
            action = "type_definition";
            desc = "Type Definition";
          };
          # K = {
          #   action = "hover";
          #   desc = "Hover";
          # };
          "<leader>ca" = {
            action = "code_action";
            desc = "Code Action";
          };
          "<leader>cw" = {
            action = "workspace_symbol";
            desc = "Workspace Symbol";
          };
          "<leader>cr" = {
            action = "rename";
            desc = "Rename";
          };
        };
        diagnostic = {
          "<leader>cd" = {
            action = "open_float";
            desc = "Line Diagnostics";
          };
          "[d" = {
            action = "goto_next";
            desc = "Next Diagnostic";
          };
          "]d" = {
            action = "goto_prev";
            desc = "Previous Diagnostic";
          };
        };
      };
    };
  };
  extraPlugins = with pkgs.vimPlugins; [
    ansible-vim
  ];

  extraConfigLua = ''
    local _border = "rounded"

    -- Neovim 0.13 removed vim.lsp.with; wrap the default handlers to inject a border.
    local function border_handler(name)
      local default = vim.lsp.handlers[name]
      return function(err, result, ctx, config)
        default(err, result, ctx, vim.tbl_extend("keep", config or {}, { border = _border }))
      end
    end

    vim.lsp.handlers["textDocument/hover"] = border_handler("textDocument/hover")
    vim.lsp.handlers["textDocument/signatureHelp"] = border_handler("textDocument/signatureHelp")

    vim.diagnostic.config{
      float = { border = _border }
    }

    -- lspconfig.ui.windows is gone in new nvim-lspconfig; hover/signature borders
    -- now come from the handler config above.
  '';
}
