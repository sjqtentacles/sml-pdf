(* test_structure.sml -- assert the PDF file structure of the canonical
   reference document: header, objects, xref keyword reachable from the
   trailer's startxref offset, object count vs /Size, and a pinned content
   hash. The reference vector (a fixed FNV-1a hash over the bytes) guards
   determinism of the whole pipeline. *)

structure StructureTests =
struct
  open Support

  (* PINNED reference hash of the uncompressed canonical document. Computed
     once the implementation was green and deterministic across MLton and
     Poly/ML. *)
  val pinnedHash = "3f54f61a"

  fun run () =
    let
      val v = Pdf.toBytes (makeRefDoc false)
      val n = Word8Vector.length v

      val _ = Harness.section "PDF header"
      val () = Harness.checkString "starts with %PDF-1." ("%PDF-1.", substr (v, 0, 7))

      val _ = Harness.section "required keywords present"
      val () = Harness.check "contains xref"     (Option.isSome (findStr (v, "xref")))
      val () = Harness.check "contains trailer"  (Option.isSome (findStr (v, "trailer")))
      val () = Harness.check "contains startxref" (Option.isSome (findStr (v, "startxref")))
      val () = Harness.check "ends-marker %%EOF"  (Option.isSome (findStr (v, "%%EOF")))

      val _ = Harness.section "object graph"
      val () = Harness.check "has Catalog"  (Option.isSome (findStr (v, "/Type /Catalog")))
      val () = Harness.check "has Pages"    (Option.isSome (findStr (v, "/Type /Pages")))
      val () = Harness.check "has Page"     (Option.isSome (findStr (v, "/Type /Page")))
      val () = Harness.check "has MediaBox" (Option.isSome (findStr (v, "/MediaBox [0 0 612 792]")))
      val () = Harness.check "has Helvetica font"
                 (Option.isSome (findStr (v, "/BaseFont /Helvetica")))
      val () = Harness.check "shows the text (uncompressed)"
                 (Option.isSome (findStr (v, "(Hello, World!) Tj")))

      (* 5 objects: Catalog, Pages, Font, Page, Contents *)
      val _ = Harness.section "object count vs /Size"
      val nObjs = countStr (v, " 0 obj\n")
      val () = Harness.checkInt "five indirect objects" (5, nObjs)
      val sizeOff = valOf (findStr (v, "/Size "))
      val (sizeVal, _) = parseInt (v, sizeOff + String.size "/Size ")
      val () = Harness.checkInt "/Size = object count + 1" (nObjs + 1, sizeVal)

      val _ = Harness.section "startxref points at the xref keyword"
      val sxOff = valOf (findStr (v, "startxref"))
      val afterKw = skipWs (v, sxOff + String.size "startxref")
      val (xrefOff, _) = parseInt (v, afterKw)
      val () = Harness.check "startxref offset within file" (xrefOff < n)
      val () = Harness.checkString "byte at startxref offset is \"xref\""
                 ("xref", substr (v, xrefOff, xrefOff + 4))
      (* the cross-reference subsection header "0 N" follows the keyword *)
      val afterXref = skipWs (v, xrefOff + 4)
      val (firstObj, _) = parseInt (v, afterXref)
      val () = Harness.checkInt "xref subsection starts at object 0" (0, firstObj)

      val _ = Harness.section "pinned content hash (determinism guard)"
      val () = Harness.checkString "FNV-1a hash matches pinned value"
                 (pinnedHash, hashHex v)
    in
      ()
    end
end
