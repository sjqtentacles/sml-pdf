(* pdf.sml -- see pdf.sig.

   A PDF document is serialized as:

     - a header  ("%PDF-1.7" + a binary comment so tools treat it as binary),
     - a body of indirect objects (catalog, page tree, font dictionaries, page
       objects, content streams), each recorded at a known byte offset,
     - a classic cross-reference table listing those offsets,
     - a trailer naming the root catalog and the startxref offset, then %%EOF.

   Every numeric literal is formatted with a fixed, compiler-independent
   real-to-string routine, and there are no timestamps or random IDs, so the
   byte stream is identical on every run and on both MLton and Poly/ML. *)

structure Op =
struct
  datatype cmd =
      Text of { x : real, y : real, font : Afm.font, size : real, text : string }
    | Line of { x1 : real, y1 : real, x2 : real, y2 : real, width : real }
    | Rect of { x : real, y : real, w : real, h : real, width : real }
    | FillRect of { x : real, y : real, w : real, h : real }
    | Polyline of { points : (real * real) list, width : real, close : bool }
end

structure Page :> PAGE where type cmd = Op.cmd =
struct
  type cmd = Op.cmd
  fun text r = Op.Text r
  fun line r = Op.Line r
  fun rect r = Op.Rect r
  fun fillRect r = Op.FillRect r
  fun polyline r = Op.Polyline r
end

