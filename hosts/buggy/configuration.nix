{
  inputs,
  pkgs,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ./hardware-extra.nix
    ../../modules/nixos/surface-ov5693-front-camera.nix
    # ../../home/brian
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
        "--max-jobs 2"
        "--cores 2"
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

  networking.hostName = "buggy";

  services.openssh.enable = true;

  networking.networkmanager.enable = true;
  hardware.bluetooth.enable = true;

  # networking.firewall.allowedUDPPorts = [ 51820 ];

  i18n.defaultLocale = "en_US.UTF-8";

  # Automatically determine timezone based on a geolocation service
  services.automatic-timezoned.enable = true;
  # services.geoclue2.geoProviderUrl = "https://api.beacondb.net/v1/geolocate";
  # time.timeZone = "America/Denver";

  environment.sessionVariables = rec {
    XDG_BIN_HOME = "$HOME/.local/bin";
    PATH = [ "${XDG_BIN_HOME}" ];
    HISTFILE = "$HOME/.local/state/.bash_history";
  };

  users.users.brian = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "networkmanager"
    ];
  };

  fonts.packages = with pkgs; [
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
    font-awesome
    nerd-fonts.jetbrains-mono
  ];

  programs = {
    nh.enable = true;
    nix-index-database.comma.enable = true;
    direnv.enable = true;
    git.enable = true;
    firefox.enable = true;
    steam.enable = true;
    niri.enable = true;
  };

  services.displayManager.gdm.enable = true;
  # services.desktopManager.gnome.enable = true;
  # services.gnome = {
  #   core-apps.enable = false;
  #   core-developer-tools.enable = false;
  #   games.enable = false;
  #   gnome-keyring.enable = true;
  # };
  # environment.gnome.excludePackages = with pkgs; [
  #   gnome-tour
  #   gnome-user-docs
  # ];
  # programs.dconf.profiles.user.databases = [
  #   {
  #     lockAll = true; # prevents overriding
  #     settings = {
  #       "org/gnome/desktop/datetime" = {
  #         automatic-timezone = true;
  #       };
  #       "org/gnome/system/location" = {
  #         enabled = true;
  #       };
  #     };
  #   }
  # ];

  nixpkgs.config.allowUnfree = true;
  programs.kdeconnect.enable = true;

  # udev rule for Vial to access keyboard hidraw device
  services.udev.packages = [ pkgs.vial ];

  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [ "*" ];
      settings.main = {
        capslock = "overload(control, esc)"; # capslock -> ctrl
      };
    };
  };

  services.tailscale = {
    enable = true;
    extraSetFlags = [ "--operator=brian" ];
  };

  users.users.brian.packages = with pkgs; [
    bash
    kitty
    neovim-unwrapped
    emacs
    bc
    zoxide
    fzf
    htop
    ripgrep
    fd
    nodejs
    claude-code
    claude-agent-acp
    codex
    codex-acp
    # wl-clipboard # Used by the Kakoune system-clipboard mapping.
    # libnotify
    # mpv
    # The explicitly selected KDE applications.
    # kdePackages.dolphin
    # kdePackages.kate
    # kdePackages.spectacle
    quickshell
    qutebrowser
    xournalpp
    # stremio-linux-shell # fix
    # losange # stremio, need to wrap
    # catppuccin-cursors.mochaDark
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
