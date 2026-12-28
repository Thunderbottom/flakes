# Graphite: fog, slate and ink sampled from the zippyrus wallpaper.
# Base16 roles: 00–07 run background to foreground; 08–0F are accents.
# Every accent keeps at least 5:1 contrast against base00 and 4.4:1 against the
# cursor line and both selection colours. Their hues are spread out, so that
# neighbouring tokens in code stay distinguishable.
#
# Two extra roles: `faint` is the quietest grey that Ghostty's minimum-contrast (3)
# leaves alone on every surface; anything fainter turns black or white. `selection`
# is an accent-tinted highlight.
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
    base02 = "d2d9d6"; # selection, hover
    base03 = "8e9895"; # borders and other lines; too faint for text
    base04 = "56615f"; # secondary text
    base05 = "252a2c"; # body text
    base06 = "1b1f21";
    base07 = "121516";
    base08 = "ad2c35"; # red
    base09 = "97470b"; # orange
    base0A = "765a00"; # yellow
    base0B = "266b25"; # green
    base0C = "06696d"; # cyan
    base0D = "1b5793"; # blue, the accent
    base0E = "823888"; # magenta
    base0F = "755943"; # taupe
    faint = "747a78"; # line numbers, whitespace
    selection = "cadbea"; # selected text
    ansi = [
      "#2c3234" # black
      "#ad2c35"
      "#266b25"
      "#765a00"
      "#1b5793"
      "#823888"
      "#06696d"
      "#b9c1be" # white
      "#636d6b" # bright black: dim text
      "#8f021d"
      "#045207"
      "#594300"
      "#023e74"
      "#681d6d"
      "#024e52"
      "#f8f9f7" # bright white
    ];
  };

  dark = {
    scheme = "Graphite Dark";
    author = "chnmy";
    slug = "graphite-dark";
    base00 = "1c2022";
    base01 = "252b2d";
    base02 = "313a3d";
    base03 = "5f6b69";
    base04 = "9ba8a5";
    base05 = "dde3df";
    base06 = "ebefec";
    base07 = "f6f8f6";
    base08 = "eb9594";
    base09 = "f1ad7f";
    base0A = "e5cd80";
    base0B = "9dcf92";
    base0C = "85d1d0";
    base0D = "8ab8e9";
    base0E = "d39cd5";
    base0F = "c3aa92";
    faint = "7e8481"; # line numbers, whitespace
    selection = "283b4d"; # selected text
    ansi = [
      "#2b3234"
      "#eb9594"
      "#9dcf92"
      "#e5cd80"
      "#8ab8e9"
      "#d39cd5"
      "#85d1d0"
      "#c3cbc7"
      "#7d8987"
      "#f3b4b3"
      "#c2e6ba"
      "#fae9b4"
      "#b0d0f3"
      "#e1bae2"
      "#b4e8e7"
      "#f6f8f6"
    ];
  };
}