structure Pdf :> PDF where type cmd = Op.cmd =
struct
  type cmd = Op.cmd
  type page = { width : real, height : real, content : cmd list }
  type doc = { pages : page list, compress : bool }

  exception Invalid of string

  fun page (r : page) = r
  fun doc (r : doc) = r

  (* DEFLATE level used for FlateDecode content streams. *)
  val flateLevel = 6

  (* a fixed document /ID (no randomness): the ASCII "sjqtentacles-pdf" in
     hex, used for both array elements. *)
  val fixedId = "73716a74656e7461636c65732d706466"

  (* ---- deterministic numeric formatting ---- *)

  (* Format a real to at most two decimals, trimming trailing zeros, with a
     leading "-" only for negative non-zero values. Independent of the
     compiler's Real.toString and of the size of the default int. *)
  fun fmtReal (r : real) : string =
    let
      val () =
        if Real.isFinite r then ()
        else raise Invalid ("number is not finite: "
                            ^ (if Real.isNan r then "nan"
                               else if r < 0.0 then "-inf" else "inf"))
      val neg = r < 0.0
      val a = Real.abs r
      (* Nearest integer, ties to even. Not Real.round or TO_NEAREST, whose
         results differ between compilers for ties and from 2^52 up. *)
      fun nearest x =
        let
          val n = Real.toLargeInt IEEEReal.TO_NEGINF x
          val frac = x - Real.fromLargeInt n
        in
          if frac < 0.5 orelse (Real.== (frac, 0.5) andalso n mod 2 = 0)
          then n else n + 1
        end
      (* from 2^52 up a real has no fraction, and scaling could overflow *)
      val scaled = if a >= 4503599627370496.0 then nearest a * 100
                   else nearest (a * 100.0)
      val ip = scaled div 100
      val fp = scaled mod 100
      val body =
        if fp = 0 then LargeInt.toString ip
        else
          let
            val two = StringCvt.padLeft #"0" 2 (LargeInt.toString fp)
            val trimmed =
              if String.sub (two, 1) = #"0"
              then String.substring (two, 0, 1)
              else two
          in
            LargeInt.toString ip ^ "." ^ trimmed
          end
    in
      if neg andalso scaled <> 0 then "-" ^ body else body
    end

  (* Escape a literal string for a PDF "( ... )" string object. *)
  fun escapeText s =
    String.translate
      (fn #"\\" => "\\\\"
        | #"(" => "\\("
        | #")" => "\\)"
        | #"\r" => "\\r"
        | #"\n" => "\\n"
        | c => String.str c)
      s

  (* ---- font collection ---- *)

  fun fontsOfCmd cmd =
    case cmd of Op.Text { font, ... } => [font] | _ => []

  (* distinct fonts across the whole document, in first-appearance order *)
  fun collectFonts (pages : page list) =
    let
      fun addUnique (f, acc) =
        if List.exists (fn g => g = f) acc then acc else acc @ [f]
      val all =
        List.concat
          (List.map
             (fn p => List.concat (List.map fontsOfCmd (#content p)))
             pages)
    in
      List.foldl addUnique [] all
    end

  (* ---- content stream rendering ---- *)

  fun renderCmd fontResName cmd =
    case cmd of
        Op.Text { x, y, font, size, text } =>
          "BT\n/" ^ fontResName font ^ " " ^ fmtReal size ^ " Tf\n"
          ^ fmtReal x ^ " " ^ fmtReal y ^ " Td\n"
          ^ "(" ^ escapeText text ^ ") Tj\nET\n"
      | Op.Line { x1, y1, x2, y2, width } =>
          fmtReal width ^ " w\n"
          ^ fmtReal x1 ^ " " ^ fmtReal y1 ^ " m\n"
          ^ fmtReal x2 ^ " " ^ fmtReal y2 ^ " l\nS\n"
      | Op.Rect { x, y, w, h, width } =>
          fmtReal width ^ " w\n"
          ^ fmtReal x ^ " " ^ fmtReal y ^ " " ^ fmtReal w ^ " " ^ fmtReal h
          ^ " re\nS\n"
      | Op.FillRect { x, y, w, h } =>
          fmtReal x ^ " " ^ fmtReal y ^ " " ^ fmtReal w ^ " " ^ fmtReal h
          ^ " re\nf\n"
      | Op.Polyline { points, width, close } =>
          (case points of
               [] => ""
             | (x0, y0) :: rest =>
                 fmtReal width ^ " w\n"
                 ^ fmtReal x0 ^ " " ^ fmtReal y0 ^ " m\n"
                 ^ String.concat
                     (List.map
                        (fn (px, py) => fmtReal px ^ " " ^ fmtReal py ^ " l\n")
                        rest)
                 ^ (if close then "s\n" else "S\n"))

  (* ---- serialization ---- *)

  val header = "%PDF-1.7\n%\226\227\207\211\n"

  fun pad10 i = StringCvt.padLeft #"0" 10 (Int.toString i)

  fun toBytes ({ pages, compress } : doc) : Word8Vector.vector =
    let
      val fontList = collectFonts pages
      val nFonts = List.length fontList
      val nPages = List.length pages

      (* 1-based index of a font within fontList *)
      fun fontIndex f =
        let
          fun go (_, []) = 1   (* unreachable: f is always present *)
            | go (i, g :: gs) = if g = f then i else go (i + 1, gs)
        in go (1, fontList) end
      fun fontResName f = "F" ^ Int.toString (fontIndex f)

      (* object numbering *)
      fun fontObjNum j = 2 + j                       (* j is 1-based *)
      fun pageObjNum i = 3 + nFonts + 2 * i          (* i is 0-based *)
      fun contentObjNum i = pageObjNum i + 1
      val nObjs = 2 + nFonts + 2 * nPages

      (* object bodies *)
      val catalogBody = "<< /Type /Catalog /Pages 2 0 R >>"

      val pagesBody =
        let
          val kids =
            String.concatWith " "
              (List.tabulate (nPages, fn i => Int.toString (pageObjNum i) ^ " 0 R"))
        in
          "<< /Type /Pages /Kids [" ^ kids ^ "] /Count "
          ^ Int.toString nPages ^ " >>"
        end

      fun fontBody f =
        let
          val enc =
            case f of
                Afm.Symbol => ""
              | Afm.ZapfDingbats => ""
              | _ => " /Encoding /WinAnsiEncoding"
        in
          "<< /Type /Font /Subtype /Type1 /BaseFont /"
          ^ Afm.baseFontName f ^ enc ^ " >>"
        end

      fun fontResources () =
        String.concatWith " "
          (List.tabulate
             (nFonts,
              fn j0 =>
                let val f = List.nth (fontList, j0)
                in "/" ^ fontResName f ^ " " ^ Int.toString (fontObjNum (j0 + 1)) ^ " 0 R"
                end))

      fun pageBody i =
        let
          val { width, height, ... } = List.nth (pages, i)
        in
          "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 "
          ^ fmtReal width ^ " " ^ fmtReal height ^ "]"
          ^ " /Resources << /Font << " ^ fontResources () ^ " >> >>"
          ^ " /Contents " ^ Int.toString (contentObjNum i) ^ " 0 R >>"
        end

      fun contentBody i =
        let
          val { content, ... } = List.nth (pages, i)
          val rendered =
            String.concat (List.map (renderCmd fontResName) content)
          val (data, filter) =
            if compress
            then (Zlib.deflateZlib { level = flateLevel } rendered,
                  " /Filter /FlateDecode")
            else (rendered, "")
        in
          "<< /Length " ^ Int.toString (String.size data) ^ filter ^ " >>\n"
          ^ "stream\n" ^ data ^ "\nendstream"
        end

      (* (objnum, inner body) in ascending object-number order *)
      val objs : (int * string) list =
        [ (1, catalogBody), (2, pagesBody) ]
        @ List.tabulate
            (nFonts, fn j0 => (fontObjNum (j0 + 1), fontBody (List.nth (fontList, j0))))
        @ List.concat
            (List.tabulate
               (nPages,
                fn i => [ (pageObjNum i, pageBody i),
                          (contentObjNum i, contentBody i) ]))

      fun wrap (num, body) = Int.toString num ^ " 0 obj\n" ^ body ^ "\nendobj\n"

      (* lay objects out, recording each object's byte offset *)
      val (objStringsRev, offsetsRev, total) =
        List.foldl
          (fn ((num, body), (strs, offs, pos)) =>
             let val s = wrap (num, body)
             in (s :: strs, pos :: offs, pos + String.size s) end)
          ([], [], String.size header)
          objs

      val bodyStr = header ^ String.concat (List.rev objStringsRev)
      val offsets = List.rev offsetsRev   (* offset of obj 1, 2, ..., nObjs *)
      val xrefOffset = String.size bodyStr

      val xref =
        "xref\n0 " ^ Int.toString (nObjs + 1) ^ "\n"
        ^ "0000000000 65535 f\r\n"
        ^ String.concat (List.map (fn off => pad10 off ^ " 00000 n\r\n") offsets)

      val trailer =
        "trailer\n<< /Size " ^ Int.toString (nObjs + 1)
        ^ " /Root 1 0 R /ID [<" ^ fixedId ^ "><" ^ fixedId ^ ">] >>\n"
        ^ "startxref\n" ^ Int.toString xrefOffset ^ "\n%%EOF\n"
    in
      Byte.stringToBytes (bodyStr ^ xref ^ trailer)
    end
end
