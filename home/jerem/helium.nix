{ pkgs, inputs, ... }:

let
  upstream = inputs.helium.packages.${pkgs.stdenv.hostPlatform.system}.default;

  # Re-wrap the flake's AppImage so the bwrap sandbox can see the managed
  # policies in /etc/chromium (its /etc is a tmpfs with an allowlist that
  # doesn't include it). Version/src still track the helium flake input.
  helium = pkgs.appimageTools.wrapType2 {
    inherit (upstream) pname version src;
    extraBwrapArgs = [ "--ro-bind-try /etc/chromium /etc/chromium" ];
    extraInstallCommands =
      let
        contents = pkgs.appimageTools.extract { inherit (upstream) pname version src; };
      in ''
        # The bundled .desktop already uses Exec=helium.
        install -m 444 -D ${contents}/helium.desktop -t $out/share/applications
        cp -r ${contents}/usr/share/icons $out/share
      '';
  };
in
{
  home.packages = [ helium ];

  # Default browser for links, HTML files, etc.
  xdg.mimeApps.defaultApplications = {
    "text/html"                = "helium.desktop";
    "application/xhtml+xml"    = "helium.desktop";
    "x-scheme-handler/http"    = "helium.desktop";
    "x-scheme-handler/https"   = "helium.desktop";
    "x-scheme-handler/about"   = "helium.desktop";
    "x-scheme-handler/unknown" = "helium.desktop";
  };
}
