{ ... }:

{
  # Managed browser policies, written to /etc/chromium/policies/managed.
  # Helium reads Chromium's policy dir on Linux (only Windows is rebranded).
  programs.chromium = {
    enable = true;
    extensions = [
      # Warren — Vaultwarden client (https://github.com/zoltrons/warren),
      # force-installed and auto-updated from its GitHub releases.
      "nkaabaakdmjjoplnpijkcnpmenphaikf;https://github.com/zoltrons/warren/releases/latest/download/updates.xml"
    ];
  };
}
