{ config, pkgs, lib, inputs, ... }:

let
  parsec-web = pkgs.symlinkJoin {
    name = "parsec-web";
    paths = [
      (pkgs.writeShellScriptBin "parsec" ''
        exec ${pkgs.chromium}/bin/chromium --app="https://web.parsec.app" "$@"
      '')
      (pkgs.makeDesktopItem {
        name = "parsec";
        desktopName = "Parsec";
        genericName = "Remote Gaming / Desktop";
        comment = "Connect to your PC from anywhere";
        exec = "parsec %U";
        icon = "parsec";
        terminal = false;
        type = "Application";
        categories = [ "Network" "RemoteAccess" "Game" ];
        startupWMClass = "web.parsec.app";
      })
      (pkgs.runCommand "parsec-icons" { } ''
        mkdir -p $out/share/icons/hicolor/256x256/apps
        cp ${./assets/parsec.png} $out/share/icons/hicolor/256x256/apps/parsec.png
      '')
    ];
  };
in
{
  imports = [
    ./hardware-configuration.nix
    inputs.apple-silicon.nixosModules.apple-silicon-support
  ];

  # Apple Silicon uses an EFI stub via m1n1 + U-Boot; systemd-boot works fine
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = false; # Apple firmware manages EFI vars

  networking.networkmanager.enable = true;
  networking.firewall.enable = true;

  time.timeZone = "Asia/Yerevan";
  i18n.defaultLocale = "en_US.UTF-8";

  # Desktop environment (GNOME)
  desktop.gnome.enable = true;

  services.printing.enable = true;
  services.upower.enable = true;

  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = false; # aarch64 — no 32-bit layer
    pulse.enable = true;
  };

  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;

  hardware.graphics.enable = true;

  # Apple Silicon firmware (committed to nodes/rei/firmware/)
  hardware.asahi.enable = true;
  hardware.asahi.peripheralFirmwareDirectory = ./firmware;
  hardware.asahi.avd.enable = false;

  # Power management & battery lifespan
  powerManagement.enable = true;

  # Battery charge threshold to extend battery lifespan (60% limit)
  services.udev.extraRules = ''
    SUBSYSTEM=="power_supply", KERNEL=="macsmc-battery", ATTR{charge_control_end_threshold}="60"
  '';

  virtualisation.docker.enable = true;
  services.tailscale.enable = true;


  nixpkgs.config.chromium.enableWideVine = true;

  programs.firefox = {
    enable = true;
    preferences = {
      "media.gmp-widevinecdm.version" = "system-installed";
      "media.gmp-widevinecdm.visible" = true;
      "media.gmp-widevinecdm.enabled" = true;
      "media.gmp-widevinecdm.autoupdate" = false;
      "media.eme.enabled" = true;
      "media.eme.encrypted-media-encryption-scheme.enabled" = true;
    };
    preferencesStatus = "default";
    autoConfig = ''
      pref("media.gmp-widevinecdm.version", "system-installed");
      pref("media.gmp-widevinecdm.visible", true);
      pref("media.gmp-widevinecdm.enabled", true);
      pref("media.gmp-widevinecdm.autoupdate", false);
      pref("media.eme.enabled", true);
      pref("media.eme.encrypted-media-encryption-scheme.enabled", true);
    '';
  };

  # Widevine CDM for ARM64 (Asahi / Apple Silicon)
  systemd.tmpfiles.rules = [
    "L+ /var/lib/widevine/gmp-widevinecdm/system-installed/libwidevinecdm.so - - - - ${pkgs.widevine-cdm}/share/google/chrome/WidevineCdm/_platform_specific/linux_arm64/libwidevinecdm.so"
    "L+ /var/lib/widevine/gmp-widevinecdm/system-installed/manifest.json - - - - ${pkgs.widevine-cdm}/share/google/chrome/WidevineCdm/manifest.json"
    "L+ /var/lib/widevine/WidevineCdm - - - - ${pkgs.widevine-cdm}/share/google/chrome/WidevineCdm"
  ];

  environment.sessionVariables = {
    MOZ_GMP_PATH = "/var/lib/widevine/gmp-widevinecdm/system-installed";
  };

  programs._1password.enable = true;
  programs._1password-gui = {
    enable = true;
    polkitPolicyOwners = [ "gmglbn_0" ];
  };

  environment.shellAliases = {
    deploy = "/home/gmglbn_0/git/nixos-config/scripts/deploy.sh";
  };
  environment.systemPackages = with pkgs; [
    fastfetch
    htop
    lm_sensors
    smartmontools
    chromium
    google-chrome
    parsec-web
  ];

  users.users.gmglbn_0 = {
    extraGroups = [ "networkmanager" "wheel" "docker" "video" "audio" ];
    packages = with pkgs; [
      alacritty
      fastfetch
      htop
      ayugram-desktop
      google-antigravity-ide
      antigravity-cli
      zed-editor
      nodejs_22
      nil
      prismlauncher
      orca-slicer
    ];
  };

  security.sudo.wheelNeedsPassword = false;

  # Distributed builds
  nix.settings.trusted-users = [ "root" "gmglbn_0" ];
  nix.distributedBuilds = true;
  nix.buildMachines = [
    {
      hostName = "indulgence";
      system = "x86_64-linux";
      protocol = "ssh-ng";
      sshUser = "gmglbn_0";
      sshKey = "/root/.ssh/id_ed25519";
      maxJobs = 8;
      speedFactor = 2;
      supportedFeatures = [ "nixos-test" "benchmark" "big-parallel" "kvm" ];
      mandatoryFeatures = [ ];
    }
  ];
  nix.extraOptions = ''
    builders-use-substitutes = true
  '';

  system.stateVersion = "25.11";
}
