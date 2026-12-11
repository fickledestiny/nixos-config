{ pkgs, ... }:

{
  virtualisation.libvirtd.enable = true;
  users.users.jerem.extraGroups = [ "libvirtd" ];

  environment.systemPackages = with pkgs; [
    qemu
    libvirt
    vagrant
  ];
}
