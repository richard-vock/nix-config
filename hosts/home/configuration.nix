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
    mixins-figcraft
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
    mixins-openwhispr
    mixins-herdr
  ];
  home-manager = {
    useUserPackages = true;
    users = import "${inputs.self}/users";
    sharedModules = [
      {
        _module.args.pkgsPath = inputs.nixpkgs;
        nixpkgs.config.allowUnfree = true;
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
    # Temporary: isolate the tunnel timeout seen after upgrading to 1.106.5.
    tailscale.package =
      lib.mkForce
        inputs.nixpkgs-tailscale.legacyPackages.${pkgs.stdenv.hostPlatform.system}.tailscale;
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
    graphics.enable32Bit = true;
    nvidia-container-toolkit.enable = true;
    nvidia.package = config.boot.kernelPackages.nvidiaPackages.beta;
    nvidia.modesetting.enable = true;
    nvidia.open = false;
  };
  services.xserver.videoDrivers = [ "nvidia" ];

  virtualisation.docker = {
    rootless.enable = lib.mkForce true;
    rootless.setSocketVariable = lib.mkForce true;
    rootless.daemon.settings = {
      default-runtime = "nvidia";
      features.cdi = true;
      runtimes.nvidia = {
        path = lib.getExe' (lib.getOutput "tools" config.hardware.nvidia-container-toolkit.package) "nvidia-container-runtime";
        args = [ ];
      };
    };
    rootless.extraPackages = [
      (lib.getOutput "tools" config.hardware.nvidia-container-toolkit.package)
    ];
  };

  environment.etc."nvidia-container-runtime/config.toml".text = ''
    disable-require = true
    supported-driver-capabilities = "compat32,compute,display,graphics,ngx,utility,video"
    [nvidia-container-cli]
    environment = []
    ldconfig = "@${lib.getExe' pkgs.glibc "ldconfig"}"
    load-kmods = true
    no-cgroups = true
    path = "${lib.getExe' pkgs.libnvidia-container "nvidia-container-cli"}"
    [nvidia-container-runtime]
    mode = "cdi"
    runtimes = ["docker-runc", "runc", "crun"]
    [nvidia-container-runtime-hook]
    path = "${lib.getOutput "tools" config.hardware.nvidia-container-toolkit.package}/bin/nvidia-container-runtime-hook"
    skip-mode-detection = false
    [nvidia-ctk]
    path = "${lib.getExe' config.hardware.nvidia-container-toolkit.package "nvidia-ctk"}"
  '';

  sops.defaultSopsFile = ../../secrets/users.yaml;
  sops.age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
  sops.age.generateKey = true;

  system.stateVersion = "22.11";
}
