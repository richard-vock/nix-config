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
    ./hardware-configuration.nix
    profiles-base
    profiles-desktop
    users-richardvock
    mixins-sops
    mixins-obs
    mixins-thunderbird
    mixins-keepassxc
    mixins-docker
    mixins-brother
    mixins-direnv
    mixins-qemu
    mixins-nodejs
    mixins-tailscale
    mixins-nix-ld
    mixins-open-webui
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

  users.users.richard.extraGroups = [
    "video"
    "networkmanager"
  ];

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
    hostName = "office";
    networkmanager.enable = true;
    networkmanager.plugins = [ pkgs.networkmanager-openvpn ];
    useDHCP = false;
    interfaces = {
      "enp6s0".useDHCP = true;
    };
    extraHosts = "";
  };

  environment.systemPackages = [ pkgs.piper ];

  services = {
    logind.settings.Login.KillUserProcesses = true;
    ratbagd.enable = true;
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
    nvidia.package = config.boot.kernelPackages.nvidiaPackages.latest;
    nvidia.modesetting.enable = true;
    nvidia.open = true;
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
  sops.age.keyFile = "/var/lib/sops-nix/key.txt";

  system.stateVersion = "26.05";
}
