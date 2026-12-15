# Claude Desktop — Anthropic's official Linux build (beta), repackaged from the
# .deb in Anthropic's apt repository and run inside an FHS sandbox so the
# bundled Electron finds the libraries it expects.
# Update: see README.md → "Updating pinned apps".
{
  lib,
  stdenvNoCC,
  fetchurl,
  dpkg,
  buildFHSEnv,
  appimageTools,
  writeShellScript,
}:

let
  pname = "claude-desktop";
  version = "18.57950.2";

  src = fetchurl {
    url = "https://downloads.claude.ai/claude-desktop/apt/stable/pool/main/c/claude-desktop/claude-desktop_${version}_amd64.deb";
    hash = "sha256-3kJgefRGIEh9FZs2jTEp69a9iNl1bvnc60EEiW27uPQ=";
  };

  unpacked = stdenvNoCC.mkDerivation {
    pname = "${pname}-unpacked";
    inherit version src;
    nativeBuildInputs = [ dpkg ];
    # Extract without preserving the setuid bit on chrome-sandbox (not allowed
    # in the Nix store; Electron uses user namespaces instead).
    unpackPhase = "dpkg-deb --fsys-tarfile $src | tar -x --no-same-permissions --no-same-owner";
    installPhase = "cp -r usr $out";
    dontFixup = true;
  };

  # Native Wayland when the session asks for it (NIXOS_OZONE_WL is set by
  # modules/desktop.nix), same as the nixpkgs Electron wrappers do.
  launcher = writeShellScript "claude-desktop-launch" ''
    flags=()
    if [[ -n "''${NIXOS_OZONE_WL:-}" && -n "''${WAYLAND_DISPLAY:-}" ]]; then
      flags+=(--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations --enable-wayland-ime)
    fi
    exec ${unpacked}/lib/claude-desktop/claude-desktop "''${flags[@]}" "$@"
  '';
in
buildFHSEnv {
  inherit pname version;

  targetPkgs =
    pkgs:
    (appimageTools.defaultFhsEnvArgs.targetPkgs pkgs)
    ++ (with pkgs; [
      gtk3
      libnotify
      libsecret
      nss
      nspr
      libgbm
      libdrm
      libuuid
      libxtst
      at-spi2-core
      pipewire
      xdg-utils
      glib
      # Cowork runs its tasks in a QEMU/KVM guest.
      qemu_kvm
      virtiofsd
      socat
      openssh
    ]);
  multiPkgs = appimageTools.defaultFhsEnvArgs.multiPkgs;

  runScript = launcher;

  extraInstallCommands = ''
    mkdir -p $out/share/applications
    cp -r ${unpacked}/share/icons $out/share/icons
    sed "s|^Exec=claude-desktop|Exec=$out/bin/claude-desktop|" \
      ${unpacked}/share/applications/com.anthropic.Claude.desktop \
      > $out/share/applications/com.anthropic.Claude.desktop
  '';

  meta = {
    description = "Claude desktop app (official Linux beta)";
    homepage = "https://claude.ai/download";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = "claude-desktop";
  };
}
