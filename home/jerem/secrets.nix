{ pkgs, ... }:

let
  sync-secrets = pkgs.writeShellScriptBin "sync-secrets" ''
    #!/usr/bin/env bash
    # Generic secret sync command - fetches secrets from Bitwarden and exports them

    set -euo pipefail

    # Secret provider definitions
    PROXYMOX_ITEM="proxmox"
    RUSTFS_ITEM="rustfs"
    WIREGUARD_ITEM="wireguard-home"  # password = private key, custom fields: peer_public_key, endpoint
    WIREGUARD_ENV="/var/lib/secrets/wireguard-home.env"  # read by modules/wireguard.nix
    HA_MCP_ITEM="ha-mcp"  # URI = server (http://host:port), password = secret path (private_...)

    sync_service() {
        local service="$1"
        local item=""

        case "$service" in
            proxmox) item="$PROXYMOX_ITEM" ;;
            rustfs) item="$RUSTFS_ITEM" ;;
            wireguard) item="$WIREGUARD_ITEM" ;;
            ha-mcp) item="$HA_MCP_ITEM" ;;
            *)
                echo "Error: Unknown service '$service'" >&2
                echo "Available services: proxmox rustfs wireguard ha-mcp" >&2
                return 1
                ;;
        esac

        echo "Syncing $service secrets from Bitwarden (item: $item)..."

        # Get secret from Bitwarden
        local SECRET_JSON
        SECRET_JSON=$("${pkgs.rbw}/bin/rbw" get "$item" --raw) || {
            echo "Error: Failed to retrieve '$item' from Bitwarden (run 'rbw sync' if it was added recently)" >&2
            return 1
        }

        # Execute service-specific configuration generation
        case "$service" in
            proxmox)
                # Extract values from Bitwarden JSON
                local PROXMOX_USERNAME
                PROXMOX_USERNAME=$(echo "$SECRET_JSON" | "${pkgs.jq}/bin/jq" -r '.data.username') || return 1

                local PMX_TOKEN_SECRET
                PMX_TOKEN_SECRET=$(echo "$SECRET_JSON" | "${pkgs.jq}/bin/jq" -r '.data.password') || return 1

                local PROXMOX_VE_ENDPOINT
                PROXMOX_VE_ENDPOINT=$(echo "$SECRET_JSON" | "${pkgs.jq}/bin/jq" -r '.data.uris[0].uri') || return 1

                # Process username to extract token parts
                local PROXMOX_VE_USERNAME
                PROXMOX_VE_USERNAME=$(printf '%s' "$PROXMOX_USERNAME" | sed 's/!.*//')
                local PROXMOX_VE_TOKEN_ID
                PROXMOX_VE_TOKEN_ID=$(printf '%s' "$PROXMOX_USERNAME" | sed 's/^[^!]*!//')

                # Export variables for use in the heredoc below
                export PROXMOX_VE_USERNAME="$PROXMOX_VE_USERNAME"
                export PROXMOX_VE_TOKEN_ID="$PROXMOX_VE_TOKEN_ID"
                export PMX_TOKEN_SECRET="$PMX_TOKEN_SECRET"
                export PROXMOX_VE_API_TOKEN="$PROXMOX_VE_USERNAME!$PROXMOX_VE_TOKEN_ID=$PMX_TOKEN_SECRET"
                export PROXMOX_VE_ENDPOINT="$PROXMOX_VE_ENDPOINT"

                # Process host for PMX config
                local PMX_HOST
                PMX_HOST=$(echo "$PROXMOX_VE_ENDPOINT" | "${pkgs.gnused}/bin/sed" -E 's#^https?://##; s#:[0-9]+$##')
                export PMX_HOST="$PMX_HOST"

                # Create PMX config directory and config file
                mkdir -p "$HOME/.config/pmx"
                cat > "$HOME/.config/pmx/config.yml" <<EOCFG
current-context: homelab

contexts:
  homelab:
    host: $PMX_HOST
    port: 8006
    protocol: https
    product: pve
    auth:
      type: token
      username: $PROXMOX_VE_USERNAME
      token-id: $PROXMOX_VE_TOKEN_ID
      secret: '$PMX_TOKEN_SECRET'
    tls:
      tofu: true
