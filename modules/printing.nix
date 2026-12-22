{ pkgs, ... }:

let
  host = "EPSON3946DE.home";
  epsonscan2 = pkgs.epsonscan2.override {
    withNonFreePlugins = true;
    withGui = false;
  };
in
{
  services.printing = {
    enable = true;
    drivers = [ pkgs.epson-escpr ];
  };

  hardware.printers = {
    ensurePrinters = [{
      name = "XP-2200";
      description = "Epson XP-2200";
      deviceUri = "lpd://${host}/";
      model = "epson-inkjet-printer-escpr/Epson-XP-2200_Series-epson-escpr-en.ppd";
      ppdOptions.PageSize = "A4";
    }];
    ensureDefaultPrinter = "XP-2200";
  };

  hardware.sane = {
    enable = true;
    extraBackends = [ epsonscan2 ];
  };

  environment.systemPackages = [ pkgs.simple-scan ];

  home-manager.users.jerem.home.file.".epsonscan2/Network/epsonscan2.conf".text = ''
    [Network]
    ${host}
  '';
}
