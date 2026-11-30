{ config, pkgs, lib, inputs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    inputs.kait2en.nixosModules.default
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

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelPackages = pkgs.linuxPackages_latest;

  networking.networkmanager.enable = true;
  networking.firewall.enable = true;

  time.timeZone = "Asia/Yerevan";
  i18n.defaultLocale = "en_US.UTF-8";

  desktop.gnome.enable = true;

  services.xserver.xkb = {
    layout = "us,ru";
    variant = "";
  };

  services.printing.enable = true;
  services.upower.enable = true;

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

  services.tailscale.enable = true;
  virtualisation.docker.enable = true;

  programs = {
    _1password.enable = true;
    _1password-gui = {
      enable = true;
      polkitPolicyOwners = [ "gmglbn_0" ];
    };
    firefox.enable = true;
  };

  environment.shellAliases = {
    deploy = "/home/gmglbn_0/git/nixos-config/scripts/deploy.sh";
  };

  environment.systemPackages = with pkgs; [
    lm_sensors
    smartmontools
    pciutils
    usbutils
    radeontop
    vulkan-tools
  ];

  users.users.gmglbn_0 = {
    extraGroups = [ "networkmanager" "wheel" "docker" "video" "audio" ];
    packages = with pkgs; [
      alacritty
      fastfetch
      htop
      ayugram-desktop
      zed-editor
      google-antigravity-ide
      antigravity-cli
      chromium
    ];
  };

  security.sudo.wheelNeedsPassword = false;

  system.stateVersion = "25.11";
}
