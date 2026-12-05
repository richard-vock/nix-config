{ inputs, pkgs, ... }:

{
  environment.systemPackages = [
    (inputs.artcraft-nix.packages.${pkgs.stdenv.hostPlatform.system}.figcraft.overrideAttrs (old: {
      nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ pkgs.makeWrapper ];
      postFixup = (old.postFixup or "") + ''
        wrapProgram "$out/bin/figcraft" \
          --prefix PATH : ${pkgs.lib.makeBinPath [ pkgs.zenity ]}
      '';
    }))
  ];
}
