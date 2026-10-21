{ config, lib, pkgs, modulesPath, ... }:

{
  imports =
    [ (modulesPath + "/installer/scan/not-detected.nix")
    ];

  # Apple M1 — kernel modules handled by apple-silicon-support
  boot.initrd.availableKernelModules = [ "usb_storage" "usbhid" ];
  boot.initrd.kernelModules = [ ];
  boot.kernelModules = [ ];
  boot.extraModulePackages = [ ];

  # ── Storage ──────────────────────────────────────────────────────────────
  fileSystems."/" =
    { device = "/dev/disk/by-uuid/85c72b48-2e17-4f30-beff-f996c4754a8e";
      fsType = "btrfs";
    };

  fileSystems."/boot" =
    { device = "/dev/disk/by-uuid/208A-15F9";
      fsType = "vfat";
      options = [ "fmask=0022" "dmask=0022" ];
    };

  swapDevices = [ { device = "/var/lib/swapfile"; size = 16 * 1024; } ];

  nixpkgs.hostPlatform = lib.mkDefault "aarch64-linux";
}
