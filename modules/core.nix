{ config, lib, pkgs, ... }:

{
  # ---- Boot ----
  boot.loader.systemd-boot = {
    enable = true;
    configurationLimit = 15; # keep the boot menu (and /boot) from filling up
    editor = false;          # no kernel-cmdline editing from the boot menu
  };
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.timeout = lib.mkDefault 3; # hold Space at power-on for the menu

  hardware.enableRedistributableFirmware = true;

  # ---- Nix ----
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    auto-optimise-store = true;     # hard-link identical files in the store
    trusted-users = [ "root" "@wheel" ];
    download-buffer-size = 268435456; # 256 MiB, avoids "download buffer is full"
    warn-dirty = false;
  };
  nixpkgs.config.allowUnfree = true;

  # nh: nicer rebuilds (build diff, progress) and generation cleanup.
  # Replaces nix.gc — keeps the newest 5 generations and anything < 14 days.
  programs.nh = {
    enable = true;
    flake = "/home/fedal/nixos-config";
    clean = {
      enable = true;
      dates = "weekly";
      extraArgs = "--keep 5 --keep-since 14d";
    };
  };

  # ---- Networking ----
  networking.networkmanager = {
    enable = true;
    wifi.powersave = false; # prevents random drops and failed reconnects after suspend
  };
  # LocalSend
  networking.firewall = {
    allowedTCPPorts = [ 53317 ];
    allowedUDPPorts = [ 53317 ];
  };

  # Mullvad VPN (GUI). Requires systemd-resolved.
  services.mullvad-vpn = {
    enable = true;
    gui.enable = true;
  };
  services.resolved.enable = true;

  # ---- Locale / time ----
  time.timeZone = "America/Los_Angeles";
  i18n.defaultLocale = "en_US.UTF-8";

  # ---- Audio: PipeWire ----
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # ---- Bluetooth ----
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    settings.General.Experimental = true; # exposes headset battery levels
  };

  # ---- User ----
  # fedal is the only login account. users.mutableUsers stays at its default
  # so the password set with `passwd` survives rebuilds.
  users.users.fedal = {
    isNormalUser = true;
    description = "Prudhvi";
    extraGroups = [ "wheel" "networkmanager" "video" "audio" "input" "docker" "kvm" ];
    shell = pkgs.zsh;
  };
  programs.zsh.enable = true;
  environment.pathsToLink = [ "/share/zsh" ]; # completions for system packages

  # ---- Base system packages (user apps live in home/) ----
  environment.systemPackages = with pkgs; [
    git
    vim
    wget
    curl
    pciutils
    usbutils
    pipewire.jack # pw-jack <app> for JACK clients
    exfatprogs # clears the dirty bit macOS leaves on exFAT drives (else read-only mounts)
  ];

  # ---- Run foreign binaries (language servers, Playwright, etc.) ----
  programs.nix-ld.enable = true;

  # ---- Services ----
  virtualisation.docker.enable = true;
  services.fstrim.enable = true;
  # Let wheel users change the battery charge limit (bar battery panel /
  # `charge-limit`) without sudo. No-op on machines without these files.
  services.udev.extraRules = ''
    ACTION=="add|change", SUBSYSTEM=="power_supply", KERNEL=="BAT[0-9]", ATTR{charge_control_end_threshold}=="*", \
      RUN+="${pkgs.coreutils}/bin/chgrp wheel /sys%p/charge_control_start_threshold /sys%p/charge_control_end_threshold", \
      RUN+="${pkgs.coreutils}/bin/chmod g+w /sys%p/charge_control_start_threshold /sys%p/charge_control_end_threshold"
  '';
  services.upower.enable = true;     # battery info for the bar
  services.udisks2.enable = true;    # removable media
  services.fwupd.enable = true;      # firmware updates: fwupdmgr refresh && fwupdmgr update
  services.printing.enable = true;
  services.avahi = {
    enable = true;
    nssmdns4 = true;
  };

  # NOTE: tried "usb-storage.quirks=0bda:9210:u" to fix UAS instability on the
  # Ugreen NVMe enclosure (Realtek RTL9210 bridge). Reverted — it made things
  # worse: plain usb-storage fails during enumeration, whereas stock `uas`
  # mounts and only fails under sustained heavy writes.

  # ---- stateVersion: DO NOT CHANGE after first install ----
  system.stateVersion = "26.05";
}
