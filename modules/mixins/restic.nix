{ config, sops, ... }:
{
  sops.secrets."restic/pw" = {
    sopsFile = ../../secrets/restic.yaml;
    mode = "0400";
    owner = "richard";
    group = "users";
  };
  sops.secrets."restic/bucket" = {
    sopsFile = ../../secrets/restic.yaml;
    mode = "0400";
    owner = "richard";
    group = "users";
  };
  sops.secrets."restic/env" = {
    sopsFile = ../../secrets/restic.yaml;
    mode = "0400";
    owner = "richard";
    group = "users";
  };
  services.restic.backups = {
    data = {
      initialize = true;
      passwordFile = config.sops.secrets."restic/pw".path;
      environmentFile = config.sops.secrets."restic/env".path;
      repositoryFile = config.sops.secrets."restic/bucket".path;
      paths = [
        "/data"
      ];
      user = "richard";
      pruneOpts = [
        "--keep-daily 7"
        "--keep-weekly 5"
        "--keep-monthly 12"
      ];
    };
  };
}
