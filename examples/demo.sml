(* demo.sml -- build a one-page PDF (a title, body text in a second font, a
   stroked line, a stroked rectangle, a filled rectangle, and a polyline),
   write the FlateDecode-compressed file to bin/hello.pdf, and print a
   deterministic summary: byte lengths and a self-computed FNV-1a hash for
   both the uncompressed and compressed serializations. Output is identical
   on every run and on both MLton and Poly/ML. *)

(* a tiny self-contained FNV-1a (32-bit) over a byte vector *)
fun fnv1a (v : Word8Vector.vector) : Word32.word =
  Word8Vector.foldl
    (fn (b, h) =>
       Word32.* (Word32.xorb (h, Word32.fromInt (Word8.toInt b)), 0wx01000193))
    0wx811C9DC5 v

fun w32hex (w : Word32.word) : string =
  let
    fun d k =
      String.sub ("0123456789abcdef",
                  Word32.toInt (Word32.andb (Word32.>> (w, k), 0wxF)))
  in
    String.implode [d 0w28, d 0w24, d 0w20, d 0w16, d 0w12, d 0w8, d 0w4, d 0w0]
  end

fun writeFile (path, v) =
  let val s = BinIO.openOut path
  in BinIO.output (s, v); BinIO.closeOut s end

val content =
  [ Page.text { x = 72.0, y = 720.0, font = Afm.HelveticaBold, size = 24.0,
                text = "Hello from sml-pdf" },
    Page.line { x1 = 72.0, y1 = 712.0, x2 = 540.0, y2 = 712.0, width = 1.0 },
    Page.text { x = 72.0, y = 684.0, font = Afm.TimesRoman, size = 12.0,
                text = "A pure Standard ML PDF generator (Core-14 fonts)." },
    Page.rect { x = 72.0, y = 560.0, w = 468.0, h = 100.0, width = 2.0 },
    Page.fillRect { x = 96.0, y = 584.0, w = 80.0, h = 52.0 },
    Page.polyline { points = [ (220.0, 584.0), (260.0, 636.0), (300.0, 584.0),
                               (340.0, 636.0), (380.0, 584.0) ],
                    width = 1.5, close = false } ]

fun mkDoc compress =
  Pdf.toBytes
    (Pdf.doc { compress = compress,
               pages = [ Pdf.page { width = 612.0, height = 792.0,
                                    content = content } ] })

val () =
  let
    val plain = mkDoc false
    val flate = mkDoc true
    val () = writeFile ("bin/hello.pdf", flate)
    fun line (label, v) =
      "  " ^ label ^ ": " ^ Int.toString (Word8Vector.length v)
      ^ " bytes, fnv1a=" ^ w32hex (fnv1a v) ^ "\n"
  in
    print "sml-pdf demo\n";
    print "  page: 612 x 792 pt; fonts: Helvetica-Bold, Times-Roman\n";
    print (line ("uncompressed", plain));
    print (line ("FlateDecode ", flate));
    print "  wrote bin/hello.pdf\n"
  end
