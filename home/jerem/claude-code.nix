{ pkgs, ... }:

let
  # nixpkgs' ccusage fails to build: zstd-sys cannot find libzstd with pkg-config.
  ccusage = pkgs.ccusage.overrideAttrs (old: {
    nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ pkgs.pkg-config ];
    buildInputs = (old.buildInputs or [ ]) ++ [ pkgs.zstd ];
  });
in
{
  # ccusage: token usage reports (also used by the waybar "custom/claude" module)
  home.packages = [ ccusage ];

  # Claude Code CLI, logged in with the Claude Pro subscription.
  programs.claude-code = {
    enable = true;

    # Home Manager installs these as the "hm" plugin: tools are named
    # mcp__plugin_hm_<server>__<tool>.
    mcpServers = {
      context7 = { type = "http"; url = "https://mcp.context7.com/mcp"; };

      # Read-only GitHub MCP, authenticated with the gh CLI (`gh auth login` once).
      github = {
        type = "http";
        url = "https://api.githubcopilot.com/mcp/readonly";
        headersHelper = ''printf '{"Authorization": "Bearer %s"}' "$(gh auth token)"'';
      };

      # Home Assistant (ha-mcp). The URL contains a secret path, so it is not
      # in this (public) repo. `sync-secrets ha-mcp` (alias sync-secrets-ha)
      # fetches it from the Bitwarden item "ha-mcp" into ~/.config/zsh/ha-mcp.zsh,
      # which zsh sources at startup.
      home-assistant = { type = "http"; url = "\${HA_MCP_URL}"; };
    };

    context = ''
      # Personal conventions

      - This machine runs NixOS. Do not install software imperatively: add it to
        the config in /etc/nixos, or use `nix shell nixpkgs#<pkg>` for one-off use.
      - Ask before any destructive or state-changing action (deleting files or
        resources, pushing, changing Home Assistant devices or automations).
      - Use conventional commits; never commit secrets.
    '';

    settings = {
      theme = "dark";
    };
  };
}
