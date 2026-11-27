{ lib, pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    keepassxc
  ];
}
