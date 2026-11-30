{ ... }:

# WireGuard VPN to home, managed as a NetworkManager profile named "home".
# Toggle with `nmcli connection up home` / `nmcli connection down home`
# (or the waybar VPN button).
#
# Secrets (private key, peer public key, public endpoint) are NOT stored in
# this repo / the nix store. Their source of truth is the Bitwarden item
# "wireguard-home":
#   password                 -> HOME_WG_PRIVATE_KEY
#   custom field "peer_public_key" -> HOME_WG_PEER_PUBLIC_KEY
#   custom field "endpoint"  -> HOME_WG_ENDPOINT   (host:port)
# Run `sync-secrets wireguard` to write them to a root-only env file, which
# NetworkManager-ensure-profiles substitutes into the profile at boot:
#
#   /var/lib/secrets/wireguard-home.env   (root:root, 0600)
let
  secretFile = "/var/lib/secrets/wireguard-home.env";
in
{
  systemd.tmpfiles.rules = [ "d /var/lib/secrets 0700 root root -" ];

  networking.networkmanager.ensureProfiles = {
    environmentFiles = [ secretFile ];

    profiles.home = {
      connection = {
        id = "home";
        type = "wireguard";
        interface-name = "home";
        autoconnect = false;
      };

      wireguard = {
        private-key = "$HOME_WG_PRIVATE_KEY";
      };

      "wireguard-peer.$HOME_WG_PEER_PUBLIC_KEY" = {
        endpoint = "$HOME_WG_ENDPOINT";
        persistent-keepalive = 25;
        allowed-ips = "192.168.50.0/24;192.168.1.0/24;192.168.10.0/24;192.168.30.0/24;";
      };

      ipv4 = {
        method = "manual";
        address1 = "192.168.50.11/32";
        dns = "192.168.50.254;";
        dns-search = "home;";
      };

      ipv6.method = "disabled";
    };
  };
}
