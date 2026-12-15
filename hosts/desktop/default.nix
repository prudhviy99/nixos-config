{ config, pkgs, lib, ... }:
{
  imports = [ ./hardware-configuration.nix ];

  networking.hostName = "desktop";

  # ---- OpenRGB: udev rules + SMBus access for RGB control without root ----
  services.udev.packages = [ pkgs.openrgb ];
  boot.kernelModules = [ "i2c-dev" "i2c-piix4" ];
  boot.kernelParams = [ "acpi_enforce_resources=lax" ];
  users.users.fedal.extraGroups = [ "i2c" ];
  environment.systemPackages = [ pkgs.openrgb ];

  # --- Remote access: SSH + Ollama from other devices on the LAN ---
  # Only reachable on the local network — no router port-forwarding involved.
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = true;
      PermitRootLogin = "no";
    };
  };

  # Runs ollama as a systemd service (auto-starts on boot, restarts on crash)
  # instead of needing `ollama serve` run manually every time.
  services.ollama = {
    enable = true;
    host = "0.0.0.0"; # listen on all interfaces so LAN devices can reach it, not just localhost
    port = 11434;
    package = pkgs.ollama-cuda; # use the RTX 5080
    openFirewall = true;
  };



  # --- RTX 5080 (Blackwell): OPEN modules are mandatory ---
  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.graphics = {
    enable = true;
    enable32Bit = true;            # 32-bit libs for Steam / Wine / Elden Ring etc.
  };

  hardware.nvidia = {
    open = true;                   # MANDATORY for Blackwell — proprietary modules don't support it
    modesetting.enable = true;     # required for Wayland; adds nvidia-drm.modeset=1 for you
    nvidiaSettings = true;
    powerManagement.enable = true;
    # Pick a package the 5080 supports. beta/latest are safest for a new card.
    package = config.boot.kernelPackages.nvidiaPackages.beta;
  };

  # --- Wayland / Electron / hardware video decode ---
  environment.sessionVariables = {
    LIBVA_DRIVER_NAME = "nvidia";  # VA-API decode through nvidia
    # Recommended by the Hyprland wiki for NVIDIA + wlroots stability
    # (mitigates compositor freezes/black-screen-on-resume with the nvidia driver).
    GBM_BACKEND = "nvidia-drm";
    __GLX_VENDOR_LIBRARY_NAME = "nvidia";
    NVD_BACKEND = "direct";
  };


  # --- Desktop apps ---
  # NVIDIA can freeze on the DPMS off/on + lock sequence, so this host only
  # gets the shared dim + lock idle steps (no DPMS-off or suspend listeners).
}
