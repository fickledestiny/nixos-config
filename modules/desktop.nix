{ config, pkgs, lib, inputs, ... }:

{
  # Keyboard layout (X11/Wayland apps that read it)
  services.xserver.xkb = {
    layout = "fr";
    variant = "azerty";
  };

  # Display manager: Ly (TUI)
  services.displayManager.ly = {
    enable = true;
    settings = {
      animation = "colormix";
      bigclock = "en";
      bigclock_seconds = true;
      clock = "%H:%M  %d/%m/%Y";
    };
  };

  # Niri compositor (via niri-flake)
  programs.niri.enable = true;
  programs.niri.package = pkgs.niri;

  # XDG portals for Wayland apps (screenshots, file pickers, ...)
  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-gtk
      xdg-desktop-portal-gnome
    ];
    # Use the gtk portal for file dialogs. Keep the other niri defaults.
    config.niri = {
      default = [ "gnome" "gtk" ];
      "org.freedesktop.impl.portal.Access" = "gtk";
      "org.freedesktop.impl.portal.Notification" = "gtk";
      "org.freedesktop.impl.portal.Secret" = "gnome-keyring";
      "org.freedesktop.impl.portal.FileChooser" = "gtk";
    };
  };

  # Sound (PipeWire)
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
    jack.enable = true;
  };

  # Fonts
  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-color-emoji
    noto-fonts-cjk-sans
    dejavu_fonts
    liberation_ttf
    jetbrains-mono
    nerd-fonts.jetbrains-mono
    nerd-fonts.symbols-only
  ];

  # Dark theme system-wide (GTK)
  environment.sessionVariables = {
    GTK_THEME = "Adwaita-dark";
    QT_QPA_PLATFORMTHEME = "gtk3";
  };

  services.gvfs.enable = true;

  # Bluetooth (Intel AX/AC adapter) + Blueman GUI/tray applet
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    # Experimental features expose headset battery level to UPower/desktop
    settings.General.Experimental = true;
  };
  services.blueman.enable = true;

  # System packages required by the desktop session
  environment.systemPackages = with pkgs; [
    wofi
    swaylock-effects
    swayidle
    wlopm
    grim
    slurp
    wl-clipboard
    brightnessctl
    pamixer
    pavucontrol
    wiremix
    playerctl
    networkmanagerapplet
    adwaita-icon-theme
    gnome-themes-extra
  ];
}
