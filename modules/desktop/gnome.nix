{ config, lib, pkgs, ... }:

with lib;

let
  cfg = config.desktop.gnome;
in
{
  options.desktop.gnome = {
    enable = mkEnableOption "GNOME desktop environment with curated extensions and apps";
  };

  config = mkIf cfg.enable {
    # Display server, display manager and desktop
    services.xserver.enable = true;
    services.desktopManager.gnome.enable = true;

    services.displayManager.gdm.enable = true;

    # Power management
    # Native GNOME Quick Settings integration
    services.power-profiles-daemon.enable = mkDefault true;

    # Exclude unwanted default apps
    environment.gnome.excludePackages = with pkgs; [
      gnome-tour
      geary
      epiphany
    ];

    # Core GNOME applications and utilities
    environment.systemPackages = with pkgs; [
      # Terminal & Configuration Tools
      ptyxis
      gnome-tweaks
      dconf-editor

      # Shell Extensions
      gnomeExtensions.appindicator
      gnomeExtensions.blur-my-shell
      gnomeExtensions.caffeine
      gnomeExtensions.dash-to-dock
      gnomeExtensions.fuzzy-app-search
      gnomeExtensions.gjs-osk
      gnomeExtensions.touchup
      gnomeExtensions.tray-icons-reloaded
      gnomeExtensions.vitals

      # Catppuccin Mocha Theme & Icons
      (catppuccin-gtk.override {
        accents = [ "lavender" ];
        variant = "mocha";
        size = "standard";
      })
      papirus-icon-theme
      (catppuccin-papirus-folders.override {
        flavor = "mocha";
        accent = "lavender";
      })
    ];

    # DConf presets
    # Configures window controls, dark theme, and extension defaults
    programs.dconf.enable = true;
    programs.dconf.profiles.user.databases = [
      {
        settings = {
          "org/gnome/desktop/wm/preferences" = {
            button-layout = "appmenu:minimize,maximize,close";
          };
          "org/gnome/desktop/interface" = {
            color-scheme = "prefer-dark";
            enable-hot-corners = false;
            gtk-theme = "catppuccin-mocha-lavender-standard";
            cursor-theme = "Adwaita";
            icon-theme = "Papirus-Dark";
          };
          "org/gnome/shell" = {
            disable-user-extensions = false;
            enabled-extensions = [
              "appindicatorsupport@rgcjonas.gmail.com"
              "blur-my-shell@aunetx"
              "caffeine@patapon.info"
              "dash-to-dock@micxgx.gmail.com"
              "gjsosk@vishram1123.com"
              "gnome-fuzzy-app-search@gnome-shell-extensions.Czarlie.gitlab.com"
              "touchup@mityax"
              "trayIconsReloaded@selfmade.pl"
              "Vitals@CoreCoding.com"
            ];
          };
          "org/gnome/shell/extensions/dash-to-dock" = {
            click-action = "minimize-or-previews";
            scroll-action = "cycle-windows";
            dock-position = "BOTTOM";
            extend-height = false;
            apply-custom-theme = false;
          };
          "org/gnome/shell/extensions/vitals" = {
            hot-sensors = [ "_processor_usage_" "_memory_usage_" "_temperature_processor_" ];
            show-temperature = true;
            show-voltage = false;
            show-fan = false;
          };
        };
      }
    ];

    # Udev and hardware integration
    services.udev.packages = with pkgs; [ gnome-settings-daemon ];
  };
}
