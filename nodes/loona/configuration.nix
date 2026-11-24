{ config, pkgs, lib, inputs, ... }:
{
  imports = [
    ./hardware-configuration.nix
    inputs.nixos-hardware.nixosModules.lenovo-thinkpad-x13-yoga
    inputs.lanzaboote.nixosModules.lanzaboote
    ../../modules
  ];

  # Secure Boot (Lanzaboote)
  boot = {
    loader = {
      systemd-boot.enable = lib.mkForce false;
      efi.canTouchEfiVariables = true;
    };
    lanzaboote = {
      enable = true;
      pkiBundle = "/var/lib/sbctl";
    };
    initrd = {
      kernelModules = [ "i915" "amdgpu" "thunderbolt" ];
    };
    kernelModules = [ "amdgpu" ];
    kernelParams = [
      "modprobe.blacklist=spi-nor"
      "modprobe.blacklist=kvm_amd"
      "i2c-i801.disable_features=0x10"
    ];
    extraModprobeConfig = ''
      options thinkpad_acpi fan_control=1
    '';
  };

  networking = {
    networkmanager.enable = true;
    firewall.enable = false;
    modemmanager.enable = true;
  };

  services.quectel-modem-fix.enable = true;

  time.timeZone = "Asia/Yerevan";
  i18n = {
    defaultLocale = "en_US.UTF-8";
    extraLocaleSettings = {
      LC_ADDRESS = "en_US.UTF-8";
      LC_IDENTIFICATION = "en_US.UTF-8";
      LC_MEASUREMENT = "en_US.UTF-8";
      LC_MONETARY = "en_US.UTF-8";
      LC_NAME = "en_US.UTF-8";
      LC_NUMERIC = "en_US.UTF-8";
      LC_PAPER = "en_US.UTF-8";
      LC_TELEPHONE = "en_US.UTF-8";
      LC_TIME = "en_US.UTF-8";
    };
  };

  # Desktop environment (GNOME)
  desktop.gnome.enable = true;

  services.xserver = {
    videoDrivers = [ "amdgpu" "modesetting" ];
    xkb = {
      layout = "us,ru";
      variant = "";
    };
  };

  # Tablet sensors for Yoga
  hardware.sensor.iio.enable = true;

  # Dual GPU offloading daemon
  services.switcherooControl.enable = true;

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  # AMD eGPU
  hardware.amdgpu = {
    initrd.enable = true;
    opencl.enable = true;
  };

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      libva
      libva-utils
      mesa
      libva-vdpau-driver
      libvdpau-va-gl
      intel-media-driver
      intel-vaapi-driver
      intel-compute-runtime
      rocmPackages.clr
      rocmPackages.clr.icd
    ];
  };

  # Power and thermals
  services.upower.enable = true;
  services.thermald.enable = true;

  services.thinkfan = {
    enable = true;
    levels = [
      [ 0     0  70 ]
      [ 1    65  75 ]
      [ 2    70  80 ]
      [ 3    75  85 ]
      [ 6    80  90 ]
      [ 7    85  95 ]
      [ "level auto" 90  32767 ]
    ];
  };

  powerManagement.powertop.enable = true;

  services = {
    printing.enable = true;
    pulseaudio.enable = false;
    pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
    };
  };
  security.rtkit.enable = true;

  services.hardware.bolt.enable = true;
  security.tpm2 = {
    enable = true;
    pkcs11.enable = true;
  };
  services.tailscale.enable = true;

  programs = {
    steam.enable = true;
    _1password.enable = true;
    _1password-gui = {
      enable = true;
      polkitPolicyOwners = [ "gmglbn_0" ];
    };
    firefox.enable = true;
  };

  # Dynamic linker libraries for unpatched binaries
  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = with pkgs; [
    stdenv.cc.cc.lib
    zlib
    openssl
    libGL
    libGLU
    vulkan-loader
    libxkbcommon
    wayland
    alsa-lib
    libpulseaudio
    pipewire
    udev
    libx11
    libxcursor
    libxrandr
    libxxf86vm
    libxi
    libxinerama
    libxext
    libxrender
    libxtst
    libxfixes
    libxcomposite
    libxdamage
    libpng
    freetype
    fontconfig
    flite
  ];

  nixpkgs.config.permittedInsecurePackages = [ "olm-3.2.16" ];
  nixpkgs.config.chromium.enableWideVine = true;
  security.sudo.wheelNeedsPassword = false;

  users = {
    users.gmglbn_0 = {
      extraGroups = [ "libvirtd" "kvm" "video" "render" "dialout" "adbusers" ];
      packages = with pkgs; [
        android-tools
        scrcpy
        thunderbird
        qbittorrent-enhanced
        krita
        ayugram-desktop
        zed-editor
        parsec-bin
        obs-studio
        dnsmasq
        libmbim
        libqmi
        pciutils
        usbutils
        nodejs_22
        pkg-config
        freetype
        fontconfig
        nheko
        signal-desktop
        chromium
        slack
        mpv
        (modrinth-app.overrideAttrs (old: {
          runtimeDependencies = "${old.runtimeDependencies}:${lib.makeLibraryPath (with pkgs; [
            vulkan-loader
            libxi
            libxinerama
            libxkbcommon
            wayland
            libxrender
            libxtst
          ])}";
        }))
        spotify
        file-roller
        p7zip
        unrar
        gnome-connections
      ];
    };
  };

  # Specialisations (eGPU dock)
  specialisation = {
    egpu.configuration = {
      # Disable multi-GPU offload daemon as eGPU is the primary GPU
      services.switcherooControl.enable = lib.mkForce false;

      # Force AMD eGPU as primary GPU for applications and 3D rendering
      environment.sessionVariables = {
        DRI_PRIME = "1";
      };
    };
  };

  environment.systemPackages = with pkgs; [
    fastfetch
    hyfetch
    modemmanager
    google-antigravity-ide
    e2fsprogs
    libimobiledevice
    ifuse
    radeontop
    clinfo
    vulkan-tools
    jdk25
    (writeShellScriptBin "modrinth" "exec ${modrinth-app}/bin/ModrinthApp \"$@\"")
    (writeShellScriptBin "modrinth-app" "exec ${modrinth-app}/bin/ModrinthApp \"$@\"")
  ];

  system.stateVersion = "25.11";
}
