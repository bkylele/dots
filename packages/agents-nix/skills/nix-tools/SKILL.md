---
name: nix-tools
description: How to get any command-line tool in this sandbox. Read this BEFORE running your first shell command. Only bash, nix and env are installed, so ls, cat, grep, sed, git, rg, curl, python, make etc. all fail with "command not found" until you run them through `nix develop` (if the project has a flake.nix dev shell, try it first) or `nix shell`.
---

# Getting tools with nix

This sandbox has no coreutils, git or anything else on PATH. It has `bash`,
`nix` and `/usr/bin/env`. Everything else comes from nixpkgs, on demand.

## Use the project's own tools first

If the project has a `flake.nix` with a dev shell, try the tools it provides
before reaching for nixpkgs. They are the versions the project expects:

```bash
nix develop -c bash -c 'command -v cargo rg; cargo test'
```

Only for tools the dev shell lacks, fall back to `nix shell nixpkgs#...`, nested
inside the dev shell if you need both:

```bash
nix develop -c bash -c 'make && nix shell nixpkgs#ripgrep -c rg TODO src'
```

If nix complains that `git` is missing, run it as
`nix shell nixpkgs#git -c nix develop ...`.

## Tools from nixpkgs

Name the packages you need and wrap the whole command, pipes included:

```bash
nix shell nixpkgs#{coreutils,gnugrep,git} -c bash -c 'git log --oneline | head -5 | grep fix'
```

- Each shell command starts from the bare environment, so wrap every one.
- Do related work in one `nix shell` rather than one per tool.
- Pass `--quiet` (`nix shell --quiet nixpkgs#...`) to hide the list of downloads,
  which can be long enough to get your real output truncated.
- For scripts with awkward quoting, use a heredoc:

```bash
nix shell nixpkgs#{coreutils,gnused,jq} -c bash <<'EOF'
jq -r .name package.json | sed 's/^/name: /'
EOF
```

- A single program: `nix run nixpkgs#hello -- --greeting hi`
- Bash builtins need no wrapping: `echo`, `printf`, `read`, `test`, `cd`,
  `pwd`, globs (`echo *`), and `$(<file)` to read a file.

The first use of a package downloads it; after that it is cached.

## Tools that behave differently than you expect

**Commands that read stdin swallow heredoc scripts.** In `bash <<'EOF'`, stdin
is the script itself. A command that reads stdin eats the remaining lines, which
then silently never run. Under `bash -c` the same command can hang instead.

- `rg`: always give it a path, `rg TODO .`. Without one it searches the current
  directory only if stdin is not a pipe or file; otherwise it searches stdin.
- `grep`, `sed`, `cat`, `wc`, `jq`, `xargs`, `python3` and `node` read stdin
  when given no file (or, for the last two, no script or `-c`/`-e`).
- For anything else that might read it, such as `ssh`, add `</dev/null`.

**`rg` and `fd` skip hidden and gitignored files**, so they miss `.github/`. Add
`--hidden -g '!.git'` to `rg`, or `-H -E .git` to `fd`. To include ignored files
too, add `--no-ignore`. `grep -r` and `find` skip nothing.

**`git` cannot reach SSH remotes.** `~/.ssh` is not in the sandbox, so fetch,
pull and push fail on `git@...` remotes, even with `nixpkgs#openssh`. Public
repos can be read over `https://`. `gh` is not logged in either. Ask the user to
push. Local git works, but pass `-m` to `git commit`, as there is no usable editor.

**`tar` needs the compressor as well**: add `gzip`, `xz`, `bzip2` or `zstd`.

**`python3` has no pip or third-party packages**, and listing
`python3Packages.foo` in `nix shell` does not make it importable. Use:

```bash
nix shell --impure --expr 'with import (builtins.getFlake "nixpkgs") {}; python3.withPackages (p: [ p.requests ])' -c python3 script.py
```

**`gcc` does not find libraries added with `nix shell`.** Use a dev shell, which
sets the include and link paths (and already has `gcc` and `make`):

```bash
nix develop --impure --expr 'with import (builtins.getFlake "nixpkgs") {}; mkShell { packages = [ zlib ]; }' -c gcc main.c -lz
```

**Prebuilt, dynamically linked binaries do not run**, such as those from pip, npm
or a release download. They fail with "required file not found", because there is
no `/lib64` loader. Get the tool
from nixpkgs instead.

**`ps` sees only this sandbox**, not the user's other processes or services.
`timeout` is in `coreutils`, so it is missing outside `nix shell` too.

## Package names

| Commands | Package |
|---|---|
| ls cat cp mv rm mkdir head tail sort wc tr date | `coreutils` |
| grep / sed / awk | `gnugrep` / `gnused` / `gawk` |
| find xargs | `findutils` |
| diff cmp / patch | `diffutils` / `gnupatch` |
| rg / fd | `ripgrep` / `fd` |
| tar / gzip / unzip | `gnutar` / `gzip` / `unzip` |
| xz / bzip2 / zstd | `xz` / `bzip2` / `zstd` |
| ssh | `openssh` |
| ps top | `procps` |
| git curl jq make gcc | `git` `curl` `jq` `gnumake` `gcc` |
| python / node | `python3` / `nodejs` |

Otherwise try the command's own name, then `nix search nixpkgs '^name'` (slow
the first time). `nixpkgs` is pinned, so versions are stable.

## Nesting

`nix` works inside `nix shell` and `nix develop`, so if a tool is missing there,
call `nix shell` again.

## Limits

- Store paths exist only inside `nix shell`, `nix develop` and `nix run`. After
  `nix build`, run the result with `nix shell ./result -c prog`, not
  `./result/bin/prog`.
- Never run `nix store gc` or `nix-collect-garbage`. The store is shared with
  other agent sessions that you cannot see, and it would delete what they are
  using.
- If nix fails with "Read-only file system" or cannot reach the network, your
  own command sandbox is blocking it. Say so and ask the user; don't work
  around it.
