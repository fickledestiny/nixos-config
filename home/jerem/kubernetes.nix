{ pkgs, ... }:

{
  home.sessionPath = [ "$HOME/.krew/bin" ];

  home.packages = with pkgs; [
    kubectl
    kubernetes-helm
    k9s
    argocd
    stern
    kubie
    krew
    cilium-cli
    tilt

    kube-capacity
    kubectl-neat
    kubectl-tree
    kubectl-view-secret
    kubectl-cnpg
    kubectl-df-pv
    kubectl-rook-ceph
  ];

  # kubie: `kctx` / `kns` aliases in zsh.nix
  home.file.".kube/kubie.yaml".source = ../../assets/kube/kubie.yaml;
}
