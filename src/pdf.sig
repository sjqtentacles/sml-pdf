(* pdf.sig

   Pure Standard ML generator for single- and multi-page PDF documents
   (PDF 1.7 / ISO 32000-1). Builds a valid object structure -- catalog, page
   tree, page objects, content streams, font dictionaries -- followed by a
   cross-reference table and trailer, so the output parses in conforming
   readers.

   Two cooperating structures are exposed:

     - `Page` builds content-stream operations (show text, stroke lines and
       rectangles, fill rectangles, stroke polylines). The page coordinate
       system is PDF default user space: origin at the bottom-left corner,
       units of 1 pt (1/72 inch), y increasing upward.

     - `Pdf` assembles pages into a document and serializes it to bytes.

   Text uses the Core-14 base fonts (see `Afm`); their metrics are baked in
   and no font programs are embedded. Content streams may optionally be
   compressed with FlateDecode (zlib / RFC 1950) via the vendored `sml-deflate`.

   Generation is fully deterministic: no timestamps, no random document ID,
   no wall-clock or RNG input. The same document always serializes to the same
   bytes, byte-for-byte, on every run and on both MLton and Poly/ML. *)

(* Page content-stream operations. *)
signature PAGE =
sig
  (* An opaque drawing command, shared with `Pdf` (`Pdf.cmd = Page.cmd`).
     (`op` is a reserved word in SML, so the type is named `cmd`.) *)
  type cmd

  (* Show `text` with `font` at `size` pt, placing the text origin (baseline,
     left edge) at user-space point (x, y). *)
  val text : { x : real, y : real, font : Afm.font, size : real, text : string }
             -> cmd

  (* Stroke a straight line from (x1, y1) to (x2, y2) with the given line
     width (pt). *)
  val line : { x1 : real, y1 : real, x2 : real, y2 : real, width : real } -> cmd

  (* Stroke the outline of an axis-aligned rectangle whose lower-left corner is
     (x, y), with the given size (w, h) and line width (pt). *)
  val rect : { x : real, y : real, w : real, h : real, width : real } -> cmd

  (* Fill an axis-aligned rectangle (lower-left (x, y), size (w, h)) with the
     current fill colour (black). *)
  val fillRect : { x : real, y : real, w : real, h : real } -> cmd

  (* Stroke a connected sequence of line segments through `points`; if `close`
     the path is closed back to the first point. *)
  val polyline : { points : (real * real) list, width : real, close : bool }
                 -> cmd
end

(* Document assembly and serialization. *)
signature PDF =
sig
  (* The page-command type, identical to `Page.cmd`. *)
  type cmd

  (* A single page: its media-box size (pt) and its content operations. *)
  type page

  (* A whole document (a non-empty sequence of pages). *)
  type doc

  (* Raised by `toBytes` when a coordinate, size or width is NaN or infinite,
     which PDF cannot express; the string says which. *)
  exception Invalid of string

  (* Build a page of the given size from a list of content operations. *)
  val page : { width : real, height : real, content : cmd list } -> page

  (* Assemble pages into a document. If `compress`, every content stream is
     emitted as FlateDecode (zlib); otherwise streams are stored verbatim. *)
  val doc : { pages : page list, compress : bool } -> doc

  (* Serialize a document to its raw PDF bytes. Deterministic. Numbers are
     written with at most two decimals. *)
  val toBytes : doc -> Word8Vector.vector
end
