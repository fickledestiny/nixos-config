{ pkgs, ... }:

let
  hx-test = pkgs.writeShellScriptBin "hx-test" ''
    case "$1" in
      *.py) if [ -f uv.lock ]; then exec uv run pytest "$1"; else exec pytest "$1"; fi ;;
      *.rs) exec cargo test ;;
      *) echo "No test runner for '$1'"; exit 1 ;;
    esac
  '';
in
{
  # Run inside zellij panes, so they must be on the user PATH
  home.packages = [ hx-test ];
  programs.lazygit.enable = true;

  programs.helix = {
    enable = true;
    defaultEditor = true;
    extraPackages = with pkgs; [
      basedpyright
      ruff
      rust-analyzer
      terraform-ls
      yaml-language-server
      ansible-language-server
      ansible-lint
      nil # Nix
    ];
    settings = {
      theme = "catppuccin_macchiato";
      editor = {
        line-number = "relative";
        cursorline = true;
        true-color = true;
        bufferline = "multiple";
        indent-guides.render = true;
        color-modes = true;
        rulers = [ 100 ];
        end-of-line-diagnostics = "hint";
        inline-diagnostics.cursor-line = "warning";
        lsp.display-inlay-hints = true;
        cursor-shape = { normal = "block"; insert = "bar"; select = "underline"; };
        file-picker.hidden = false;
        auto-save.focus-lost = true;
      };
      # space z: zellij floating panes
      keys.normal.space.z = {
        g = ":sh zellij run -f -c -n lazygit -- lazygit";
        t = ":sh zellij run -f -n tests -- hx-test %{buffer_name}";
        # Load the files that Claude changed on disk
        r = ":reload-all";
        # Copy an @file:line reference to give to Claude
        c = ":sh printf '@%s:%s' %{buffer_name} %{cursor_line} | wl-copy";
      };
    };
    languages.language = [
      { name = "python"; language-servers = [ "basedpyright" "ruff" ]; auto-format = true; }
      { name = "rust"; auto-format = true; }
      { name = "hcl"; auto-format = true; }
      { name = "tfvars"; auto-format = true; }
      # kubectl edit files: no ansible-lint, its yamllint rules flag the kubectl list indentation
      {
        name = "kubectl-edit";
        scope = "source.yaml.kubectl";
        language-id = "yaml";
        file-types = [ { glob = "kubectl-edit-*.yaml"; } ];
        grammar = "yaml";
        comment-token = "#";
        indent = { tab-width = 2; unit = "  "; };
        language-servers = [ "yaml-language-server" ];
      }
    ];
    # kubectl edit writes $TMPDIR/kubectl-edit-<random>.yaml: validate it with the Kubernetes schema
    languages.language-server.yaml-language-server.config.yaml = {
      schemas.kubernetes = "**/kubectl-edit-*.yaml";
      # CRDs: schema from datreeio/CRDs-catalog, found with apiVersion and kind
      kubernetesCRDStore.enable = true;
    };
  };

  xdg.configFile."helix/runtime/queries/kubectl-edit/highlights.scm".text = "; inherits: yaml\n";
  xdg.configFile."helix/runtime/queries/kubectl-edit/indents.scm".text = "; inherits: yaml\n";
}
