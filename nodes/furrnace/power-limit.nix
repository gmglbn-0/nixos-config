{ pkgs, ... }:

let
  furrnace-power-ctl = pkgs.writeShellScriptBin "furrnace-power-ctl" ''
    set -euo pipefail

    PL1_PATH="/sys/class/powercap/intel-rapl:0/constraint_0_power_limit_uw"
    NO_TURBO_PATH="/sys/devices/system/cpu/intel_pstate/no_turbo"

    case "''${1:-}" in
      set-pl)
        watts="''${2:-}"
        if ! [[ "$watts" =~ ^[0-9]+$ ]] || [ "$watts" -lt 8 ] || [ "$watts" -gt 65 ]; then
          echo "Invalid power limit: $watts (expected 8..65)" >&2
          exit 1
        fi
        echo $((watts * 1000000)) > "$PL1_PATH"
        ;;
      set-boost)
        boost="''${2:-}"
        case "$boost" in
          1) echo 0 > "$NO_TURBO_PATH" ;;
          0) echo 1 > "$NO_TURBO_PATH" ;;
          *)
            echo "Invalid boost value: $boost (expected 0 or 1)" >&2
            exit 1
            ;;
        esac
        ;;
      *)
        echo "Usage: furrnace-power-ctl {set-pl <8..65>|set-boost <0|1>}" >&2
        exit 1
        ;;
    esac
  '';

  power-limit-extension = pkgs.stdenvNoCC.mkDerivation {
    pname = "gnome-shell-extension-furrnace-power-limit";
    version = "1.0.0";
    src = ./power-limit-extension;

    dontBuild = true;

    installPhase = ''
      mkdir -p $out/share/gnome-shell/extensions/power-limit@furrnace
      cp metadata.json extension.js $out/share/gnome-shell/extensions/power-limit@furrnace/
    '';
  };
in
{
  environment.systemPackages = [
    furrnace-power-ctl
    power-limit-extension
  ];
}
