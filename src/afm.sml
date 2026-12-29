(* afm.sml

   Adobe Font Metrics (AFM) character WIDTH tables for the PDF Core-14 base
   fonts, baked in as data. Widths are in glyph-space units of 1/1000 em, the
   unit PDF uses for the standard fonts, and cover the printable ASCII range
   (code points 32..126) under WinAnsi/Standard encoding.

   Every font has its own Adobe AFM widths. Fonts that share them in the AFM
   files share a table here: the oblique Helveticas use the upright ones, and
   every Courier glyph is 600. Symbol and ZapfDingbats have their own built-in
   encodings, so for them the character is just the code (#"a" is alpha in
   Symbol). No font programs are embedded; these are metrics only. *)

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

  val helveticaBold : int vector = Vector.fromList
    [ 278, 333, 474, 556, 556, 889, 722, 238, 333, 333,      (* 32 *)
      389, 584, 278, 333, 278, 278, 556, 556, 556, 556,      (* 42 *)
      556, 556, 556, 556, 556, 556, 333, 333, 584, 584,      (* 52 *)
      584, 611, 975, 722, 722, 722, 722, 667, 611, 778,      (* 62 *)
      722, 278, 556, 722, 611, 833, 722, 778, 667, 778,      (* 72 *)
      722, 667, 611, 722, 667, 944, 667, 667, 611, 333,      (* 82 *)
      278, 333, 584, 556, 333, 556, 611, 556, 611, 556,      (* 92 *)
      333, 611, 611, 278, 278, 556, 278, 889, 611, 611,      (* 102 *)
      611, 611, 389, 556, 333, 611, 556, 778, 556, 556,      (* 112 *)
      500, 389, 280, 389, 584 ]                              (* 122 *)

  val timesBold : int vector = Vector.fromList
    [ 250, 333, 555, 500, 500, 1000, 833, 278, 333, 333,     (* 32 *)
      500, 570, 250, 333, 250, 278, 500, 500, 500, 500,      (* 42 *)
      500, 500, 500, 500, 500, 500, 333, 333, 570, 570,      (* 52 *)
      570, 500, 930, 722, 667, 722, 722, 667, 611, 778,      (* 62 *)
      778, 389, 500, 778, 667, 944, 722, 778, 611, 778,      (* 72 *)
      722, 556, 667, 722, 722, 1000, 722, 722, 667, 333,     (* 82 *)
      278, 333, 581, 500, 333, 500, 556, 444, 556, 444,      (* 92 *)
      333, 500, 556, 278, 333, 556, 278, 833, 556, 500,      (* 102 *)
      556, 556, 444, 389, 333, 556, 500, 722, 500, 500,      (* 112 *)
      444, 394, 220, 394, 520 ]                              (* 122 *)

  val timesItalic : int vector = Vector.fromList
    [ 250, 333, 420, 500, 500, 833, 778, 214, 333, 333,      (* 32 *)
      500, 675, 250, 333, 250, 278, 500, 500, 500, 500,      (* 42 *)
      500, 500, 500, 500, 500, 500, 333, 333, 675, 675,      (* 52 *)
      675, 500, 920, 611, 611, 667, 722, 611, 611, 722,      (* 62 *)
      722, 333, 444, 667, 556, 833, 667, 722, 611, 722,      (* 72 *)
      611, 500, 556, 722, 611, 833, 611, 556, 556, 389,      (* 82 *)
      278, 389, 422, 500, 333, 500, 500, 444, 500, 444,      (* 92 *)
      278, 500, 500, 278, 278, 444, 278, 722, 500, 500,      (* 102 *)
      500, 500, 389, 389, 278, 500, 444, 667, 444, 444,      (* 112 *)
      389, 400, 275, 400, 541 ]                              (* 122 *)

  val timesBoldItalic : int vector = Vector.fromList
    [ 250, 389, 555, 500, 500, 833, 778, 278, 333, 333,      (* 32 *)
      500, 570, 250, 333, 250, 278, 500, 500, 500, 500,      (* 42 *)
      500, 500, 500, 500, 500, 500, 333, 333, 570, 570,      (* 52 *)
      570, 500, 832, 667, 667, 667, 722, 667, 667, 722,      (* 62 *)
      778, 389, 500, 667, 611, 889, 722, 722, 611, 722,      (* 72 *)
      667, 556, 611, 722, 667, 889, 667, 611, 611, 333,      (* 82 *)
      278, 333, 570, 500, 333, 500, 500, 444, 500, 444,      (* 92 *)
      333, 500, 556, 278, 278, 500, 278, 778, 556, 500,      (* 102 *)
      500, 500, 389, 389, 278, 556, 444, 667, 500, 444,      (* 112 *)
      389, 348, 220, 348, 570 ]                              (* 122 *)

  (* These two are indexed by the built-in encoding of the font. *)
  val symbol : int vector = Vector.fromList
    [ 250, 333, 713, 500, 549, 833, 778, 439, 333, 333,      (* 32 *)
      500, 549, 250, 549, 250, 278, 500, 500, 500, 500,      (* 42 *)
      500, 500, 500, 500, 500, 500, 278, 278, 549, 549,      (* 52 *)
      549, 444, 549, 722, 667, 722, 612, 611, 763, 603,      (* 62 *)
      722, 333, 631, 722, 686, 889, 722, 722, 768, 741,      (* 72 *)
      556, 592, 611, 690, 439, 768, 645, 795, 611, 333,      (* 82 *)
      863, 333, 658, 500, 500, 631, 549, 549, 494, 439,      (* 92 *)
      521, 411, 603, 329, 603, 549, 549, 576, 521, 549,      (* 102 *)
      549, 521, 549, 603, 439, 576, 713, 686, 493, 686,      (* 112 *)
      494, 480, 200, 480, 549 ]                              (* 122 *)

  val zapfDingbats : int vector = Vector.fromList
    [ 278, 974, 961, 974, 980, 719, 789, 790, 791, 690,      (* 32 *)
      960, 939, 549, 855, 911, 933, 911, 945, 974, 755,      (* 42 *)
      846, 762, 761, 571, 677, 763, 760, 759, 754, 494,      (* 52 *)
      552, 537, 577, 692, 786, 788, 788, 790, 793, 794,      (* 62 *)
      816, 823, 789, 841, 823, 833, 816, 831, 923, 744,      (* 72 *)
      723, 749, 790, 792, 695, 776, 768, 792, 759, 707,      (* 82 *)
      708, 682, 701, 826, 815, 789, 789, 707, 687, 696,      (* 92 *)
      689, 786, 787, 713, 791, 785, 791, 873, 761, 762,      (* 102 *)
      762, 759, 759, 892, 892, 788, 784, 438, 138, 277,      (* 112 *)
      415, 392, 392, 668, 668 ]                              (* 122 *)

  fun family f =
    case f of
        Helvetica            => SOME helvetica
      | HelveticaBold        => SOME helveticaBold
      | HelveticaOblique     => SOME helvetica
      | HelveticaBoldOblique => SOME helveticaBold
      | TimesRoman           => SOME times
      | TimesBold            => SOME timesBold
      | TimesItalic          => SOME timesItalic
      | TimesBoldItalic      => SOME timesBoldItalic
      | Courier              => NONE   (* monospaced 600 *)
      | CourierBold          => NONE
      | CourierOblique       => NONE
      | CourierBoldOblique   => NONE
      | Symbol               => SOME symbol
      | ZapfDingbats         => SOME zapfDingbats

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
