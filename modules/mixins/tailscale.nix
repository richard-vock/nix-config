{ pkgs, ... }:
{
  services.tailscale = {
    enable = true;
    authKeyFile = null; # we’ll supply the key manually
    disableTaildrop = true;
    extraDaemonFlags = [ "--no-logs-no-support" ];
    package = pkgs.tailscale;
  };
}
