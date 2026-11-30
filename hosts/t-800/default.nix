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
  ];

  networking.hostName = "t-800";

  boot.loader.systemd-boot.enable = lib.mkForce true;
  boot.loader.efi.canTouchEfiVariables = lib.mkForce true;
  boot.loader.grub.enable = false;

  # Dell XPS hardware niceties
  services.fwupd.enable = true;
  services.thermald.enable = true;
  # power-profiles-daemon manages performance/balanced/power-saver profiles
  # (replaces tlp — they conflict)
  services.power-profiles-daemon.enable = true;
  hardware.cpu.intel.updateMicrocode = true;

  system.stateVersion = "24.11";
}
