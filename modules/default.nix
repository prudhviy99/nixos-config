# System-level modules shared by every host.
{
  imports = [
    ./core.nix
    ./desktop.nix
    ./fonts.nix
    ./theme.nix
    ./overlays.nix
    ./zram.nix
  ];
}
