{
  plugins.overseer = {
    enable = true;
    autoLoad = true;
    settings = {
      task_list = {
        direction = "bottom";
        min_height = 12;
        max_height = 30;
      };
    };
  };

  # Ported from the Windows nvim config. overseer discovers task templates by
  # scanning rtp:lua/overseer/template/**/*.lua, so the template file has to be
  # part of the generated config tree (see that file for the engine/FHS probing).
  extraFiles = {
    "lua/overseer/template/unreal.lua".source = ./lua/overseer/template/unreal.lua;
  };

  keymaps = [
    {
      key = "<leader>ur";
      mode = [ "n" ];
      action = "<cmd>OverseerRun<CR>";
      options.desc = "Run task";
    }
    {
      key = "<leader>ut";
      mode = [ "n" ];
      action = "<cmd>OverseerToggle<CR>";
      options.desc = "Toggle tasks";
    }
  ];
}
