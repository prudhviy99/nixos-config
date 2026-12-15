{ ... }:

{
  # Ghostty — your original setup: Kanagawa palette on a translucent pure-black
  # background, no decorations, cursor-trail shader.
  stylix.targets.ghostty.enable = false;

  programs.ghostty = {
    enable = true;
    enableZshIntegration = true;
    installVimSyntax = true;

    settings = {
      font-family = "JetBrainsMono Nerd Font";
      font-size = 12;

      theme = "Kanagawa Wave";
      background = "000000";
      background-opacity = 0.85;
      selection-background = "2d4f67";
      selection-foreground = "c8c093";
      window-decoration = false;
      window-padding-x = 10;
      window-padding-y = 8;
      window-padding-balance = true;

      copy-on-select = true;
      shell-integration = "zsh";
      mouse-hide-while-typing = true;
      resize-overlay = "never";
      confirm-close-surface = false;
      app-notifications = "no-clipboard-copy";

      cursor-style = "block";
      cursor-style-blink = false;

      custom-shader = "${./shaders/cursor_blaze.glsl}";
      custom-shader-animation = true;
    };
  };
}
