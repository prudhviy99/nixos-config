# ThinkPad T14s Gen 1 (Intel i5-10210U, UHD 620, 1920x1080 LG panel)
{ lib, pkgs, ... }:

{
  imports = [ ./hardware-configuration.nix ];

  networking.hostName = "t14s";

  # Keep fedal's UID from this install so file ownership never shifts.
  users.users.fedal.uid = 1001;

  # Some 26.05 builds lost the NVMe root in the initrd on this machine;
  # loading the driver early makes the root device appear reliably.
  boot.initrd.kernelModules = [ "nvme" ];
  boot.loader.timeout = 5;

  # ---- CPU / GPU ----
  hardware.cpu.intel.updateMicrocode = true;
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      intel-media-driver # VA-API (iHD) for Comet Lake
      vpl-gpu-rt
    ];
  };
  environment.sessionVariables.LIBVA_DRIVER_NAME = "iHD";

  # ---- Power ----
  services.tlp = {
    enable = true;
    settings = {
      CPU_SCALING_GOVERNOR_ON_AC = "performance";
      CPU_SCALING_GOVERNOR_ON_BAT = "powersave";
      CPU_ENERGY_PERF_POLICY_ON_AC = "performance";
      CPU_ENERGY_PERF_POLICY_ON_BAT = "balance_power";
      CPU_BOOST_ON_AC = 1;
      CPU_BOOST_ON_BAT = 1;
      PLATFORM_PROFILE_ON_AC = "performance";
      PLATFORM_PROFILE_ON_BAT = "low-power";

      # Charge to 80 %, resume at 75 % — keeps the battery healthy for years.
      START_CHARGE_THRESH_BAT0 = 75;
      STOP_CHARGE_THRESH_BAT0 = 80;

      # TLP would otherwise override NetworkManager's wifi.powersave=false.
      WIFI_PWR_ON_AC = "off";
      WIFI_PWR_ON_BAT = "off";
    };
  };
  systemd.services.tlp.serviceConfig.StandardOutput = "null";
  services.thermald.enable = true;

  # ---- Fingerprint reader (Synaptics) — enroll with: fprintd-enroll ----
  services.fprintd.enable = true;
  systemd.services.fprintd.serviceConfig.TimeoutStopSec = 5;

  # ---- Lid ----
  # Undocked: logind suspends on lid close. Docked (external monitor): the
  # Hyprland clamshell handler turns the panel off and keeps running.
  services.logind.settings.Login = {
    HandleLidSwitch = "suspend";
    HandleLidSwitchDocked = "ignore";
    HandleLidSwitchExternalPower = "suspend";
    HandlePowerKey = "suspend";
  };

  # Intel iGPU handles DPMS and suspend fine: screen off after 5.5 min idle,
  # suspend after 15 min (the shared profile only dims + locks).
  home-manager.users.fedal.services.hypridle.settings.listener = lib.mkAfter [
    {
      timeout = 330;
      on-timeout = "hyprctl dispatch 'hl.dsp.dpms({action=\"disable\"})'";
      on-resume = "hyprctl dispatch 'hl.dsp.dpms({action=\"enable\"})'";
    }
    {
      timeout = 900;
      on-timeout = "systemctl suspend";
    }
  ];
}
