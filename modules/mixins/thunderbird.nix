{ config, pkgs, ... }:

{
  config = {
    home-manager.users.richard = { pkgs, ... }: {
      programs.thunderbird = {
        enable = true;
      };
    };
  };
}
