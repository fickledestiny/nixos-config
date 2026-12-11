{ pkgs, config, osConfig, ... }:

{
  programs.zsh = {
    enable = true;
    autocd = true;
    dotDir = "${config.xdg.configHome}/zsh";

    history = {
      size = 50000;
      save = 50000;
      ignoreDups = true;
      ignoreSpace = true;
      share = true;
    };

    shellAliases = {
      ls = "ls --color=auto";
      ll = "ls -lah";
      la = "ls -A";
      grep = "grep --color=auto";
      diff = "diff --color=auto";
      ip = "ip --color=auto";
      cat = "bat --style=plain --paging=never";
      tree = "eza --tree";
      top = "btop";
      cp = "cp -iv";
      mv = "mv -iv";
      rm = "rm -iv";
      mkdir = "mkdir -pv";
      df = "df -h";
      du = "du -sh";
      rebuild = "sudo nixos-rebuild switch --flake /etc/nixos#${osConfig.networking.hostName}";

      # Secrets management
      sync-secrets-proxmox = "sync-secrets proxmox";
      sync-secrets-rustfs = "sync-secrets rustfs";
      sync-secrets-ha = "sync-secrets ha-mcp";
      proxmox-env = "load-proxmox-env";
      rustfs-env = "load-rustfs-env";

      # Kubernetes
      k = "kubectl";
      kctx = "kubie ctx";
      kns = "kubie ns";
      kd = "kubectl describe";
      kdn = "kubectl describe node";
      kdp = "kubectl describe pod";
      kgp = "kubectl get pods -o wide | grep";
      ko = ''kubectl get pods -A -o wide | grep -Evi "running|completed"'';
      ks = "kubectl --namespace kube-system";
      kgaa = "kubectl api-resources --verbs=list --namespaced -o name | xargs -n 1 kubectl get --show-kind --ignore-not-found";
    };

    oh-my-zsh = {
      enable = true;
      theme = ""; # disabled in favour of starship prompt
      plugins = [
        "git"
        "sudo"           # press ESC twice to prefix last cmd with sudo
        "podman"
        "systemd"
        "extract"        # `x archive.tar.gz` extracts anything
        "z"              # jump to frecent directories
        "copypath"       # copy current path to clipboard
        "copyfile"       # copy file contents to clipboard
        "dirhistory"     # Alt+Left/Right to navigate dir history
        "colorize"       # syntax-highlight cat output
        "command-not-found"
      ];
    };

    plugins = [
      {
        name = "zsh-autosuggestions";
        src = pkgs.zsh-autosuggestions;
        file = "share/zsh-autosuggestions/zsh-autosuggestions.zsh";
      }
      {
        name = "zsh-syntax-highlighting";
        src = pkgs.zsh-syntax-highlighting;
        file = "share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh";
      }
      {
        name = "zsh-history-substring-search";
        src = pkgs.zsh-history-substring-search;
        file = "share/zsh-history-substring-search/zsh-history-substring-search.zsh";
      }
      {
        name = "zsh-you-should-use";
        src = pkgs.zsh-you-should-use;
        file = "share/zsh/plugins/you-should-use/you-should-use.plugin.zsh";
      }
      {
        name = "zsh-nix-shell";
        src = pkgs.zsh-nix-shell;
        file = "share/zsh-nix-shell/nix-shell.plugin.zsh";
      }
    ];

    initContent = ''
      # History substring search: bind Up/Down arrows
      bindkey '^[[A' history-substring-search-up
      bindkey '^[[B' history-substring-search-down

      # Better completion
      zstyle ':completion:*' menu select
      zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'

      # Autosuggestion accept with Right arrow or End
      bindkey '^ ' autosuggest-accept

      if [[ -d "$HOME/.config/zsh" ]]; then
        for file in "$HOME/.config/zsh/"*.zsh(N); do
          [[ -f "$file" ]] && source "$file"
        done
      fi

      # Show system info on terminal start
      fastfetch
    '';
  };

  # Starship: cross-shell prompt (replaces oh-my-zsh themes)
  programs.starship = {
    enable = true;
    settings = {
      format = "$username$hostname$directory$git_branch$git_status$nix_shell$cmd_duration$line_break$character";
      character = {
        success_symbol = "[❯](bold green)";
        error_symbol = "[❯](bold red)";
      };
      directory = {
        truncation_length = 4;
        style = "bold blue";
      };
      git_branch = {
        style = "bold purple";
        symbol = " ";
      };
      git_status = {
        style = "bold red";
      };
      nix_shell = {
        symbol = " ";
        style = "bold cyan";
        format = "[$symbol$state]($style) ";
      };
      cmd_duration = {
        min_time = 2000;
        style = "bold yellow";
        format = "[ $duration]($style) ";
      };
    };
  };

  # fzf integration
  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
    defaultOptions = [ "--height 40%" "--border" "--color=dark" ];
  };

  # direnv: auto-load .envrc / `use flake` per project
  programs.direnv = {
    enable = true;
    enableZshIntegration = true;
    nix-direnv.enable = true;
  };

  # zoxide (smarter cd, works alongside oh-my-zsh z)
  programs.zoxide = {
    enable = true;
    enableZshIntegration = true;
  };
}