EOCFG
                chmod 600 "$HOME/.config/pmx/config.yml"
                ;;

            rustfs)
                # Extract values from Bitwarden JSON
                local AWS_ACCESS_KEY_ID
                AWS_ACCESS_KEY_ID=$(echo "$SECRET_JSON" | "${pkgs.jq}/bin/jq" -r '.data.username') || return 1

                local AWS_SECRET_ACCESS_KEY
                AWS_SECRET_ACCESS_KEY=$(echo "$SECRET_JSON" | "${pkgs.jq}/bin/jq" -r '.data.password') || return 1

                local AWS_ENDPOINT_URL
                AWS_ENDPOINT_URL=$(echo "$SECRET_JSON" | "${pkgs.jq}/bin/jq" -r '.data.uris[0].uri') || return 1

                local AWS_REGION
                AWS_REGION=$(echo "$SECRET_JSON" | "${pkgs.jq}/bin/jq" -r '.data.region // "us-east-1"') || return 1

                # Export variables for use in the heredoc below
                export AWS_ACCESS_KEY_ID="$AWS_ACCESS_KEY_ID"
                export AWS_SECRET_ACCESS_KEY="$AWS_SECRET_ACCESS_KEY"
                export AWS_ENDPOINT_URL="$AWS_ENDPOINT_URL"
                export AWS_REGION="$AWS_REGION"
                ;;

            ha-mcp)
                # Home Assistant MCP server URL, used by Claude Code (home/jerem/claude-code.nix)
                local HA_MCP_URL
                # URL = <uri>/<password>, e.g. http://<ha-host>:<port>/private_xxx
                HA_MCP_URL=$(echo "$SECRET_JSON" | "${pkgs.jq}/bin/jq" -r '
                    (.data.uris[0].uri // "" | rtrimstr("/")) as $base
                    | (.data.password // "" | ltrimstr("/")) as $path
                    | if $base == "" or $path == "" then empty else "\($base)/\($path)" end') || return 1
                if [ -z "$HA_MCP_URL" ]; then
                    echo "Error: '$item' needs a URI (http://host:port) and a password (secret path)" >&2
                    return 1
                fi
                export HA_MCP_URL="$HA_MCP_URL"
                ;;

            wireguard)
                local WG_PRIVATE_KEY WG_PEER_PUBLIC_KEY WG_ENDPOINT
                WG_PRIVATE_KEY=$(echo "$SECRET_JSON" | "${pkgs.jq}/bin/jq" -r '.data.password // empty') || return 1
                WG_PEER_PUBLIC_KEY=$(echo "$SECRET_JSON" | "${pkgs.jq}/bin/jq" -r '[.fields[]? | select(.name == "peer_public_key") | .value][0] // empty') || return 1
                WG_ENDPOINT=$(echo "$SECRET_JSON" | "${pkgs.jq}/bin/jq" -r '[.fields[]? | select(.name == "endpoint") | .value][0] // empty') || return 1
                if [ -z "$WG_PRIVATE_KEY" ]; then
                    echo "Error: '$item' has no password (private key)" >&2
                    return 1
                fi
                if [ -z "$WG_PEER_PUBLIC_KEY" ] || [ -z "$WG_ENDPOINT" ]; then
                    echo "Error: '$item' needs custom fields 'peer_public_key' and 'endpoint' (host:port)" >&2
                    return 1
                fi

                # System-level secret: NetworkManager-ensure-profiles (root) reads
                # it at boot, so it must live in a root-only file, not in ~.
                echo "Writing $WIREGUARD_ENV (sudo required)..."
                printf 'HOME_WG_PRIVATE_KEY=%s\nHOME_WG_PEER_PUBLIC_KEY=%s\nHOME_WG_ENDPOINT=%s\n' \
                    "$WG_PRIVATE_KEY" "$WG_PEER_PUBLIC_KEY" "$WG_ENDPOINT" \
                    | sudo sh -c "umask 077 && mkdir -p '$(dirname "$WIREGUARD_ENV")' && cat > '$WIREGUARD_ENV'" \
                    || return 1
                sudo systemctl restart NetworkManager-ensure-profiles.service || return 1

                echo "$service secrets synced successfully!"
                return 0
                ;;

            *)
                echo "Error: No handler for service '$service'" >&2
                return 1
                ;;
        esac

        # Create shell-specific export files in ~/.config/zsh
        local EXPORT_DIR="$HOME/.config/zsh"
        mkdir -p "$EXPORT_DIR"
        
        case "$service" in
            proxmox)
                cat > "$EXPORT_DIR/proxmox.zsh" <<EOF
# Auto-generated by sync-secrets - DO NOT EDIT MANUALLY
export PROXMOX_VE_USERNAME="$PROXMOX_VE_USERNAME"
export PROXMOX_VE_TOKEN_ID="$PROXMOX_VE_TOKEN_ID"
export PMX_TOKEN_SECRET="$PMX_TOKEN_SECRET"
export PROXMOX_VE_API_TOKEN="$PROXMOX_VE_USERNAME!$PROXMOX_VE_TOKEN_ID=$PMX_TOKEN_SECRET"
export PROXMOX_VE_ENDPOINT="$PROXMOX_VE_ENDPOINT"
export PMX_HOST="$PMX_HOST"
EOF
                chmod 600 "$EXPORT_DIR/proxmox.zsh"
                ;;
            rustfs)
                cat > "$EXPORT_DIR/rustfs.zsh" <<EOF
# Auto-generated by sync-secrets - DO NOT EDIT MANUALLY
export AWS_ACCESS_KEY_ID="$AWS_ACCESS_KEY_ID"
export AWS_SECRET_ACCESS_KEY="$AWS_SECRET_ACCESS_KEY"
export AWS_ENDPOINT_URL="$AWS_ENDPOINT_URL"
export AWS_REGION="$AWS_REGION"
EOF
                chmod 600 "$EXPORT_DIR/rustfs.zsh"
                ;;
            ha-mcp)
                cat > "$EXPORT_DIR/ha-mcp.zsh" <<EOF
# Auto-generated by sync-secrets - DO NOT EDIT MANUALLY
export HA_MCP_URL="$HA_MCP_URL"
EOF
                chmod 600 "$EXPORT_DIR/ha-mcp.zsh"
                ;;
        esac

        echo "$service secrets synced successfully!"
        echo "Shell export files created in $EXPORT_DIR/"
    }

    # Main entry point
    if [ $# -eq 0 ]; then
        # If no arguments provided, sync all services
        echo "No services specified, syncing all services..."
        sync_service "proxmox" || true
        sync_service "rustfs" || true
        sync_service "wireguard" || true
        sync_service "ha-mcp" || true
    else
        # Sync specified services
        for service in "$@"; do
            sync_service "$service" || exit 1
        done
    fi
  '';
in
{
  home.packages = [
    sync-secrets
  ];
}
