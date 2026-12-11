{ pkgs, lib, ... }:

let
  herdr-split = pkgs.writeShellApplication {
    name = "herdr-split";
    runtimeInputs = with pkgs; [ jq herdr ];
    text = ''
      pane=''${1:-$HERDR_PANE_ID}
      dir=''${2:-$(jq -r .workspace_cwd <<<"$HERDR_PLUGIN_CONTEXT_JSON")}
      claude=claude
      if [[ ''${HERDR_PLUGIN_EVENT:-} == worktree.opened ]]; then
        [[ $(jq -r .data.already_open <<<"$HERDR_PLUGIN_EVENT_JSON") == false ]] || exit 0
        claude="claude --continue || claude"
      fi
      info=$(herdr pane get "$pane")
      herdr tab rename "$(jq -r .result.pane.tab_id <<<"$info")" code >/dev/null
      split=$(herdr pane split "$pane" --direction right --ratio 0.65 --cwd "$dir" --no-focus)
      herdr pane run "$(jq -r .result.pane.pane_id <<<"$split")" "$claude" >/dev/null
      herdr tab create --workspace "$(jq -r .result.pane.workspace_id <<<"$info")" \
        --cwd "$dir" --label shell --no-focus >/dev/null
    '';
  };

  herdr-open = pkgs.writeShellApplication {
    name = "herdr-open";
    runtimeInputs = with pkgs; [ fd fzf jq herdr herdr-split ];
    text = ''
      dir=$({ echo /etc/nixos; fd -H -I --prune '^\.git$' ~/projects --format '{//}' | sort; } | fzf) || exit 0
      label=$(basename "$dir")
      id=$(herdr workspace list | jq -r --arg l "$label" 'first(.result.workspaces[] | select(.label == $l) | .workspace_id) // empty')
      if [[ -n $id ]]; then
        herdr workspace focus "$id" >/dev/null
        exit 0
      fi
      ws=$(herdr workspace create --cwd "$dir" --label "$label" --focus)
      herdr-split "$(jq -r .result.root_pane.pane_id <<<"$ws")" "$dir"
    '';
  };

  worktree-tabs-plugin = pkgs.writeTextDir "herdr-plugin.toml" ''
    id = "jerem.worktree-tabs"
    name = "Worktree tabs"
    version = "0.1.0"
    min_herdr_version = "0.9.0"
    platforms = ["linux"]

    [[events]]
    on = "worktree.created"
    command = ["${herdr-split}/bin/herdr-split"]

    [[events]]
    on = "worktree.opened"
    command = ["${herdr-split}/bin/herdr-split"]
  '';
in
{
  programs.herdr = {
    enable = true;
    settings = {
      onboarding = false;
      terminal.default_shell = "zsh";
      terminal.new_cwd = "~/projects";
      theme.name = "catppuccin";
      keys.prefix = "ctrl+b";
      keys.command = [{
        key = "prefix+shift+o";
        type = "popup";
        command = "${herdr-open}/bin/herdr-open";
        width = "60%";
        height = "60%";
      }];
      worktrees.directory = "~/projects/worktrees";
      ui.toast.delivery = "system"; # notify-send, shown by mako
    };
  };

  programs.zsh.shellAliases.h = "herdr";

  home.activation.herdrWorktreeTabsPlugin = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${pkgs.herdr}/bin/herdr plugin unlink jerem.worktree-tabs >/dev/null 2>&1 || true
    run ${pkgs.herdr}/bin/herdr plugin link ${worktree-tabs-plugin} >/dev/null
  '';

  home.file.".claude/hooks/herdr-agent-state.sh".source =
    "${pkgs.herdr.src}/src/integration/assets/claude/herdr-agent-state.sh";

  programs.claude-code.settings.hooks.SessionStart = [{
    matcher = "^(startup|resume|clear|compact|fork)$";
    hooks = [{
      type = "command";
      command = "PATH=${pkgs.python3}/bin:$PATH bash $HOME/.claude/hooks/herdr-agent-state.sh session";
      timeout = 10;
    }];
  }];
}
