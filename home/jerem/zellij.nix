{ pkgs, ... }:

{
  programs.zellij = {
    enable = true;
    enableZshIntegration = false; # don't auto-start in every terminal
    settings = {
      theme = "catppuccin-mocha";
      default_layout = "compact";
      pane_frames = false;
      mouse_mode = true;
      copy_on_select = true;
      copy_command = "wl-copy";
      scrollback_editor = "hx";
    };
  };

  # `zellij -n dev`: a shell and claude side by side
  xdg.configFile."zellij/layouts/dev.kdl".text = ''
    layout {
      default_tab_template {
        children
        pane size=1 borderless=true { plugin location="compact-bar"; }
      }
      tab name="code" focus=true {
        pane split_direction="vertical" {
          pane size="65%"
          pane command="claude" size="35%"
        }
      }
      tab name="shell" { pane; }
    }
  '';
}
