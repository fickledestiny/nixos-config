{ pkgs, ... }:

{
  # Epson XP-2200 on the LAN (reserve 192.168.1.121 in the router's DHCP).
  services.printing = {
    enable = true;
    drivers = [ pkgs.epson-escpr ];
  };

  hardware.printers = {
    ensurePrinters = [{
      name = "XP-2200";
      description = "Epson XP-2200";
      deviceUri = "lpd://192.168.1.121/";
      model = "epson-inkjet-printer-escpr/Epson-XP-2200_Series-epson-escpr-en.ppd";
      ppdOptions.PageSize = "A4";
    }];
    ensureDefaultPrinter = "XP-2200";
  };
}
