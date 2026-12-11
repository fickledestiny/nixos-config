{ ... }:

let
  # aliasName -> conventional-commit type prefix
  commitTypes = {
    build = "build";
    chore = "chore";
    ci = "ci";
    docs = "docs";
    feat = "feat";
    fix = "fix";
    perf = "perf";
    refactor = "refactor";
    rev = "revert";
    style = "style";
    test = "test";
    wip = "wip";
  };

  # `git <type> [-s scope] [-a] <message...>` -> conventional-commit message
  # e.g. `git feat -s network add wireguard` -> "feat(network): add wireguard"
  mkCommitAlias = type: ''!a() {
local _scope _attention _message
while [ $# -ne 0 ]; do
case $1 in
  -s | --scope )
    if [ -z $2 ]; then
      echo "Missing scope!"
      return 1
    fi
    _scope="$2"
    shift 2
    ;;
  -a | --attention )
    _attention="!"
    shift 1
    ;;
  * )
    _message="''${_message} $1"
    shift 1
    ;;
esac
done
git commit -m "${type}''${_scope:+(''${_scope})}''${_attention}:''${_message}"
}; a'';
in
{
  programs.git = {
    enable = true;
    settings = {
      user.name = "fickledestiny";
      user.email = "6524655+fickledestiny@users.noreply.github.com";
      init.defaultBranch = "main";
      pull.rebase = false;

      core.pager = "delta";
      interactive.diffFilter = "delta --color-only";
      delta = {
        navigate = true;
        dark = true;
      };
      merge.conflictstyle = "zdiff3";

      credential."https://github.com".helper = [ "" "!gh auth git-credential" ];
      credential."https://gist.github.com".helper = [ "" "!gh auth git-credential" ];

      alias = builtins.mapAttrs (_name: type: mkCommitAlias type) commitTypes;
    };
  };
}
