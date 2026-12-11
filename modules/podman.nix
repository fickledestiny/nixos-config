{ pkgs, ... }:

{
  virtualisation.podman = {
    enable = true;
    dockerCompat = true; # provide the `docker` command via podman
    dockerSocket.enable = true;
    defaultNetwork.settings.dns_enabled = true;
  };

  environment.systemPackages = [ pkgs.podman-compose ];
}
