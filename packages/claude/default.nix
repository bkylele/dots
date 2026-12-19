{
  lib,
  writeShellApplication,
  buildEnv,
  closureInfo,
  claude-code,
  nix-bubblewrap,
  bashInteractive,
  coreutils,
  findutils,
  gnugrep,
  gnused,
  gawk,
  gnutar,
  gzip,
  diffutils,
  patch,
  less,
  which,
  git,
  ripgrep,
  fd,
  curl,
  jq,
}:
let
  # Tools visible inside the cage. Only these (plus claude-code's own closure,
  # which nix-bwrap binds) exist in the sandbox's /nix/store.
  tools = [
    bashInteractive
    coreutils
    findutils
    gnugrep
    gnused
    gawk
    gnutar
    gzip
    diffutils
    patch
    less
    which
    git
    ripgrep
    fd
    curl
    jq
  ];

  toolsEnv = buildEnv {
    name = "claude-sandbox-tools";
    paths = tools;
  };

  # store-paths: newline separated closure of toolsEnv, bound read-only.
  toolsClosure = closureInfo { rootPaths = [ toolsEnv ]; };
in
writeShellApplication {
  name = "claude";
  runtimeInputs = [
    git
    coreutils
    gnused
  ];
  meta.mainProgram = "claude";
  text = ''
    # nix-bwrap needs nix-store (and nixos-version) from the host system.
    export PATH="$PATH:/run/current-system/sw/bin"

    # nix-bwrap splits -bwrap-options as a Tcl list, so quote each element.
    tcl_quote() {
      if [ -z "$1" ]; then
        printf '{}'
      else
        printf '%s' "$1" | sed 's/[][{}\\ $";]/\\&/g'
      fi
    }

    cwd=$(pwd -P)
    root=$cwd
    if top=$(git rev-parse --show-toplevel 2>/dev/null); then
      root=$(cd "$top" && pwd -P)
    fi
    if [ "$root" = "$HOME" ] || [ "$root" = / ]; then
      echo "claude: refusing to cage $root read-write; cd into a project first" >&2
      exit 1
    fi

    # Config lives in ~/.claude only: a single bind-mounted ~/.claude.json
    # can't be atomically replaced, so use CLAUDE_CONFIG_DIR and seed it once.
    mkdir -p "$HOME/.claude"
    if [ ! -e "$HOME/.claude/.claude.json" ] && [ -f "$HOME/.claude.json" ]; then
      cp "$HOME/.claude.json" "$HOME/.claude/.claude.json"
    fi

    bwrap_args=(
      --die-with-parent
      --dev /dev
      --proc /proc
      --tmpfs /tmp
      --symlink ${bashInteractive}/bin/bash /bin/sh
      --symlink ${coreutils}/bin/env /usr/bin/env
      --ro-bind-try /etc/passwd /etc/passwd
      --ro-bind-try /etc/hosts /etc/hosts
      --bind "$root" "$root"
      --bind "$HOME/.claude" "$HOME/.claude"
      --chdir "$cwd"
    )

    while IFS= read -r p; do
      bwrap_args+=(--ro-bind "$p" "$p")
    done < ${toolsClosure}/store-paths

    # Read-only git identity, no credentials.
    for f in "$HOME/.gitconfig" "$HOME/.config/git"; do
      if [ -e "$f" ]; then
        bwrap_args+=(--ro-bind "$f" "$f")
      fi
    done

    # Extra writable paths: CLAUDE_SANDBOX_RW=/path/a:/path/b
    IFS=: read -ra extra <<< "''${CLAUDE_SANDBOX_RW:-}"
    for d in "''${extra[@]}"; do
      if [ -n "$d" ]; then
        bwrap_args+=(--bind "$d" "$d")
      fi
    done

    # The host environment is cleared; pass through only an allowlist.
    while IFS= read -r name; do
      case $name in
        TERM|COLORTERM|LANG|LANGUAGE|LC_*|TZ|NO_COLOR|FORCE_COLOR|ANTHROPIC_*|CLAUDE_CODE_*|HTTP_PROXY|HTTPS_PROXY|NO_PROXY|http_proxy|https_proxy|no_proxy)
          bwrap_args+=(--setenv "$name" "''${!name}")
          ;;
      esac
    done < <(compgen -e)

    bwrap_args+=(
      --setenv PATH ${toolsEnv}/bin
      --setenv SHELL ${bashInteractive}/bin/bash
      --setenv USER "$(id -un)"
      --setenv CLAUDE_CONFIG_DIR "$HOME/.claude"
      --setenv DISABLE_AUTOUPDATER 1
      --setenv SSL_CERT_FILE /etc/ssl/certs/ca-bundle.crt
      --setenv NODE_EXTRA_CA_CERTS /etc/ssl/certs/ca-bundle.crt
    )

    opts=""
    for a in "''${bwrap_args[@]}"; do
      opts+="$(tcl_quote "$a") "
    done

    exec ${nix-bubblewrap}/bin/nix-bwrap -net -bwrap-options "$opts" \
      ${lib.getExe claude-code} "$@"
  '';
}
