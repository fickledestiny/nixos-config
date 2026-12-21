{ config, pkgs, lib, inputs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./disko.nix
    ./nvidia.nix
    ../../modules/base.nix
    ../../modules/desktop.nix
    ../../modules/ai.nix
    ../../modules/gaming.nix
    ../../modules/users.nix
    ../../modules/battery-blink.nix
    ../../modules/wireguard.nix
    ../../modules/podman.nix
    ../../modules/virtualization.nix
    ../../modules/nix-ld.nix
    ../../modules/browser.nix
    ../../modules/printing.nix
  ];

  networking.hostName = "t-800";

  boot.loader.systemd-boot.enable = lib.mkForce true;
  boot.loader.efi.canTouchEfiVariables = lib.mkForce true;
  boot.loader.grub.enable = false;

  # Test VM: `nix run .#vm` (or `nixos-rebuild build-vm --flake .#t-800`).
  # Strips the hardware-specific parts (LUKS, swap/hibernate, NVIDIA, ollama).
  virtualisation.vmVariant = {
    virtualisation = {
      memorySize = 8192;
      cores = 4;
      diskSize = 8192;
      qemu.options = [
        "-vga none"
        "-device virtio-vga-gl"
        "-display gtk,gl=on,grab-on-hover=on,show-cursor=on"
      ];
    };
    boot.loader.systemd-boot.enable = lib.mkOverride 10 false; # host uses mkForce true
    boot.loader.efi.canTouchEfiVariables = lib.mkOverride 10 false;
    boot.initrd.luks.devices = lib.mkForce { };
    boot.resumeDevice = lib.mkForce "";
    swapDevices = lib.mkForce [ ];
    fileSystems."/boot" = lib.mkForce { device = "tmpfs"; fsType = "tmpfs"; };
    # No password in the VM: log in as jerem with an empty password
    users.users.jerem.initialHashedPassword = "";
    services.xserver.videoDrivers = lib.mkForce [ "modesetting" ];
    hardware.nvidia.prime.offload.enable = lib.mkForce false;
    hardware.nvidia.prime.offload.enableOffloadCmd = lib.mkForce false;
    hardware.nvidia.powerManagement.finegrained = lib.mkForce false;
    services.ollama.enable = lib.mkForce false;
    systemd.services.battery-blink.enable = lib.mkForce false;
  };

  # Dell XPS hardware niceties
  services.fwupd.enable = true;
  services.thermald.enable = true;
  # power-profiles-daemon manages performance/balanced/power-saver profiles
  # (replaces tlp — they conflict)
  services.power-profiles-daemon.enable = true;
  hardware.cpu.intel.updateMicrocode = true;

  system.stateVersion = "24.11";
}
