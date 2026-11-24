{ config, lib, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelPackages = pkgs.linuxPackages_6_12;

  # Kernel patches for Mi Pad 2 - REQUIRED for boot and audio
  boot.kernelPatches = [
    {
      name = "i915-fix";
      patch = ./patches/latte-i915-fix-6.18.patch;
    }
    {
      name = "audio-fix";
      patch = ./patches/latte-audio-fix-6.18.patch;
    }
  ];

  networking.networkmanager.enable = true;
  networking.firewall.enable = false;

  time.timeZone = "Asia/Yerevan";
  i18n.defaultLocale = "en_US.UTF-8";

  # Phosh mobile desktop
  services.xserver = {
    enable = true;
    desktopManager.phosh = {
      enable = true;
      group = "users";
      user = "gmglbn_0";
    };
  };

  services.libinput.enable = true;

  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  services.tailscale.enable = true;

  programs.firefox.enable = true;

  environment.systemPackages = with pkgs; [
    lshw
  ];

  security.sudo.wheelNeedsPassword = false;

  system.stateVersion = "24.11";
}
