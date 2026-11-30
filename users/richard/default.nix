{
  config,
  lib,
  pkgs,
  inputs,
  headless ? true,
  ...
}:

{
  imports = [
    ./modules/git.nix
    ./modules/yazi.nix
  ]
  ++ lib.optional (!headless) ./desktop.nix;

  home = {
    username = "richard";
    homeDirectory = "/home/richard";
  };

  programs = {
    starship = {
      enable = true;
      enableBashIntegration = true;
      settings = {
        username = {
          format = "[$user]($style) ";
          show_always = true;
        };
        shlvl = {
          disabled = false;
          format = "$shlvl ▼ ";
          threshold = 4;
        };
        command_timeout = 2000;
      };
    };
    bash = {
      enable = true;
      bashrcExtra = ''
                set -o vi
                export EDITOR=nvim
                export GIT_DISCOVERY_ACROSS_FILESYSTEM=1

        		export PATH="/home/richard/.local/bin:$PATH"

                # Make the NixOS NVIDIA driver visible only to Strata.
                strata() {
                  LD_LIBRARY_PATH="/run/opengl-driver/lib''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
                    "$HOME/.local/bin/strata" "$@"
                }

                if command -v fzf-share >/dev/null; then
                  source "$(fzf-share)/key-bindings.bash"
                  source "$(fzf-share)/completion.bash"
                fi
      '';
      shellAliases = {
        randstr = "tr -dc A-Za-z0-9 </dev/urandom | head -c 32; echo";
      };
    };
  };

  home.stateVersion = "20.03";
}
