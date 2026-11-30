{ config, lib, pkgs, ... }:

{
  programs.alacritty = {
    enable = true;
    settings.keyboard.bindings = [
      {
        key = "Insert";
        mods = "Shift";
        mode = "~Vi";
        action = "Paste";
      }
    ];
  };
}
