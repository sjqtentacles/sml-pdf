(* test_afm.sml -- AFM Core-14 width-table reference vectors (units of
   1/1000 em). Canonical Adobe values for the three required families. *)

structure AfmTests =
struct
  open Support

  fun run () =
    let
      val _ = Harness.section "Helvetica widths"
      val () = Harness.checkInt "Helvetica space = 278" (278, Afm.width Afm.Helvetica #" ")
      val () = Harness.checkInt "Helvetica A = 667" (667, Afm.width Afm.Helvetica #"A")
      val () = Harness.checkInt "Helvetica W = 944" (944, Afm.width Afm.Helvetica #"W")
      val () = Harness.checkInt "Helvetica i = 222" (222, Afm.width Afm.Helvetica #"i")
      val () = Harness.checkInt "Helvetica M = 833" (833, Afm.width Afm.Helvetica #"M")
      val () = Harness.checkInt "Helvetica 0 = 556" (556, Afm.width Afm.Helvetica #"0")
      val () = Harness.checkInt "Helvetica ! = 278" (278, Afm.width Afm.Helvetica #"!")

      val _ = Harness.section "Times-Roman widths"
      val () = Harness.checkInt "Times-Roman space = 250" (250, Afm.width Afm.TimesRoman #" ")
      val () = Harness.checkInt "Times-Roman A = 722" (722, Afm.width Afm.TimesRoman #"A")
      val () = Harness.checkInt "Times-Roman W = 944" (944, Afm.width Afm.TimesRoman #"W")
      val () = Harness.checkInt "Times-Roman i = 278" (278, Afm.width Afm.TimesRoman #"i")
      val () = Harness.checkInt "Times-Roman . = 250" (250, Afm.width Afm.TimesRoman #".")

      val _ = Harness.section "Courier is monospaced (600)"
      val () = Harness.checkInt "Courier space = 600" (600, Afm.width Afm.Courier #" ")
      val () = Harness.checkInt "Courier A = 600" (600, Afm.width Afm.Courier #"A")
      val () = Harness.checkInt "Courier W = 600" (600, Afm.width Afm.Courier #"W")
      val () = Harness.checkInt "Courier i = 600" (600, Afm.width Afm.Courier #"i")
      val () = Harness.checkInt "Courier-Bold m = 600" (600, Afm.width Afm.CourierBold #"m")

      val _ = Harness.section "each font has its own widths"
      fun width name (expected, font, c) = Harness.checkInt name (expected, Afm.width font c)
      val () = width "Helvetica-Bold l = 278" (278, Afm.HelveticaBold, #"l")
      val () = width "Helvetica-Bold o = 611" (611, Afm.HelveticaBold, #"o")
      val () = width "Helvetica-Bold ' = 238 (quotesingle)" (238, Afm.HelveticaBold, #"'")
      val () = width "Helvetica-BoldOblique o = 611" (611, Afm.HelveticaBoldOblique, #"o")
      val () = width "Helvetica-Oblique o = 556" (556, Afm.HelveticaOblique, #"o")
      val () = width "Times-Bold W = 1000" (1000, Afm.TimesBold, #"W")
      val () = width "Times-Italic A = 611" (611, Afm.TimesItalic, #"A")
      val () = width "Times-BoldItalic ! = 389" (389, Afm.TimesBoldItalic, #"!")
      val () = width "Symbol a (alpha) = 631" (631, Afm.Symbol, #"a")
      val () = width "ZapfDingbats ! = 974" (974, Afm.ZapfDingbats, #"!")
      val () = Harness.checkInt "Helvetica-Bold \"Hello\" = 2445"
                 (2445, Afm.stringWidth Afm.HelveticaBold "Hello")
      (* sum of all 95 widths, computed from the Adobe AFM files *)
      val ascii = CharVector.tabulate (95, fn i => Char.chr (i + 32))
      fun total name (expected, font) =
        Harness.checkInt (name ^ " table sum") (expected, Afm.stringWidth font ascii)
      val () = total "Helvetica" (50058, Afm.Helvetica)
      val () = total "Helvetica-Bold" (52367, Afm.HelveticaBold)
      val () = total "Times-Roman" (48458, Afm.TimesRoman)
      val () = total "Times-Bold" (50845, Afm.TimesBold)
      val () = total "Times-Italic" (47816, Afm.TimesItalic)
      val () = total "Times-BoldItalic" (48863, Afm.TimesBoldItalic)
      val () = total "Symbol" (52054, Afm.Symbol)
      val () = total "ZapfDingbats" (70874, Afm.ZapfDingbats)

      val _ = Harness.section "out-of-range glyphs are 0"
      val () = Harness.checkInt "Helvetica newline = 0" (0, Afm.width Afm.Helvetica #"\n")

      val _ = Harness.section "base-font names"
      val () = Harness.checkString "Helvetica name" ("Helvetica", Afm.baseFontName Afm.Helvetica)
      val () = Harness.checkString "Helvetica-BoldOblique name"
                 ("Helvetica-BoldOblique", Afm.baseFontName Afm.HelveticaBoldOblique)
      val () = Harness.checkString "Times-Roman name" ("Times-Roman", Afm.baseFontName Afm.TimesRoman)
      val () = Harness.checkString "Courier-Bold name" ("Courier-Bold", Afm.baseFontName Afm.CourierBold)
      val () = Harness.checkString "Symbol name" ("Symbol", Afm.baseFontName Afm.Symbol)
      val () = Harness.checkString "ZapfDingbats name" ("ZapfDingbats", Afm.baseFontName Afm.ZapfDingbats)

      val _ = Harness.section "string width (sum of advances)"
      (* "AW" = 667 + 944 = 1611 in Helvetica *)
      val () = Harness.checkInt "Helvetica \"AW\" = 1611" (1611, Afm.stringWidth Afm.Helvetica "AW")
      (* "iii" = 3 * 222 = 666 *)
      val () = Harness.checkInt "Helvetica \"iii\" = 666" (666, Afm.stringWidth Afm.Helvetica "iii")
      (* Courier "hello" = 5 * 600 = 3000 *)
      val () = Harness.checkInt "Courier \"hello\" = 3000" (3000, Afm.stringWidth Afm.Courier "hello")
    in
      ()
    end
end
