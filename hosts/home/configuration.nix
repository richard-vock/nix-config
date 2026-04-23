{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:

with config.lib.stylix.colors.withHashtag;

{
  imports = with inputs.self.nixosModules; [
    ./disks.nix
    ./hardware-configuration.nix
    profiles-base
    profiles-desktop
    users-richardvock
    mixins-sops
    mixins-obs
    mixins-v4l2loopback
    mixins-docker
    mixins-brother
    mixins-steam
    mixins-mysql
    mixins-nodejs
    mixins-direnv
    mixins-restic
    mixins-java
    mixins-qemu
    mixins-tailscale
  ];
  home-manager = {
    useUserPackages = true;
    users = import "${inputs.self}/users";
    sharedModules = [
      {
        _module.args.pkgsPath = inputs.nixpkgs;
      }
    ];
    extraSpecialArgs = {
      inherit inputs;
      headless = false;
      hostName = config.networking.hostName;
    };
  };

  stylix.image = ../../assets/black_bg.png;
  stylix.base16Scheme = "${inputs.base16-schemes}/ayu-dark.yaml";

  users.users.richard.extraGroups = [ "video" ];

  nix = {
    # From flake-utils-plus
    generateNixPathFromInputs = true;
    generateRegistryFromInputs = true;
    linkInputs = true;
  };

  networking = {
    firewall = {
      enable = false;
      allowedTCPPorts = [ 55522 ];
      allowedUDPPorts = [ 55522 ];
    };
    hostName = "home";
    networkmanager.enable = true;
    useDHCP = false;
    interfaces = {
      "enp5s0".useDHCP = true;
    };
    extraHosts = ''
      10.20.0.21      rpi5
      10.20.0.113     dminds-bon-03
      10.20.0.113     dminds-bon-03.int.dminds.de
    '';
  };

  services.syncthing = {
    enable = true;
    user = "richard";
    dataDir = "/data";
    configDir = "/data/.config/syncthing";
    overrideDevices = true;
    settings.devices = {
      "sync" = {
        id = "2SLDIR7-EXPR4LU-QPA7EPX-HVIJREX-6C4KX2P-XW6SKKB-OCMPRYN-O7SIZQK";
      };
    };
  };

  services = {
    logind.settings.Login.KillUserProcesses = true;
  };

  boot = {
    blacklistedKernelModules = [ "nouveau" ];
    loader = {
      systemd-boot = {
        enable = true;
        configurationLimit = 10;
        consoleMode = "max";
      };
      efi = {
        canTouchEfiVariables = true;
      };
      timeout = lib.mkForce 3000;
    };
  };

  i18n.defaultLocale = "en_US.UTF-8";
  console = {
    font = "Lat2-Terminus16";
    keyMap = "us";
  };

  time.timeZone = "Europe/Berlin";

  hardware = {
    graphics.enable = true;
    nvidia.package = config.boot.kernelPackages.nvidiaPackages.beta;
    nvidia.modesetting.enable = true;
    nvidia.open = false;
  };
  services.xserver.videoDrivers = [ "nvidia" ];

  sops.defaultSopsFile = ../../secrets/users.yaml;
  sops.age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
  sops.age.generateKey = true;

  system.stateVersion = "22.11";
}
