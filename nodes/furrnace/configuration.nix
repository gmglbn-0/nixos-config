{ config, pkgs, lib, inputs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./power-limit.nix
    inputs.kait2en.nixosModules.default
    inputs.sonora.nixosModules.default
  ];

  # Apple T2
  hardware.apple-t2 = {
    enable = true;
    model = "MacBookPro16,1";
    firmware.enable = true;
    touchid = {
      enable = true;
      bindUser = "gmglbn_0";
    };
  };

  hardware.apple.touchBar.settings = {
    ShowButtonOutlines = false;
    EnablePixelShift = true;
    AdaptiveBrightness = true;
    MediaLayerKeys = [
      { Stretch = 4; }
      { Icon = "brightness_low";  Action = "BrightnessDown"; }
      { Icon = "brightness_high"; Action = "BrightnessUp"; }
      { Icon = "play_pause";      Action = "PlayPause"; }
      { Icon = "fast_forward";    Action = "NextSong"; }
      { Icon = "volume_down";     Action = "VolumeDown"; }
      { Icon = "volume_up";       Action = "VolumeUp"; }
      { Icon = "camera";          Action = "Sysrq"; }
      { Icon = "globe";           Action = [ "LeftMeta" "Space" ]; }
    ];
  };

  environment.etc = {
    "tiny-dfr/camera.svg".source = ./tiny-dfr/camera.svg;
    "tiny-dfr/globe.svg".source = ./tiny-dfr/globe.svg;
  };

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelPackages = pkgs.linuxPackages_latest;

  networking.networkmanager.enable = true;
  networking.firewall.enable = false;

  time.timeZone = "Asia/Yerevan";
  i18n.defaultLocale = "en_US.UTF-8";

  desktop.gnome.enable = true;

  services.xserver.xkb = {
    layout = "us,ru";
    variant = "";
  };

  services.printing.enable = true;
  services.upower.enable = true;
  services.hardware.bolt.enable = true;

  # Dual GPU offloading daemon
  services.switcherooControl.enable = true;

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  powerManagement.enable = true;
  services.thermald.enable = true;

  services.tailscale.enable = true;
  virtualisation.docker.enable = true;

  programs = {
    sonora.enable = true;
    steam.enable = true;
    _1password.enable = true;
    _1password-gui = {
      enable = true;
      polkitPolicyOwners = [ "gmglbn_0" ];
    };
    firefox = {
      enable = true;
      preferences = {
        "media.eme.enabled" = true;
      };
    };
  };

  environment.shellAliases = {
    deploy = "/home/gmglbn_0/git/nixos-config/scripts/deploy.sh";
  };

  environment.systemPackages = with pkgs; [
    lm_sensors
    smartmontools
    radeontop
    vulkan-tools
  ];

  nixpkgs.config.permittedInsecurePackages = [ "olm-3.2.16" ];

  users.users.gmglbn_0 = {
    extraGroups = [ "networkmanager" "wheel" "docker" "video" "audio" "adbusers" ];
    packages = with pkgs; [
      # Terminal & Dev
      alacritty
      zed-editor
      google-antigravity-ide
      antigravity-cli
      android-tools

      # Browsers
      chromium

      # Messengers & Mail
      ayugram-desktop
      thunderbird
      signal-desktop
      slack
      nheko

      # Media & Streaming
      spotify
      mpv
      obs-studio

      # Network & Remote
      qbittorrent-enhanced
      parsec-bin
      gnome-connections

      # Archives & Utilities
      file-roller
      orca-slicer
    ];
  };

  security.sudo.wheelNeedsPassword = false;

  system.stateVersion = "25.11";
}
