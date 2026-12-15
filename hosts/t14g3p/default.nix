{ config, pkgs, lib, ... }:

{
  imports = [ ./hardware-configuration.nix ];
  
  # ---- Hostname ----
  networking.hostName = "t14g3p";


  # memtest86+
  boot.loader.systemd-boot.memtest86.enable = true;

  # Enable RTC alarm for reliable s2idle wakeup and suspend-then-hibernate.
  # PSR (Panel Self Refresh) is kept enabled by default for battery savings.
  boot.kernelParams = [ "rtc_cmos.use_acpi_alarm=1" ];

  # ---- Intel CPU microcode ----
  hardware.cpu.intel.updateMicrocode = true;

  # ---- Intel iGPU acceleration (Iris Xe / UHD Graphics) ----
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      intel-media-driver       # iHD: gen8+ (Alder Lake)
      intel-vaapi-driver       # i965: legacy fallback
      vpl-gpu-rt               # newer media SDK
    ];
  };

  # ---- Power management ----
  # power-profiles-daemon integrates natively with Intel P-State & Alder Lake E-cores
  services.power-profiles-daemon.enable = true;
  services.thermald.enable = true;   # Intel thermal management daemon

  home-manager.users.fedal.services.hypridle.settings.listener = lib.mkAfter [
    {
      timeout = 360;
      on-timeout = "hyprctl dispatch 'hl.dsp.dpms({action=\"disable\"})'";
      on-resume = "hyprctl dispatch 'hl.dsp.dpms({action=\"enable\"})'";
    }
    {
      timeout = 900;
      on-timeout = "systemctl suspend";
    }
  ];

  # ---- Lazy-unmount FUSE mounts before suspend to prevent s2idle sleep freeze ----
  powerManagement.powerDownCommands = ''
    while IFS=' ' read -r _ mountpoint fstype _; do
      if [[ "$fstype" == "fuse.gvfsd-fuse" ]]; then
        ${pkgs.fuse3}/bin/fusermount3 -uz "$mountpoint" 2>/dev/null || true
      fi
    done < /proc/mounts
  '';

  # ---- Fingerprint reader (Synaptics WBDI) ----
  services.fprintd.enable = true;
  systemd.services.fprintd.serviceConfig.TimeoutStopSec = 5;


  # ---- Lid behavior ----
  # Hyprland's clamshell.sh owns lid handling so a docked laptop keeps running
  # on its external display. Letting logind handle these events as well races the
  # compositor-side handler and can suspend the machine while it is docked.
  services.logind.settings.Login = {
    HandleLidSwitch              = "ignore";
    HandleLidSwitchDocked         = "ignore";
    HandleLidSwitchExternalPower  = "ignore";
    HandlePowerKey               = "suspend";
  };
}
