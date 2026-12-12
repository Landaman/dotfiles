{
  lib,
  config,
  pkgs,
  ...
}:
let
  luaUtils = import ../../lib/lua.nix { inherit lib; };
  username = config.user.username;
  codelldb = pkgs.vscode-extensions.vadimcn.vscode-lldb.adapter;
in
{
  home-manager.users.${username} = {
    programs.neovim.extraPackages = [ codelldb ];
    programs.neovim.mason.packages = [
      "rust-analyzer"
      "codelldb"
    ];
    home.packages = with pkgs; [
      rustfmt
      clippy
      rust-analyzer
    ];

    programs.neovim.lzePlugins = {
      nvim-treesitter.options = [
        {
          ensure_installed = [
            "ron"
            "rust"
          ];
        }
      ];

      conform-nvim.options = [
        {
          formatters_by_ft.rust = [ "rustfmt" ];
        }
      ];

      rustaceanvim = {
        plugin = pkgs.neovimUtils.buildNeovimPlugin {
          checkInputs = [ pkgs.vimPlugins.neotest ];
          luaAttr = pkgs.neovim-unwrapped.lua.pkgs.rustaceanvim.overrideAttrs (
            old:
            {
              # Backport the cursor diagnostic fix for Neovim 0.12
              patches = (old.patches or [ ]) ++ [
                (pkgs.fetchpatch {
                  url = "https://github.com/mrcjkb/rustaceanvim/commit/cd3a11d0d43a88758797f4317e1bd52a393079ef.patch";
                  includes = [ "lua/rustaceanvim/commands/diagnostic.lua" ];
                  hash = "sha256-29QBwHW2Z1AocdDRFsL/FpSAE+lxIcU00IqVosJ5hIw=";
                })
              ];
            }
            // lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
              # Rust-analyzer workspace initialization can time out in Linux build checks
              bustedFlags = (old.bustedFlags or [ ]) ++ [ "--exclude-pattern=^lsp_spec%.lua$" ];
            }
            // lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
              # Allow rust-analyzer time to initialize and reload the workspace in the sandbox
              preCheck = (old.preCheck or "") + ''
                substituteInPlace spec/integration/lsp_spec.lua \
                  --replace-fail 'local timeout_ms = 10000' 'local timeout_ms = 120000'
              '';
            }
          );
        };
        filetype = [ "rust" ];
        # Rustacean relies on ftplugin files, but packadd only updates runtimepath.
        # The FileType event already fired before lze loads the plugin, so source them here.
        load = luaUtils.mkLuaExpression ''
          function(name)
            vim.cmd.packadd(name)
            for _, ext in ipairs({ "vim", "lua" }) do
              for _, path in ipairs(vim.api.nvim_get_runtime_file("ftplugin/rust." .. ext, true)) do
                if path:match("/pack/[^/]+/opt/" .. vim.pesc(name) .. "/ftplugin/rust%." .. ext .. "$") then
                  vim.cmd.source(vim.fn.fnameescape(path))
                end
              end
            end
          end
        '';
      };

      crates-nvim = {
        plugin = pkgs.vimPlugins.crates-nvim;
        module = "crates";
        event = [ "BufRead Cargo.toml" ];
        options = [
          {
            completion.crates.enabled = true;
            lsp = {
              enabled = true;
              actions = true;
              completion = true;
              hover = true;
            };
          }
        ];
      };
    };

    programs.vscode.profiles.default =
      lib.mkIf config.home-manager.users.${username}.programs.vscode.enable
        {
          extensions = [ pkgs.vscode-extensions.rust-lang.rust-analyzer ];
          userSettings = {
            "rust-analyzer.server.path" = "${pkgs.rust-analyzer}/bin/rust-analyzer";
          };
        };
  };

  environment.systemPackages = with pkgs; [
    cargo
    rustc
  ];
}
