{
  lib,
  writeShellApplication,
  symlinkJoin,
  buildEnv,
  closureInfo,
  cacert,
  claude-code,
  bubblewrap,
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
  nix,
}:
let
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

  toolsClosure = closureInfo {
    rootPaths = [
      toolsEnv
      claude-code
      cacert
    ];
  };
in
symlinkJoin {
  name = "claude";
  paths = [
    (writeShellApplication {
      name = "claude";
      runtimeInputs = [
        git
        coreutils
        gnused
      ];
      meta.mainProgram = "claude";
      text = ''
        cwd=$(pwd -P)
        root=$cwd

        # Use root of git repo
        if top=$(git rev-parse --show-toplevel 2>/dev/null); then
            root=$(cd "$top" && pwd -P)
        fi

        # Don't sandbox in HOME or root
        if [ "$root" = "$HOME" ] || [ "$root" = / ]; then
            echo "claude: refusing to cage $root read-write; cd into a project first" >&2
            exit 1
        fi

        bwrap_args=(
        --clearenv
        --unshare-pid
        --die-with-parent
        --dev /dev
        --proc /proc
        --tmpfs /tmp
        --symlink ${bashInteractive}/bin/bash /bin/sh
        --symlink ${coreutils}/bin/env /usr/bin/env
        --ro-bind-try /etc/passwd /etc/passwd
        --ro-bind-try /etc/hosts /etc/hosts
        --ro-bind-try /etc/resolv.conf /etc/resolv.conf
        --ro-bind-try /nix /nix
        --bind "$root" "$root"
        --chdir "$cwd"
        )

        # No littering in HOME
        config_dir="$HOME/.local/share/claude"
        mkdir -p "$config_dir"
        bwrap_args+=(--bind "$config_dir" "$config_dir")

        # Tools
        while IFS= read -r p; do
            bwrap_args+=(--ro-bind-try "$p" "$p")
        done < ${toolsClosure}/store-paths

        # Read-only git identity
        for f in "$HOME/.gitconfig" "$HOME/.config/git"; do
            if [ -e "$f" ]; then
                bwrap_args+=(--ro-bind-try "$f" "$f")
            fi
        done

        # Extra writable paths: CLAUDE_SANDBOX_RW=/path/a:/path/b
        IFS=: read -ra extra <<< "''${CLAUDE_SANDBOX_RW:-}"
        for d in "''${extra[@]}"; do
            if [ -n "$d" ]; then
                bwrap_args+=(--bind-try "$d" "$d")
            fi
        done

        # The host environment is cleared; pass through only an allowlist.
        # while IFS= read -r name; do
        while IFS='=' read -r -d "" name _; do
        case $name in
            TERM|COLORTERM|LANG|LANGUAGE|LC_*|TZ|NO_COLOR|FORCE_COLOR|ANTHROPIC_*|CLAUDE_CODE_*|HTTP_PROXY|HTTPS_PROXY|NO_PROXY|http_proxy|https_proxy|no_proxy)
            bwrap_args+=(--setenv "$name" "''${!name}")
            ;;
        esac
        done < <(env -0)

        bwrap_args+=(
        --setenv HOME "$HOME"
        --setenv PATH ${toolsEnv}/bin
        --setenv SHELL ${bashInteractive}/bin/bash
        --setenv NIX_REMOTE daemon
        --setenv NIX_CONFIG "experimental-features = nix-command flakes"
        --setenv PATH ${nix}/bin:${toolsEnv}/bin
        --setenv USER "$(id -un)"
        --setenv CLAUDE_CONFIG_DIR "$config_dir"
        --setenv DISABLE_AUTOUPDATER 1
        --setenv SSL_CERT_FILE ${cacert}/etc/ssl/certs/ca-bundle.crt
        --setenv NODE_EXTRA_CA_CERTS ${cacert}/etc/ssl/certs/ca-bundle.crt
        )

        exec ${bubblewrap}/bin/bwrap "''${bwrap_args[@]}" ${lib.getExe claude-code} "$@"
      '';
    })
    claude-code
  ];
}
