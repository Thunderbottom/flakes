# Graphite: fog, slate and ink sampled from the zippyrus wallpaper.
# Base16 roles: 00–07 run background to foreground; 08–0F are accents.
# Every accent keeps at least 4.5:1 contrast against base00.
#
# `ansi` is the terminal palette (0–15). Unlike base16's default mapping, black
# stays dark and white stays light in both variants, as programs assume, and the
# bright colours are deeper (light) or lighter (dark) so bold text stands out.
# Black text, dim text (8) and every accent reach at least 4.5:1 on the background.
{
  light = {
    scheme = "Graphite Light";
    author = "chnmy";
    slug = "graphite-light";
    base00 = "ecedeb"; # paper
    base01 = "dfe2df"; # raised surfaces, status bars
    base02 = "cdd4d0"; # selection, hover
    base03 = "8e9895"; # comments, borders
    base04 = "56615f"; # secondary text
    base05 = "252a2c"; # body text
    base06 = "1b1f21";
    base07 = "121516";
    base08 = "9b3c44"; # red
    base09 = "94512c"; # orange
    base0A = "7a6220"; # yellow
    base0B = "496a43"; # green
    base0C = "33696a"; # cyan
    base0D = "3b5568"; # slate blue, the accent
    base0E = "6c4866"; # magenta
    base0F = "6a5c4c"; # taupe
    ansi = [
      "#2c3234" # black
      "#9b3c44"
      "#496a43"
      "#7a6220"
      "#3b5568"
      "#6c4866"
      "#33696a"
      "#b9c1be" # white
      "#636d6b" # bright black: dim text
      "#7f2d36"
      "#375532"
      "#614d14"
      "#2b4354"
      "#573653"
      "#24585a"
      "#f8f9f7" # bright white
    ];
  };

  dark = {
    scheme = "Graphite Dark";
    author = "chnmy";
    slug = "graphite-dark";
    base00 = "1c2022";
    base01 = "252b2d";
    base02 = "323a3c";
    base03 = "5f6b69";
    base04 = "9ba8a5";
    base05 = "dde3df";
    base06 = "ebefec";
    base07 = "f6f8f6";
    base08 = "e49aa0";
    base09 = "e1a77f";
    base0A = "d7c07c";
    base0B = "a8c39b";
    base0C = "92c4c0";
    base0D = "a7bfd2";
    base0E = "c9a7c3";
    base0F = "c3b29b";
    ansi = [
      "#2b3234"
      "#e49aa0"
      "#a8c39b"
      "#d7c07c"
      "#a7bfd2"
      "#c9a7c3"
      "#92c4c0"
      "#c3cbc7"
      "#7d8987"
      "#f2b8bd"
      "#c0d8b4"
      "#ead6a0"
      "#c3d6e5"
      "#dec2d8"
      "#b0dcd8"
      "#f6f8f6"
    ];
  };
}
