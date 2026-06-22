(* support.sml -- shared helpers for the sml-pdf test suites. *)

structure Support =
struct
  (* string <-> raw byte vector (byte-preserving) *)
  fun vec s = Byte.stringToBytes s
  fun str v = Byte.bytesToString v

  (* compare two byte vectors *)
  fun checkBytesEq name (expected, actual) =
    Harness.check name (expected = (actual : Word8Vector.vector))

  (* --- a tiny self-contained checksum (FNV-1a, 32-bit) over a byte vector ---
     We implement our own deterministic fold rather than pulling in a hash
     library, per the house rules. Used to pin a fixed PDF hash. *)
  val fnvOffset : Word32.word = 0wx811C9DC5
  val fnvPrime  : Word32.word = 0wx01000193

  fun fnv1a (v : Word8Vector.vector) : Word32.word =
    Word8Vector.foldl
      (fn (b, h) =>
         Word32.* (Word32.xorb (h, Word32.fromInt (Word8.toInt b)), fnvPrime))
      fnvOffset v

  fun w32hex (w : Word32.word) : string =
    let
      fun d k =
        String.sub ("0123456789abcdef",
                    Word32.toInt (Word32.andb (Word32.>> (w, k), 0wxF)))
    in
      String.implode [d 0w28, d 0w24, d 0w20, d 0w16, d 0w12, d 0w8, d 0w4, d 0w0]
    end

  fun hashHex v = w32hex (fnv1a v)

  (* read a byte as int *)
  fun rd8 (v, i) = Word8.toInt (Word8Vector.sub (v, i))

  (* does the byte vector contain the ASCII pattern `pat`?  returns the first
     offset, or NONE. *)
  fun findStr (v, pat) =
    let
      val n = Word8Vector.length v
      val m = String.size pat
      fun matchAt i =
        let
          fun go j =
            j >= m orelse
            (rd8 (v, i + j) = Char.ord (String.sub (pat, j)) andalso go (j + 1))
        in go 0 end
      fun loop i =
        if i + m > n then NONE
        else if matchAt i then SOME i
        else loop (i + 1)
    in loop 0 end

  (* count non-overlapping occurrences of an ASCII substring *)
  fun countStr (v, pat) =
    let
      val n = Word8Vector.length v
      val m = String.size pat
      fun matchAt i =
        let fun go j = j >= m orelse
              (rd8 (v, i + j) = Char.ord (String.sub (pat, j)) andalso go (j + 1))
        in go 0 end
      fun loop (i, acc) =
        if i + m > n then acc
        else if matchAt i then loop (i + m, acc + 1)
        else loop (i + 1, acc)
    in loop (0, 0) end

  (* slice the ASCII text in [lo, hi) as a string *)
  fun substr (v, lo, hi) =
    str (Word8VectorSlice.vector (Word8VectorSlice.slice (v, lo, SOME (hi - lo))))

  (* parse a run of ASCII decimal digits starting at offset i; returns
     (value, offset-past-digits) *)
  fun parseInt (v, i) =
    let
      val n = Word8Vector.length v
      fun loop (j, acc) =
        if j < n then
          let val c = rd8 (v, j)
          in if c >= 48 andalso c <= 57 then loop (j + 1, acc * 10 + (c - 48))
             else (acc, j)
          end
        else (acc, j)
    in loop (i, 0) end

  (* skip ASCII whitespace (space, LF, CR, tab) *)
  fun skipWs (v, i) =
    let
      val n = Word8Vector.length v
      fun loop j =
        if j < n then
          let val c = rd8 (v, j)
          in if c = 32 orelse c = 10 orelse c = 13 orelse c = 9 then loop (j + 1)
             else j
          end
        else j
    in loop i end

  (* --- the canonical reference document ---
     One US-Letter page (612 x 792 pt): Helvetica "Hello, World!", a stroked
     line, and a stroked rectangle. Used by the structure, determinism, and
     pinned-hash tests. Built identically for the compressed and uncompressed
     variants so only the FlateDecode wrapping differs. *)
  val refContent =
    [ Page.text { x = 72.0, y = 720.0, font = Afm.Helvetica, size = 24.0,
                  text = "Hello, World!" },
      Page.line { x1 = 72.0, y1 = 708.0, x2 = 540.0, y2 = 708.0, width = 1.0 },
      Page.rect { x = 72.0, y = 600.0, w = 468.0, h = 90.0, width = 2.0 } ]

  fun makeRefDoc compress =
    Pdf.doc { compress = compress,
              pages =
                [ Pdf.page { width = 612.0, height = 792.0,
                             content = refContent } ] }
end
