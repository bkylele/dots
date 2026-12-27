{
  inputs,
  pkgs,
  lib,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ../../modules/nixos/surface.nix
    ../../modules/nixos/surface-ov5693-front-camera.nix
  ];

  nix = {
    settings.experimental-features = [
      "nix-command"
      "flakes"
    ];
    optimise.automatic = true;
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
  };

  system.autoUpgrade = {
    enable = true;
    flake = "../../flake.nix";
    operation = "boot";
    flags = [
        "--print-build-logs"
        "--commit-lock-file"
        "--max-jobs 1"
        "--cores 1"
    ];
    dates = "weekly";
    randomizedDelaySec = "1d";
  };

  boot.loader = {
    efi = {
      canTouchEfiVariables = true;
      efiSysMountPoint = "/boot/efi";
    };
    grub = {
      efiSupport = true;
      device = "nodev";
    };
  };

  # Sized to match RAM (16 GiB) so a full hibernation image always fits.
  swapDevices = [
    {
      device = "/swapfile";
      size = 16 * 1024; # in mebibytes
    }
  ];

  networking = {
    hostName = "buggy";
    networkmanager.enable = true;
  };
  hardware.bluetooth.enable = true;
  # /dev/uinput for the quickshell on-screen keyboard: its Ctrl/Alt/Super
  # combos go through dotool so niri keybinds see them.
  hardware.uinput.enable = true;

  i18n.defaultLocale = "en_US.UTF-8";

  environment = {
    sessionVariables = rec {
      XDG_BIN_HOME = "$HOME/.local/bin";
      PATH = [ "${XDG_BIN_HOME}" ];
      HISTFILE = "$HOME/.local/state/.bash_history";
    };
    etc."xdg/user-dirs.defaults".text = ''
      DOWNLOAD=dl
      DESKTOP=dtop
      DOCUMENTS=dox
      MUSIC=muzc
      PICTURES=pix
      VIDEOS=vidz
      TEMPLATES=dox
      PUBLICSHARE=dox
      PROJECTS=prjx
    ''; 
  };

  users.users.brian = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "networkmanager"
      "uinput"
    ];
  };

  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
    font-awesome
    nerd-fonts.jetbrains-mono
  ];

  nixpkgs.config.allowUnfree = true;

  services = {
    openssh.enable = true;
    power-profiles-daemon.enable = true;
    automatic-timezoned.enable = true;
    displayManager.gdm.enable = true;
    # GDM's greeter (mutter) reads the lid state from UPower; without it, it
    # assumes the lid is open and keeps the laptop panel as the primary display.
    upower.enable = true;
    udev.packages = [ pkgs.vial ]; # udev rule for Vial to access keyboard hidraw device
    keyd = {
      enable = true;
      keyboards.default = {
        ids = [ "*" ];
        settings.main = {
          capslock = "overload(control, esc)"; # capslock -> ctrl
        };
      };
    };
    tailscale = {
      enable = true;
      extraSetFlags = [ "--operator=brian" ];
    };
    emacs = {
      enable = true;
      defaultEditor = true;
      package = inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.emacs;
    };
  };

  programs = {
    nh.enable = true;
    nix-index-database.comma.enable = true;
    direnv.enable = true;
    git.enable = true; # I'd rather configure git declaratively
    niri = {
      enable = true;
      package = inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.niri;
    };
    firefox.enable = true;
    steam.enable = true;
    kdeconnect.enable = true;
    # The shell's light/dark toggle writes org.gnome.desktop.interface
    # color-scheme and gtk-theme through dconf; xdg-desktop-portal passes the
    # color scheme on to apps.
    dconf.enable = true;
  };

  systemd.user.services = {
    emacs.restartIfChanged = lib.mkForce true;
    quickshell = {
      wantedBy = [ "graphical-session.target" ];
      partOf = [ "graphical-session.target" ];
      enableDefaultPath = false;
      serviceConfig = {
        ExecStart = "${inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.quickshell}/bin/quickshell";
        Restart = "on-failure";
      };
    };
  };

  xdg.mime = {
    enable = true;
    defaultApplications = {
      "text/html" = "org.qutebrowser.qutebrowser.desktop";
      "application/xhtml+xml" = "org.qutebrowser.qutebrowser.desktop";
      "x-scheme-handler/http" = "org.qutebrowser.qutebrowser.desktop";
      "x-scheme-handler/https" = "org.qutebrowser.qutebrowser.desktop";
      "application/pdf" = "org.pwmt.zathura-pdf-mupdf.desktop";
    };
  };

  users.users.brian.packages = with pkgs; [
    inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.neovim
    inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.quickshell
    inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.bash
    inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.kitty
    inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.claude
    inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.codex
    bc
    htop
    btop
    ripgrep
    fd
    codex-acp
    gh

    qutebrowser
    wl-clipboard
    xournalpp
    zathura
    luciole
    # stremio-linux-shell # fix
    # losange # stremio, need to wrap
    xwayland-satellite
    adw-gtk3 # GTK 3 theme matching libadwaita, light and dark (quickshell theme sync)
    vial
    vesktop
    slack
    zoom-us
  ];

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "25.11"; # Did you read the comment?
}
