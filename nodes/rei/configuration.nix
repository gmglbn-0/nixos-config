{ config, pkgs, lib, inputs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    inputs.apple-silicon.nixosModules.apple-silicon-support
  ];

  # ── Boot ─────────────────────────────────────────────────────────────────
  # Apple Silicon uses an EFI stub via m1n1 + U-Boot; systemd-boot works fine
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = false; # Apple firmware manages EFI vars

  # ── Networking ───────────────────────────────────────────────────────────
  networking.networkmanager.enable = true;
  networking.firewall.enable = true;

  # ── Time & Locale ────────────────────────────────────────────────────────
  time.timeZone = "Asia/Yerevan";
  i18n.defaultLocale = "en_US.UTF-8";

  # ── Desktop Environment (GNOME) ─────────────────────────────────────────
  services.xserver.enable = true;
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;

  # Printing & Laptop Power Management
  services.printing.enable = true;
  services.upower.enable = true;

  # ── Audio ────────────────────────────────────────────────────────────────
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = false; # aarch64 — no 32-bit layer
    pulse.enable = true;
  };

  # ── Bluetooth ────────────────────────────────────────────────────────────
  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;

  # ── Hardware acceleration ────────────────────────────────────────────────
  hardware.graphics.enable = true;

  # ── Apple Silicon firmware ───────────────────────────────────────────────
  # Peripheral firmware is committed to the repo at nodes/rei/firmware/
  hardware.asahi.enable = true;
  hardware.asahi.peripheralFirmwareDirectory = ./firmware;
  hardware.asahi.avd.enable = false;

  # ── Power management ─────────────────────────────────────────────────────
  powerManagement.enable = true;

  # Battery charge threshold to extend battery lifespan (60% limit)
  services.udev.extraRules = ''
    SUBSYSTEM=="power_supply", KERNEL=="macsmc-battery", ATTR{charge_control_end_threshold}="60"
  '';

  # ── Docker ───────────────────────────────────────────────────────────────
  virtualisation.docker.enable = true;

  # ── Tailscale ────────────────────────────────────────────────────────────
  services.tailscale.enable = true;

  # ── SSH ──────────────────────────────────────────────────────────────────
  services.openssh.settings = {
    PasswordAuthentication = false;
    PermitRootLogin = "prohibit-password";
  };

  users.users.root.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIB8hdK1kb0EHpDzC5WTLkQ4kS5GFt8IBZRjjgNx7SKj8"
  ];

  # ── Programs & Shell ─────────────────────────────────────────────────────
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
  programs.zsh.enable = true;
  programs.zsh.ohMyZsh = {
    enable = true;
    plugins = [ "git" "sudo" ];
  };
  users.defaultUserShell = pkgs.zsh;

  environment.shellAliases = {
    deploy = "/home/gmglbn_0/git/nixos-config/scripts/deploy.sh";
  };
  environment.systemPackages = with pkgs; [
    alacritty
    fastfetch
    htop
    hdparm
    lm_sensors
    smartmontools
    wl-clipboard
    chromium
    google-chrome
  ];

  # ── User ─────────────────────────────────────────────────────────────────
  users.users.gmglbn_0 = {
    extraGroups = [ "networkmanager" "wheel" "docker" "video" "audio" ];
    packages = with pkgs; [
      alacritty
      fastfetch
      htop
      ayugram-desktop
      google-antigravity-ide
      zed-editor
    ];
  };

  # ── Sudo ─────────────────────────────────────────────────────────────────
  security.sudo.wheelNeedsPassword = false;

  # ── Nix & Distributed Builds ─────────────────────────────────────────────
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

  # ── State version ────────────────────────────────────────────────────────
  system.stateVersion = "25.11";
}
