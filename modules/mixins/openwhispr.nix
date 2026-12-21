{ pkgs, ... }:

let
  pname = "openwhispr";
  version = "1.12.7";
  src = pkgs.fetchurl {
    url = "https://github.com/OpenWhispr/openwhispr/releases/download/v${version}/OpenWhispr-${version}-linux-x86_64.AppImage";
    hash = "sha256-aU34qfOM4icLi//dErIR7ymB7NaKl6vNF7XJQEHnoWM=";
  };
  contents = pkgs.appimageTools.extract { inherit pname version src; };
  openwhispr = pkgs.appimageTools.wrapAppImage {
    inherit pname version src contents;
    extraPkgs = pkgs: [
      pkgs.pulseaudio # pactl for meeting audio detection
      pkgs.xdotool
    ];
    extraInstallCommands = ''
      install -Dm644 ${contents}/open-whispr.png "$out/share/icons/hicolor/256x256/apps/open-whispr.png"
      mkdir -p "$out/share/applications"
      substitute ${contents}/open-whispr.desktop "$out/share/applications/${pname}.desktop" \
        --replace-fail 'Exec=AppRun --no-sandbox' 'Exec=${pname}'
    '';
    meta = {
      description = "Desktop voice-to-text dictation application";
      homepage = "https://openwhispr.com/";
      license = pkgs.lib.licenses.mit;
      mainProgram = pname;
      platforms = [ "x86_64-linux" ];
    };
  };
in
{
  environment.systemPackages = [ openwhispr ];
}
