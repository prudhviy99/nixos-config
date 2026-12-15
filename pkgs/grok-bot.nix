# Grok Bot — official Linux AppImage from SpaceXAI (distributed via Cursor's CDN).
# Update: see README.md → "Updating pinned apps".
{ appimageTools, fetchurl, lib }:

let
  pname = "grok-bot";
  version = "1.10.1";
  build = "0076fb5d2e11c009908f1dc4476e7be70d373fa9";
  src = fetchurl {
    url = "https://downloads.cursor.com/grokbot/stable/${build}/linux/x64/Grok_Bot_${version}.AppImage";
    hash = "sha256-uA/uWRobX7igtNkj4tVVGOaJEK5oKQ0t5tek5/uErrY=";
  };
  contents = appimageTools.extract { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;
  extraInstallCommands = ''
    mkdir -p "$out/share/applications"
    desktop=$(find ${contents} -maxdepth 1 -name '*.desktop' | head -n1)
    sed -E "s|^Exec=.*|Exec=$out/bin/grok-bot --ozone-platform-hint=auto %U|" "$desktop" \
      > "$out/share/applications/grok-bot.desktop"
    cp -r ${contents}/usr/share/icons "$out/share/icons"
  '';
  meta = {
    description = "Grok Bot desktop agent";
    homepage = "https://x.ai/bot";
    license = lib.licenses.unfree;
    platforms = [ "x86_64-linux" ];
    mainProgram = "grok-bot";
  };
}
