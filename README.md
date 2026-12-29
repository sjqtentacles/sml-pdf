# sml-pdf

[![CI](https://github.com/sjqtentacles/sml-pdf/actions/workflows/ci.yml/badge.svg)](https://github.com/sjqtentacles/sml-pdf/actions/workflows/ci.yml)

Pure Standard ML generator for **PDF documents** (PDF 1.7 / ISO 32000-1) — a
catalog, a page tree, page objects, content streams, font dictionaries, a
cross-reference table, and a trailer, so the output parses in conforming
readers (`qpdf --check`, `pdfinfo`, `mutool`, Preview, …). Content streams can
optionally be **FlateDecode**-compressed. No FFI, no C, no external tools: it
runs identically under [MLton](http://mlton.org/) and
[Poly/ML](https://www.polyml.org/), and a document always serializes to the
**same bytes** — no timestamps, no random IDs.

```sml
(* one US-Letter page: a title, an underline, and a box *)
val bytes =
  Pdf.toBytes
    (Pdf.doc
       { compress = true,
         pages =
           [ Pdf.page
               { width = 612.0, height = 792.0,
                 content =
                   [ Page.text { x = 72.0, y = 720.0, font = Afm.Helvetica,
                                 size = 24.0, text = "Hello, World!" },
                     Page.line { x1 = 72.0, y1 = 708.0, x2 = 540.0, y2 = 708.0,
                                 width = 1.0 },
                     Page.rect { x = 72.0, y = 600.0, w = 468.0, h = 90.0,
                                 width = 2.0 } ] } ] })
```

## Install

Using [smlpkg](https://github.com/diku-dk/smlpkg):

```sh
smlpkg add github.com/sjqtentacles/sml-pdf
smlpkg sync
```

Then add the library to your MLB file (it pulls in the vendored `sml-deflate`
for FlateDecode automatically):

```
$(SML_LIB)/basis/basis.mlb
lib/github.com/sjqtentacles/sml-pdf/src/pdf.mlb
```

## Features

- **Document model**: `Pdf.doc` holds a page tree; each `Pdf.page` carries a
  media box (in points, 1/72 inch) and a list of content operations.
- **Content operations** (`Page`): show text, stroke lines, stroke and fill
  rectangles, and stroke open/closed polylines. The coordinate system is PDF
  default user space (origin bottom-left, y up).
- **Core-14 base fonts**: Helvetica (regular/Bold/Oblique/BoldOblique),
  Times (Roman/Bold/Italic/BoldItalic), Courier (regular/Bold/Oblique/
  BoldOblique), Symbol, and ZapfDingbats — referenced by name, **no font
  programs embedded**. Adobe **AFM character-width tables** are baked in as
  data (`Afm.width : font -> char -> int`, units of 1/1000 em).
- **FlateDecode**: content streams are compressed with the vendored
  [`sml-deflate`](https://github.com/sjqtentacles/sml-deflate) (zlib /
  RFC 1950 via `Zlib.deflateZlib`) and marked `/Filter /FlateDecode`;
  uncompressed streams are also available (handy for diffing/debugging).
- **Pure & portable**: byte-identical results on MLton and Poly/ML.

## API

```sml
structure Afm :
sig
  datatype font =
      Helvetica | HelveticaBold | HelveticaOblique | HelveticaBoldOblique
    | TimesRoman | TimesBold | TimesItalic | TimesBoldItalic
    | Courier | CourierBold | CourierOblique | CourierBoldOblique
    | Symbol | ZapfDingbats
  val baseFontName : font -> string
  val width        : font -> char -> int      (* 1/1000 em; 0 outside ASCII *)
  val stringWidth  : font -> string -> int     (* sum of glyph advances *)
end

structure Page :
sig
  type cmd                                      (* = Pdf.cmd; `op` is reserved *)
  val text     : { x:real, y:real, font:Afm.font, size:real, text:string } -> cmd
  val line     : { x1:real, y1:real, x2:real, y2:real, width:real } -> cmd
  val rect     : { x:real, y:real, w:real, h:real, width:real } -> cmd
  val fillRect : { x:real, y:real, w:real, h:real } -> cmd
  val polyline : { points:(real*real) list, width:real, close:bool } -> cmd
end

structure Pdf :
sig
  type cmd                                      (* = Page.cmd *)
  type page
  type doc
  exception Invalid of string                   (* NaN or infinite number *)
  val page    : { width:real, height:real, content:cmd list } -> page
  val doc     : { pages:page list, compress:bool } -> doc
  val toBytes : doc -> Word8Vector.vector
end
```

`compress = true` emits every content stream as FlateDecode; `false` stores
them verbatim. Text is shown with one of the Core-14 base fonts; `Afm.width`
gives the Adobe AFM metrics of each font for character codes 32..126 (for Symbol
and ZapfDingbats, codes in the font's built-in encoding), in glyph-space units of
1/1000 em. Numbers are written with at most two decimals; `toBytes` raises
`Pdf.Invalid` for a NaN or infinite one.

## Build & test

```sh
make test        # MLton: build + run the suite
make test-poly   # Poly/ML: run the suite
make all-tests   # both compilers
make example     # write a one-page bin/hello.pdf and print a deterministic summary
```

Both compilers report `82 passed, 0 failed`. The suite covers the Core-14 AFM
width vectors (e.g. Helvetica `space`=278, `A`=667, `W`=944, `i`=222;
Times-Roman `space`=250, `A`=722; Courier=600), the PDF file structure (header,
object graph, `/MediaBox`, fonts, object count vs `/Size`, and parsing the
trailer's `startxref` offset back to the `xref` keyword), and determinism — the
uncompressed document is pinned to a fixed FNV-1a hash (`3f54f61a`), and both
the uncompressed and FlateDecode variants re-encode byte-for-byte, with the
compressed stream inflating back to the original operators via `sml-deflate`.

## Example

`make example` builds a one-page document (a bold title, body text in a second
font, a stroked line, a stroked rectangle, a filled rectangle, and a polyline),
writes the FlateDecode-compressed file to `bin/hello.pdf`, and prints byte
lengths plus a self-computed FNV-1a hash for both serializations:

```
sml-pdf demo
  page: 612 x 792 pt; fonts: Helvetica-Bold, Times-Roman
  uncompressed: 1045 bytes, fnv1a=cbb38b06
  FlateDecode : 1002 bytes, fnv1a=783308fd
  wrote bin/hello.pdf
```

The resulting `bin/hello.pdf` passes `qpdf --check` ("No syntax or stream
encoding errors found") and opens in any standard PDF viewer.

## Layout

Layout B (vendored dependencies): own sources in `src/` (`afm.sml`,
`pdf.sig`, `pdf.sml`); the dependency tree lives under
`lib/github.com/sjqtentacles/` (`sml-deflate`, which itself vendors
`sml-codec` for CRC-32/Adler-32 in the zlib wrappers), loaded in dependency
order. The vendored trees are byte-identical to their upstreams (`diff -rq`).

## License

MIT — see [LICENSE](LICENSE).
