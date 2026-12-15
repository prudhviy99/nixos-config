# Neovim (LazyVim). Files are linked individually so ~/.config/nvim stays
# writable — lazy-lock.json and new plugin files can be created freely.
# Add plugins in ./nvim/lua/plugins/plugins.lua.
{
  xdg.configFile."nvim" = {
    source = ./nvim;
    recursive = true;
  };
}
