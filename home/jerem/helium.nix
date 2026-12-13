{ pkgs, inputs, ... }:

let
  helium = inputs.helium.packages.${pkgs.stdenv.hostPlatform.system}.default;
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
