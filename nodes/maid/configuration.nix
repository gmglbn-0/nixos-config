{ config, lib, pkgs, ... }:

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

  services.tailscale.enable = true;
  services.qemuGuest.enable = true;


  security.sudo.wheelNeedsPassword = false;
  nix.settings.trusted-users = [ "root" "gmglbn_0" ];

  environment.systemPackages = with pkgs; [
    btrfs-progs
  ];

  # Storage (Btrfs RAID0 game cache)
  fileSystems."/mnt/cache" = {
    device = "/dev/disk/by-label/gamestore";
    fsType = "btrfs";
    options = [ "defaults" "noatime" "compress=zstd:1" "nofail" ];
  };

  # Swap (memory headroom for Docker on 1GB VM)
  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 4096;
    }
  ];

  networking.firewall.allowedTCPPorts = [ 80 443 53 ];
  networking.firewall.allowedUDPPorts = [ 53 ];

  # Containers
  virtualisation.docker.enable = true;
  virtualisation.oci-containers.backend = "docker";

  # LanCache (game cache + DNS)
  virtualisation.oci-containers.containers.lancache-monolithic = {
    image = "lancachenet/monolithic:latest";
    ports = [
      "80:80"
      "443:443"
    ];
    environment = {
      CACHE_DISK_SIZE = "900g";
      CACHE_INDEX_SIZE = "250m";
      CACHE_MAX_AGE = "3650d";
      UPSTREAM_DNS = "1.1.1.1 1.0.0.1";
    };
    volumes = [
      "/mnt/cache/data:/data/cache"
      "/mnt/cache/logs:/data/logs"
      "/etc/localtime:/etc/localtime:ro"
    ];
  };

  virtualisation.oci-containers.containers.lancache-dns = {
    image = "lancachenet/lancache-dns:latest";
    ports = [
      "53:53/udp"
      "53:53/tcp"
    ];
    environment = {
      USE_GENERIC_CACHE = "true";
      LANCACHE_IP = "10.13.37.167";
      UPSTREAM_DNS = "1.1.1.1 1.0.0.1";
    };
  };

  # Storage layout
  systemd.tmpfiles.rules = [
    "d /mnt/cache      0755 root root -"
    "d /mnt/cache/data 0755 root root -"
    "d /mnt/cache/logs 0755 root root -"
  ];

  system.stateVersion = "25.11";
}
