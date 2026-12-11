{ pkgs, ... }:

{
  # Run generic (non-Nix) Linux binaries: downloaded CLIs, Playwright's
  # Chromium, etc. Add only the libraries that a binary needs.
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      # Chromium (Playwright)
      glib
      nss
      nspr
      atk
      at-spi2-atk
      at-spi2-core
      cups
      dbus
      libdrm
      gtk3
      pango
      cairo
      expat
      libxkbcommon
      libgbm
      alsa-lib
      systemd
      libx11
      libxcomposite
      libxdamage
      libxext
      libxfixes
      libxrandr
      libxcb
    ];
  };
}
