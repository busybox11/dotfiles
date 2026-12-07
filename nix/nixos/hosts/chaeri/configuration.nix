{
  config,
  lib,
  pkgs,
  machine,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ../../profiles/core.nix
    ../../profiles/graphical-laptop.nix
    ../../modules/ryzen-co.nix
    ./power-profiles.nix
    (import ./cpu-pinning.nix machine)
  ];

  boot.loader.grub.enable = false;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.timeout = 5;
  boot.kernelPackages = pkgs.linuxPackages_latest;

  # systemd-boot as chainload fallback; rEFInd is the picker.
  boot.loader.systemd-boot = {
    enable = true;
    configurationLimit = 2;
  };

  boot.refind = {
    enable = true;
    allowCoexistWithSystemdBoot = true;
    shareSystemdBootKernels = true;
    maxGenerations = 2;
    timeout = 5;
    theme = pkgs.mkRefindTheme {
      name = "phamhuuloc";
      src = ./refind/theme;
    };
    hideUI = [
      "hints"
      "arrows"
    ];
    showTools = [
      "shutdown"
      "reboot"
      "firmware"
    ];
    extraDontScanDirs = [ "EFI/systemd" ];
    extraEntries = [
      {
        name = "systemd-boot (fallback)";
        loader = "\\EFI\\systemd\\systemd-bootx64.efi";
      }
    ];
  };

  hardware.i2c.enable = true;

  # CO only; TDP via ./power-profiles.nix. No iGPU CO on Strix (ryzenadj 0.19).
  services.ryzen-co = {
    enable = true;
    curveOptimizerMv = -30;
    applyPowerLimits = false;
  };

  boot.extraModulePackages = [
    config.boot.kernelPackages.ryzen-smu
  ]
  ++ lib.optionals (lib.versionOlder config.boot.kernelPackages.kernel.version "7.3") [
    (config.boot.kernelPackages.callPackage ./asus-armoury-h7606.nix { })
  ];
  boot.blacklistedKernelModules =
    lib.optionals (lib.versionOlder config.boot.kernelPackages.kernel.version "7.3")
      [ "asus-armoury" ];

  boot.extraModprobeConfig = ''
    options nvidia NVreg_RegistryDwords="RMUseSwI2c=0x01;RMI2cSpeed=100"
    options nvidia NVreg_EnableS0ixPowerManagement=1
    options nvidia NVreg_UsePageAttributeTable=1
    options nvidia NVreg_InitializeSystemMemoryAllocations=0
  '';

  boot.kernelParams = lib.mkMerge [
    [ "amdgpu.dcdebugmask=0x400" ]
    (lib.mkAfter [ "pcie_aspm.policy=powersupersave" ])
  ];

  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    open = true;
    modesetting.enable = true;
    powerManagement.enable = true;
    powerManagement.finegrained = true;
    dynamicBoost.enable = true;
    nvidiaSettings = true;
    package =
      let
        base = config.boot.kernelPackages.nvidiaPackages.latest;
      in
      base
      // {
        open = base.open.overrideAttrs (old: {
          patches =
            (old.patches or [ ])
            ++ [
              ./patches/nvidia-open-defer-nvpcf-d3cold.patch
            ]
            ++ lib.optionals (lib.versionAtLeast config.boot.kernelPackages.kernel.version "7.3") [
              ./patches/nvidia-open-rtd3-linux-7.3.patch
            ];
        });
      };

    prime = {
      offload = {
        enable = true;
        enableOffloadCmd = true;
      };
      nvidiaBusId = "PCI:64:0:0";
      amdgpuBusId = "PCI:65:0:0";
    };
  };

  boot.kernelModules = lib.mkForce (
    [
      "kvm-amd"
      "nvidia_uvm"
      "i2c-dev"
      "uinput"
      "ryzen_smu"
    ]
    ++ lib.optionals (lib.versionOlder config.boot.kernelPackages.kernel.version "7.3") [
      "asus-armoury-h7606"
    ]
    ++ lib.optionals (lib.versionAtLeast config.boot.kernelPackages.kernel.version "7.3") [
      "asus-armoury"
    ]
  );

  specialisation.nvidia.configuration = {
    system.nixos.tags = [ "nvidia" ];

    boot.kernelPackages = lib.mkForce pkgs.linuxPackages_zen;

    boot.kernelParams = lib.mkForce [
      "amdgpu.dcdebugmask=0x610"
      "amd_pstate=active"
      "nvidia_drm.modeset=1"
      "nvidia_drm.fbdev=1"
    ];

    services.displayManager.defaultSession = lib.mkForce "hyprland-uwsm-nvidia";

    boot.kernelModules = lib.mkForce (
      [
        "kvm-amd"
        "nvidia"
        "nvidia_modeset"
        "nvidia_drm"
        "nvidia_uvm"
        "i2c-dev"
        "uinput"
        "ryzen_smu"
      ]
      ++ lib.optionals (lib.versionOlder pkgs.linuxPackages_zen.kernel.version "7.3") [
        "asus-armoury-h7606"
      ]
      ++ lib.optionals (lib.versionAtLeast pkgs.linuxPackages_zen.kernel.version "7.3") [
        "asus-armoury"
      ]
    );
    hardware.nvidia-container-toolkit.enable = true;
    virtualisation.docker.daemon.settings.features.cdi = true;
  };

  services.scx-loader = {
    enable = true;
    config = {
      default_sched = "scx_lavd";
      default_mode = "Auto";
    };
  };

  services.cardwired = {
    enable = true;
    settings = {
      auto_apply_gpu_state = true;
      battery_auto_switch = false;
    };
  };

  programs.gamemode = {
    enable = true;
    enableRenice = true;
    settings = {
      general = {
        softrealtime = "auto";
        inhibit_screensaver = 1;
        renice = 10;
      };
      gpu = {
        apply_gpu_optimisations = "no";
      };
    };
  };

  services.tlp.enable = lib.mkForce false;

  services.tuned.enable = false;

  services.printing.enable = lib.mkForce false;

  networking.modemmanager.enable = lib.mkForce false;

  services.asusd = {
    enable = true;
    asusdConfig = {
      source = ./asusd.ron;
    };
    fanCurvesConfig = {
      source = ./fan_curves.ron;
    };
    auraConfigs = {
      "19b6" = {
        source = ./aura_19b6.ron;
      };
    };
  };

  environment.systemPackages = with pkgs; [
    ryzenadj
    config.boot.kernelPackages.turbostat
    v4l-utils
    # libvirt/KVM tooling for the pme-vm (ansible deployment path)
    virt-manager
    virt-viewer
  ];

  services.udev.extraRules = ''
    KERNEL=="card[0-9]", KERNELS=="0000:65:00.0", SUBSYSTEM=="drm", SUBSYSTEMS=="pci", SYMLINK+="dri/amd-igpu"
    KERNEL=="card[0-9]", KERNELS=="0000:64:00.0", SUBSYSTEM=="drm", SUBSYSTEMS=="pci", SYMLINK+="dri/nvidia-dgpu"
    ACTION=="add|bind", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", ATTR{class}=="0x040300", TEST=="power/control", ATTR{power/control}="auto"
    ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="3277", ATTR{idProduct}=="0059", TEST=="power/control", ATTR{power/control}="auto"
  '';

  services.howdy = {
    enable = true;
    control = "sufficient";
    settings = {
      core.suppress_unknown = true;
      debug.end_report = true;
      video.dark_threshold = 90;
    };
  };

  networking.useDHCP = lib.mkDefault true;

  users.users.root.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEXbYlSOvJuaxsDejRybBkLQwbA18fhTE3j1oIb1cR4K"
  ];

  # libvirt / KVM: lets this host run the pme-vm (Ubuntu + minikube) used by the
  # ansible deployment path (see docs/deploiement/vm-ansible.md). Lightweight:
  # just the daemon + the default NAT network. Remove this block to disable.
  virtualisation.libvirtd = {
    enable = true;
    qemu = {
      package = pkgs.qemu_kvm;
      runAsRoot = true;
      swtpm.enable = true;
    };
  };
  users.users.rain.extraGroups = lib.mkAfter [ "libvirtd" "kvm" ];

  system.stateVersion = "26.05";
}
