{ config, ... }:
{
  sops.secrets."richard/id_ed25519_main_pub" = {
    path = "/home/richard/.ssh/id_ed25519_main.pub";
    owner = "richard";
    group = "users";
    mode = "0600";
  };
  sops.secrets."richard/id_ed25519_main" = {
    path = "/home/richard/.ssh/id_ed25519_main";
    owner = "richard";
    group = "users";
    mode = "0600";
  };
  sops.secrets."richard/pw" = {
    neededForUsers = true;
  };

  nix.settings.trusted-users = [ "richard" ];
  users.users.richard = {
    isNormalUser = true;
    hashedPasswordFile = config.sops.secrets."richard/pw".path;
    extraGroups = [
      "wheel"
      "dialout"
      "input"
    ];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBOipqKXXn3zmGmkXTucbZH3JDuJB+99G6hRByUuZvnk rvock@mailbox.org"
    ];
  };
}
