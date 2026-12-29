# Sandbox pieces shared by the agent wrappers (claude, codex).
#
# Agents get no tools except nix, bash and env, and use nix for everything else.
# Their store is ~/.local/share/agents-nix, independent of the host store.
{
  lib,
  cacert,
  closureInfo,
  pkgsStatic,
  writeText,
  nixpkgs,
}:
let
  # Pin `nixpkgs#...` to this flake's nixpkgs
  registry = writeText "agents-nix-registry.json" (
    builtins.toJSON {
      version = 2;
      flakes = [
        {
          from = {
            type = "indirect";
            id = "nixpkgs";
          };
          to = {
            type = "github";
            owner = "NixOS";
            repo = "nixpkgs";
            inherit (nixpkgs) rev;
          };
        }
      ];
    }
  );

  # Bash imports this from the environment as a function. It points agents at
  # the skill when a tool is missing, in case they did not read it first.
  notFoundHandle = ''() { echo "$1: command not found. Only bash, nix and env are installed; see the nix-tools skill. Try the project first (nix develop -c ...), then: nix shell nixpkgs#{coreutils,git} -c bash -c '...'" >&2; return 127; }'';
in
{
  skills = ./skills;

  # Shell snippet that adds to $bwrap_args and sets $nix_root.
  # `agent` is the package to run; only its own closure is visible in /nix/store.
  bwrapArgs = agent: ''
    nix_root="$HOME/.local/share/agents-nix"
    mkdir -p "$nix_root/cache"

    # shellcheck disable=SC2016
    # nix shell/develop mount the agents' store over /nix/store, so whatever
    # must keep working in there is static and lives outside of it.
    bwrap_args+=(
    --ro-bind ${pkgsStatic.nix}/bin/nix /bin/nix
    --ro-bind ${pkgsStatic.bash}/bin/bash /bin/bash
    --symlink bash /bin/sh
    --ro-bind ${pkgsStatic.busybox}/bin/busybox /usr/bin/env
    --ro-bind ${cacert}/etc/ssl/certs/ca-bundle.crt /etc/ssl/certs/ca-bundle.crt
    --ro-bind ${registry} /etc/nix/registry.json
    --bind "$nix_root" "$nix_root"
    --setenv PATH /usr/bin:/bin
    --setenv SHELL /bin/bash
    --setenv BASH_FUNC_command_not_found_handle%% ${lib.escapeShellArg notFoundHandle}
    --setenv NIX_REMOTE "local?root=$nix_root"
    --setenv NIX_CACHE_HOME "$nix_root/cache"
    --setenv NIX_CONFIG "experimental-features = nix-command flakes"
    --setenv SSL_CERT_FILE /etc/ssl/certs/ca-bundle.crt
    )

    # What the agent binary itself links against
    while IFS= read -r p; do
        bwrap_args+=(--ro-bind "$p" "$p")
    done < ${closureInfo { rootPaths = [ agent ]; }}/store-paths
  '';
}
