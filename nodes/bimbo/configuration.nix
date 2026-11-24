{ config, pkgs, lib, inputs, ... }:

{
  imports = [
    ./hardware-configuration.nix
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.networkmanager.enable = true;
  networking.firewall.enable = true;
  networking.firewall.allowedTCPPorts = [ 3000 3001 3005 8080 ];

  time.timeZone = "Asia/Yerevan";
  i18n.defaultLocale = "en_US.UTF-8";

  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;

  hardware.graphics.enable = true;

  # Power management & headless lid behavior
  powerManagement.enable = true;

  # Disable sleep on lid close so it operates as a closed headless server
  services.logind.settings.Login = {
    HandleLidSwitch = "ignore";
    HandleLidSwitchDocked = "ignore";
    HandleLidSwitchExternalPower = "ignore";
  };

  # Turn off internal screen brightness on startup if backlight sysfs is present
  systemd.services.turn-off-backlight = {
    description = "Turn off internal screen backlight on startup";
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.bash}/bin/bash -c 'for bl in /sys/class/backlight/*; do if [ -f \"$bl/brightness\" ]; then echo 0 > \"$bl/brightness\"; fi; done'";
      RemainAfterExit = true;
    };
  };

  # Containers
  virtualisation.docker = {
    enable = true;
    daemon.settings = {
      data-root = "/data/docker";
    };
  };
  virtualisation.oci-containers.backend = "docker";

  # kaas-bot
  virtualisation.oci-containers.containers.kaas-bot = {
    image = "kaas-bot";
    ports = [ "3005:3000" ];
    volumes = [ "/data/kaas-bot/data:/app/data" ];
    environmentFiles = [ "/data/kaas-bot/.env" ];
  };

  # once-tagger
  virtualisation.oci-containers.containers.once-tagger = {
    image = "once-tagger";
    volumes = [ "/data/once-tagger/data:/app/data" ];
    environmentFiles = [ "/data/once-tagger/.env" ];
  };

  # OpenSpeedTest
  virtualisation.oci-containers.containers.openspeedtest = {
    image = "openspeedtest/latest";
    ports = [
      "3000:3000"
      "3001:3001"
    ];
  };

  # Firefly III
  virtualisation.oci-containers.containers.firefly-iii-db = {
    image = "postgres:15";
    environment = {
      POSTGRES_USER = "firefly";
      POSTGRES_DB = "firefly";
    };
    environmentFiles = [ "/data/firefly-iii/.env.db" ];
    volumes = [ "/data/firefly-iii/db:/var/lib/postgresql/data" ];
    extraOptions = [ "--network=firefly-net" ];
  };

  virtualisation.oci-containers.containers.firefly-iii = {
    image = "fireflyiii/core:latest";
    ports = [ "8080:8080" ];
    dependsOn = [ "firefly-iii-db" ];
    environment = {
      DB_CONNECTION = "pgsql";
      DB_HOST = "firefly-iii-db";
      DB_PORT = "5432";
      DB_DATABASE = "firefly";
      DB_USERNAME = "firefly";
    };
    environmentFiles = [ "/data/firefly-iii/.env" ];
    volumes = [ "/data/firefly-iii/upload:/var/www/html/storage/upload" ];
    extraOptions = [ "--network=firefly-net" ];
  };

  # Ensure Firefly III docker network exists before containers start
  systemd.services.docker-firefly-network = {
    description = "Create Docker network for Firefly III";
    after = [ "docker.service" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${pkgs.bash}/bin/bash -c '${pkgs.docker}/bin/docker network create firefly-net || true'";
    };
  };

  # Storage layout
  systemd.tmpfiles.rules = [
    "d /data 0755 root root -"
    "d /data/kaas-bot 0755 gmglbn_0 users -"
    "d /data/kaas-bot/data 0755 gmglbn_0 users -"
    "d /data/once-tagger 0755 gmglbn_0 users -"
    "d /data/once-tagger/data 0755 gmglbn_0 users -"
    "d /data/firefly-iii 0755 gmglbn_0 users -"
    "d /data/firefly-iii/db 0755 gmglbn_0 users -"
    "d /data/firefly-iii/upload 0775 33 users -"
  ];

  services.tailscale.enable = true;


  environment.systemPackages = [
    pkgs.hdparm
    pkgs.lm_sensors
    pkgs.smartmontools
    pkgs.hddtemp
  ];

  users.users.gmglbn_0 = {
    extraGroups = [ "docker" ];
    packages = with pkgs; [
      alacritty
      fastfetch
      htop
    ];
  };

  security.sudo.wheelNeedsPassword = false;
  nix.settings.trusted-users = [ "root" "gmglbn_0" ];

  # Nightly auto-update
  services.nixos-autoupdate = {
    enable = false;
    selfNode = "bimbo";
    flakeDir = "/home/gmglbn_0/git/nixos-config";
    telegramCredentialsFile = "/etc/nixos-updater/telegram.env";
    nodes = [
      { name = "bimbo"; host = "localhost"; }
      { name = "loona"; host = "loona"; }
      { name = "akira"; host = "akira"; }
      { name = "latte"; host = "latte"; }
    ];
  };

  system.stateVersion = "25.11";
}
