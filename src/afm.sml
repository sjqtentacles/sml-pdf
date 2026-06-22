(* afm.sml

   Adobe Font Metrics (AFM) character WIDTH tables for the PDF Core-14 base
   fonts, baked in as data. Widths are in glyph-space units of 1/1000 em, the
   unit PDF uses for the standard fonts, and cover the printable ASCII range
   (code points 32..126) under WinAnsi/Standard encoding.

   Canonical width tables are provided for the three required families:

     - Helvetica  (the Adobe Helvetica AFM)
     - Times      (the Adobe Times-Roman AFM)
     - Courier    (monospaced: every glyph is 600)

   The bold/oblique/italic variants of Helvetica and Times reuse their family's
   roman metrics as a documented approximation -- only the three canonical
   tables above carry exact AFM data. Symbol and ZapfDingbats use non-ASCII
   encodings; their width lookup falls back to the Helvetica table (an
   approximation) so they remain usable as base fonts. No font programs are
   embedded; these are metrics only. *)

signature AFM =
sig
  (* The 14 standard PDF base fonts. *)
  datatype font =
      Helvetica | HelveticaBold | HelveticaOblique | HelveticaBoldOblique
    | TimesRoman | TimesBold | TimesItalic | TimesBoldItalic
    | Courier | CourierBold | CourierOblique | CourierBoldOblique
    | Symbol | ZapfDingbats

  (* The PDF /BaseFont name, e.g. "Helvetica-BoldOblique". *)
  val baseFontName : font -> string

  (* Advance width of a single character, in units of 1/1000 em. Characters
     outside the printable ASCII range return 0. *)
  val width : font -> char -> int

  (* Total advance width of a string, in units of 1/1000 em (sum of glyph
     widths; not scaled by any point size). *)
  val stringWidth : font -> string -> int
end

structure Afm :> AFM =
struct
  datatype font =
      Helvetica | HelveticaBold | HelveticaOblique | HelveticaBoldOblique
    | TimesRoman | TimesBold | TimesItalic | TimesBoldItalic
    | Courier | CourierBold | CourierOblique | CourierBoldOblique
    | Symbol | ZapfDingbats

  fun baseFontName f =
    case f of
        Helvetica            => "Helvetica"
      | HelveticaBold        => "Helvetica-Bold"
      | HelveticaOblique     => "Helvetica-Oblique"
      | HelveticaBoldOblique => "Helvetica-BoldOblique"
      | TimesRoman           => "Times-Roman"
      | TimesBold            => "Times-Bold"
      | TimesItalic          => "Times-Italic"
      | TimesBoldItalic      => "Times-BoldItalic"
      | Courier              => "Courier"
      | CourierBold          => "Courier-Bold"
      | CourierOblique       => "Courier-Oblique"
      | CourierBoldOblique   => "Courier-BoldOblique"
      | Symbol               => "Symbol"
      | ZapfDingbats         => "ZapfDingbats"

  (* Width arrays for printable ASCII 32..126 (95 entries). Index i holds the
     advance for character (chr (i + 32)). Values are the canonical Adobe AFM
     widths. *)

  val helvetica : int vector = Vector.fromList
    [ 278, 278, 355, 556, 556, 889, 667, 191, 333, 333,   (* 32  ..!"#$%&'() *)
      389, 584, 278, 333, 278, 278, 556, 556, 556, 556,   (* 42  *+,-./0123 *)
      556, 556, 556, 556, 556, 556, 278, 278, 584, 584,   (* 52  456789:;<= *)
      584, 556, 1015, 667, 667, 722, 722, 667, 611, 778,  (* 62  >?@ABCDEFG *)
      722, 278, 500, 667, 556, 833, 722, 778, 667, 778,   (* 72  HIJKLMNOPQ *)
      722, 667, 611, 722, 667, 944, 667, 667, 611, 278,   (* 82  RSTUVWXYZ[ *)
      278, 278, 469, 556, 333, 556, 556, 500, 556, 556,   (* 92  \]^_`abcde *)
      278, 556, 556, 222, 222, 500, 222, 833, 556, 556,   (* 102 fghijklmno *)
      556, 556, 333, 500, 278, 556, 500, 722, 500, 500,   (* 112 pqrstuvwxy *)
      500, 334, 260, 334, 584 ]                            (* 122 z{|}~ *)

  val times : int vector = Vector.fromList
    [ 250, 333, 408, 500, 500, 833, 778, 180, 333, 333,   (* 32 *)
      500, 564, 250, 333, 250, 278, 500, 500, 500, 500,   (* 42 *)
      500, 500, 500, 500, 500, 500, 278, 278, 564, 564,   (* 52 *)
      564, 444, 921, 722, 667, 667, 722, 611, 556, 722,   (* 62 *)
      722, 333, 389, 722, 611, 889, 722, 722, 556, 722,   (* 72 *)
      667, 556, 611, 722, 722, 944, 722, 722, 611, 333,   (* 82 *)
      278, 333, 469, 500, 333, 444, 500, 444, 500, 444,   (* 92 *)
      333, 500, 500, 278, 278, 500, 278, 778, 500, 500,   (* 102 *)
      500, 500, 333, 389, 278, 500, 500, 722, 500, 500,   (* 112 *)
      444, 480, 200, 480, 541 ]                            (* 122 *)

  fun family f =
    case f of
        Helvetica            => SOME helvetica
      | HelveticaBold        => SOME helvetica
      | HelveticaOblique     => SOME helvetica
      | HelveticaBoldOblique => SOME helvetica
      | TimesRoman           => SOME times
      | TimesBold            => SOME times
      | TimesItalic          => SOME times
      | TimesBoldItalic      => SOME times
      | Courier              => NONE   (* monospaced 600 *)
      | CourierBold          => NONE
      | CourierOblique       => NONE
      | CourierBoldOblique   => NONE
      | Symbol               => SOME helvetica   (* approximation *)
      | ZapfDingbats         => SOME helvetica   (* approximation *)

  fun width f c =
    let
      val code = Char.ord c
    in
      if code < 32 orelse code > 126 then 0
      else
        case family f of
            NONE => 600
          | SOME tbl => Vector.sub (tbl, code - 32)
    end

  fun stringWidth f s =
    CharVector.foldl (fn (c, acc) => acc + width f c) 0 s
end
