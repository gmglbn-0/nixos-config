{ config, lib, pkgs, ... }:

{
  nix = {
    settings = {
      experimental-features = [ "nix-command" "flakes" ];
      trusted-users = [ "root" "@wheel" "gmglbn_0" ];
      extra-substituters = [
        "https://nix-community.cachix.org"
        "https://nixos-apple-silicon.cachix.org"
      ];
      extra-trusted-public-keys = [
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "nixos-apple-silicon.cachix.org-1:8psDu5SA5dAD7qA0zMy5UT292TxeEPzIz8VVEr2Js20="
      ];
      auto-optimise-store = true;
    };
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 14d";
    };
  };

  nixpkgs.config.allowUnfree = true;

  boot.kernelPackages = lib.mkDefault pkgs.linuxPackages;

  environment.systemPackages = with pkgs; [
    vim
    wget
    git
    htop
    bottom
    tmux
    ncdu
    rsync
    unzip
    p7zip
    unrar
    pciutils
    usbutils
    e2fsprogs
    hyfetch
    fastfetch
    nodejs_22
  ];

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      PermitRootLogin = "prohibit-password";
    };
  };

  boot.loader.systemd-boot.configurationLimit = lib.mkDefault 10;

  programs = {
    git = {
      enable = true;
      config = {
        user = {
          name = "Kita Lembrik";
          email = "kita@lembrik.eu";
        };
        safe = {
          directory = "/home/gmglbn_0/git/nixos-config";
        };
      };
    };
    mtr.enable = true;
    kosh = {
      enable = true;
      settings = {
        init_moods = "kosh,bash";
      };
    };
  };

  # kosh looks for /etc/bash.bashrc when init_moods includes bash; load bash-completion without overriding kosh's PS1
  environment.etc."bash.bashrc".text = ''
    if shopt -q progcomp &>/dev/null; then
      . "${pkgs.bash-completion}/etc/profile.d/bash_completion.sh"
      nullglobStatus=$(shopt -p nullglob)
      shopt -s nullglob
      for p in $NIX_PROFILES; do
        for m in "$p/etc/bash_completion.d/"*; do
          . "$m"
        done
      done
      eval "$nullglobStatus"
      unset nullglobStatus p m
    fi
  '';

  systemd.tmpfiles.rules = lib.mkIf (config.programs._1password-gui.enable or false) [
    "L+ /opt/1Password/op-ssh-sign - - - - ${pkgs._1password-gui}/bin/op-ssh-sign"
  ];
  
  environment.shells = [ pkgs.kosh ];

  users = {
    defaultUserShell = pkgs.kosh;
    users = {
      root.openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIB8hdK1kb0EHpDzC5WTLkQ4kS5GFt8IBZRjjgNx7SKj8"
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPwrKg5K7ntD1x1WuVIl23zsTdppkd3gGfFsP24bUTkA"
      ];
      gmglbn_0 = {
        isNormalUser = true;
        description = "Kita Lembrik";
        extraGroups = [ "networkmanager" "wheel" ];
        openssh.authorizedKeys.keys = [
          "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPwrKg5K7ntD1x1WuVIl23zsTdppkd3gGfFsP24bUTkA"
        ];
      };
    };
  };
}