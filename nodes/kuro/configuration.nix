{ config, pkgs, lib, inputs, ... }:

{
  imports = [
    ./hardware-configuration.nix
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.networkmanager.enable = true;
  networking.firewall.enable = true;

  time.timeZone = "Asia/Yerevan";
  i18n.defaultLocale = "en_US.UTF-8";

  # TV auto-login user
  users.users.tv = {
    isNormalUser = true;
    description = "Living Room TV User";
    extraGroups = [ "wheel" "video" "audio" "networkmanager" "input" ];
  };

  # Desktop environment (KDE Plasma Bigscreen)
  services.xserver.enable = true;
  services.desktopManager.plasma6.enable = true;

  services.displayManager = {
    sddm = {
      enable = true;
      wayland.enable = true;
    };
    autoLogin = {
      enable = true;
      user = "tv";
    };
    defaultSession = "plasma";
  };

  # Hardware acceleration (Intel N100 Alder Lake-N)
  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver  # VA-API QuickSync driver for AV1, HEVC 10-bit, VP9, H.264
      intel-vaapi-driver  # Legacy i965 fallback
      libvdpau-va-gl
    ];
  };

  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # Bluetooth (Android TV remote & gamepads)
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  # Packages
  environment.systemPackages = with pkgs; [
    # TV UI & Media Players
    kdePackages.plasma-bigscreen
    kodi-wayland
    jellyfin-media-player
    mpv

    # HDMI-CEC Utilities (Pulse-Eight USB-CEC Adapter support)
    libcec

    # System & Diagnostics
    intel-gpu-tools
    libva-utils
    git
    htop
    curl
  ];

  powerManagement.enable = true;

  system.stateVersion = "24.11";
}
