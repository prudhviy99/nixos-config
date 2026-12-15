{ config, lib, pkgs, ... }:

{
  home.packages = with pkgs; [
    # ---- Desktop apps (GTK, themed Kanagawa by Stylix) ----
    google-chrome
    nautilus              # files
    file-roller           # archives
    loupe                 # images
    evince                # PDFs
    mpv
    vlc
    obsidian              # notes / interview prep
    spotify
    discord
    localsend
    croc
    transmission_4-gtk

    # ---- Editors / IDEs ----
    neovim
    zed-editor
    vscode
    intellij-idea

    # ---- Toolchains ----
    gcc
    gnumake
    nodejs
    tree-sitter
    python3
    jdk21
    maven
    unzip
    zip

    # ---- CLI essentials ----
    ripgrep
    fd
    jq
    yq
    htop
    lazygit
    gh
    tldr
    tree
    file
    glow
    yazi                  # terminal file manager
    dust                  # disk usage

    # ---- Backend dev & interview prep (TUIs) ----
    posting               # API client (Postman in the terminal)
    xh                    # quick HTTP requests
    lazysql               # SQL TUI (Postgres, MySQL, SQLite)
    leetcode-cli          # `leetcode pick/test/submit` from the terminal
    hyperfine             # benchmarking
    fastfetch
    cliamp
    ollama

    # ---- Containers / cloud ----
    docker-compose
    lazydocker
    kubectl
    kubernetes-helm
    k9s
    kubectx
    awscli2
    ssm-session-manager-plugin

    # ---- Databases ----
    postgresql
    pgcli
    redis
  ];

  # btop — Kanagawa via Stylix, transparent over the terminal
  programs.btop = {
    enable = true;
    settings = {
      theme_background = false;
      vim_keys = true;
      rounded_corners = true;
      update_ms = 1500;
    };
  };

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "x-scheme-handler/http" = "google-chrome.desktop";
      "x-scheme-handler/https" = "google-chrome.desktop";
      "text/html" = "google-chrome.desktop";
      "text/markdown" = "dev.zed.Zed.desktop";
      "application/pdf" = "org.gnome.Evince.desktop";
      "image/png" = "org.gnome.Loupe.desktop";
      "image/jpeg" = "org.gnome.Loupe.desktop";
      "image/webp" = "org.gnome.Loupe.desktop";
      "video/mp4" = "mpv.desktop";
      "video/x-matroska" = "mpv.desktop";
      "x-scheme-handler/magnet" = "transmission-gtk.desktop";
      "inode/directory" = "org.gnome.Nautilus.desktop";
      "x-scheme-handler/claude" = "com.anthropic.Claude.desktop";
    };
  };
}
