# Helix theme for one Graphite variant. Meaning drives colour, not decoration: plain
# text for variables, one hue each for keywords, functions, types, strings, literals
# and members, and red only for errors, removals and `self`. Structure (comments,
# punctuation, line numbers, whitespace) is grey.
#
# No ui.background, so the terminal's surface shows through.
scheme:
let
  inherit (scheme)
    base00
    base01
    base02
    base03
    base04
    base05
    base08
    base09
    base0A
    base0B
    base0C
    base0D
    base0E
    faint
    selection
    ;
  fg = colour: { fg = "#${colour}"; };
  on = background: colour: fg colour // { bg = "#${background}"; };
  bg = colour: { bg = "#${colour}"; };
  with' = modifiers: style: style // { inherit modifiers; };
  bold = with' [ "bold" ];
  italic = with' [ "italic" ];
  curl = colour: {
    underline = {
      color = "#${colour}";
      style = "curl";
    };
  };
in
{
  comment = italic (fg base04);
  "comment.block.documentation" = italic (fg base04);
  "comment.line.documentation" = italic (fg base04);
  punctuation = fg base04;
  "punctuation.special" = fg base0E;
  operator = fg base04;

  keyword = fg base0E;
  "keyword.directive" = fg base0E;
  label = fg base0E;
  special = fg base0E;

  function = fg base0D;
  "function.macro" = fg base0D;
  constructor = fg base0A;
  type = fg base0A;
  attribute = fg base0A;
  namespace = fg base0C;
  tag = fg base0D;

  string = fg base0B;
  "string.regexp" = fg base0C;
  "string.special" = fg base0C;
  "constant.character.escape" = fg base09;
  constant = fg base09;

  variable = fg base05;
  "variable.builtin" = fg base08;
  "variable.other.member" = fg base0C;

  "markup.heading" = bold (fg base0D);
  "markup.heading.marker" = fg base04;
  "markup.heading.1" = bold (fg base0D);
  "markup.heading.2" = bold (fg base0E);
  "markup.heading.3" = bold (fg base0C);
  "markup.heading.4" = bold (fg base0A);
  "markup.heading.5" = bold (fg base0B);
  "markup.heading.6" = bold (fg base04);
  "markup.bold" = bold (fg base05);
  "markup.italic" = italic (fg base05);
  "markup.strikethrough" = with' [ "crossed_out" ] (fg base04);
  "markup.link.text" = fg base0D;
  "markup.link.label" = fg base0D;
  "markup.link.url" = fg base0C // {
    underline.style = "line";
  };
  "markup.list" = fg base0E;
  "markup.quote" = italic (fg base04);
  "markup.raw" = fg base09;
  "markup.raw.block" = fg base05;

  "diff.plus" = fg base0B;
  "diff.minus" = fg base08;
  "diff.delta" = fg base0D;

  error = fg base08;
  warning = fg base09;
  info = fg base0D;
  hint = fg base0C;
  "diagnostic.error" = curl base08;
  "diagnostic.warning" = curl base09;
  "diagnostic.info" = curl base0D;
  "diagnostic.hint" = curl base0C;
  "diagnostic.unnecessary" = fg base04;
  "diagnostic.deprecated" = with' [ "crossed_out" ] { };

  "ui.background" = { };
  "ui.text" = fg base05;
  "ui.text.focus" = bold (fg base05);
  "ui.text.inactive" = fg base04;
  "ui.text.directory" = fg base0D;
  "ui.window" = fg faint;
  "ui.popup" = on base01 base05;
  "ui.help" = on base01 base05;
  "ui.menu" = on base01 base05;
  "ui.menu.selected" = on base0D base00;
  "ui.menu.scroll" = on base02 faint;

  "ui.cursor" = on base04 base00;
  "ui.cursor.primary" = on base0D base00;
  "ui.cursor.match" = bold (on base02 base0D);
  "ui.cursorline.primary" = bg base01;
  "ui.selection" = bg base02;
  "ui.selection.primary" = bg selection;

  "ui.gutter" = { };
  "ui.linenr" = fg faint;
  "ui.linenr.selected" = bold (fg base05);
  "ui.virtual.whitespace" = fg faint;
  "ui.virtual.indent-guide" = fg base03;
  "ui.virtual.wrap" = fg faint;
  "ui.virtual.ruler" = bg base01;
  "ui.virtual.inlay-hint" = on base01 base04;
  "ui.virtual.jump-label" = bold (on base0A base00);

  "ui.statusline" = on base01 base05;
  "ui.statusline.inactive" = on base01 base04;
  "ui.statusline.normal" = bold (on base0D base00);
  "ui.statusline.insert" = bold (on base0B base00);
  "ui.statusline.select" = bold (on base0E base00);
  "ui.bufferline" = on base01 base04;
  "ui.bufferline.active" = bold (on base02 base05);
}
