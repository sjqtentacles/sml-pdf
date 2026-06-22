(* test_determinism.sml -- the same document always serializes to the same
   bytes, for both the uncompressed and the FlateDecode-compressed variants;
   compression actually wraps the stream and stays deterministic. *)

structure DeterminismTests =
struct
  open Support

  fun run () =
    let
      val _ = Harness.section "uncompressed serialization is deterministic"
      val a1 = Pdf.toBytes (makeRefDoc false)
      val a2 = Pdf.toBytes (makeRefDoc false)
      val () = checkBytesEq "toBytes twice is byte-identical (uncompressed)" (a1, a2)
      val () = Harness.checkString "same FNV-1a hash on re-encode" (hashHex a1, hashHex a2)

      val _ = Harness.section "FlateDecode-compressed serialization is deterministic"
      val c1 = Pdf.toBytes (makeRefDoc true)
      val c2 = Pdf.toBytes (makeRefDoc true)
      val () = checkBytesEq "toBytes twice is byte-identical (compressed)" (c1, c2)

      val _ = Harness.section "compression is applied and well-formed"
      val () = Harness.check "compressed marks /Filter /FlateDecode"
                 (Option.isSome (findStr (c1, "/Filter /FlateDecode")))
      val () = Harness.check "uncompressed does NOT mark /FlateDecode"
                 (not (Option.isSome (findStr (a1, "/FlateDecode"))))
      val () = Harness.check "compressed PDF still starts with %PDF-1."
                 (substr (c1, 0, 7) = "%PDF-1.")
      val () = Harness.check "compressed PDF still has a trailer"
                 (Option.isSome (findStr (c1, "trailer")))
      (* the compressed text stream must NOT contain the cleartext literal *)
      val () = Harness.check "compressed stream hides the cleartext"
                 (not (Option.isSome (findStr (c1, "(Hello, World!) Tj"))))
      (* round-trip: inflating the compressed content stream recovers the
         uncompressed operators (verifies FlateDecode is real zlib data) *)
      val _ = Harness.section "compressed stream inflates back via sml-deflate"
      val streamStart = valOf (findStr (c1, "stream\n"))
      val dataLo = streamStart + String.size "stream\n"
      val endStream = valOf (findStr (c1, "\nendstream"))
      val body = substr (c1, dataLo, endStream)
      val () = Harness.check "Zlib.inflateZlib recovers content"
                 (case Zlib.inflateZlib body of
                      SOME s => String.isSubstring "(Hello, World!) Tj" s
                    | NONE => false)
    in
      ()
    end
end
