{ config, ... }:

{
  programs.git = {
    enable = true;

    # git-lfs binary + filter.lfs.{clean,smudge,process,required} in
    # ~/.config/git/config, using absolute store paths so the filter works
    # for shell, IDE git integrations, and hooks alike.
    lfs.enable = true;

    signing.format = "openpgp";
    settings = {
      user = {
        name = "Richard Vock";
        email = "nrtn@posteo.net";
      };
      init.defaultBranch = "main";
      pull.rebase = true;
      color = {
        old = "#FF7733";
        new = "#BBCC52";
        context = "normal";
        meta = "normal";
        frag = "#36A3D9";
      };
    };
    # difftastic = {
    #     enable = true;
    #     background = "dark";
    #     color = "always";
    # };
  };
}
