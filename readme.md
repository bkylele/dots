# dotfiles

## Installation

```bash
git clone https://github.com/bkylele/dots ~/dots && \
    cd ~/dots && \
    sudo nixos-rebuild switch --flake .#buggy
# or directly from github
sudo nixos-rebuild switch --flake github:bkylele/dots#buggy
```

Auto update is on, but to rebuild after installation, use `nh`.
```bash
nh os switch github:bkylele/dots#buggy
```

Everything is wrapped. To run individual software, use:
```bash
nix run github:bkylele/dots#emacs
```

## Buggy

On surface devices, thermal throttling is bugged out by default, and
#buggy needs to build the linux kernel. Specify maximum jobs and cores
used for the build:

```nix
nixos-rebuild switch --flake github:bkylele/dots#buggy --max-jobs 2 --cores 2
```
