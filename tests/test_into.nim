import std/[strutils, random]
import nbrotli

proc lcgBytes(n: int; seed: uint32): seq[byte] =
  var x = seed
  result = newSeq[byte](n)
  for i in 0 ..< n:
    x = x * 1664525'u32 + 1013904223'u32
    result[i] = byte((x shr 24) mod 256)

let corpora: seq[seq[byte]] = @[
  @[],
  @[byte('x')],
  cast[seq[byte]]("hello world".repeat(1000)),
  lcgBytes(100_000, 42),
  cast[seq[byte]]("abcdefgh".repeat(50_000)),
]

var scratch: seq[byte] = @[]
for data in corpora:
  # store encode: into vs returning
  let encOld = compressStore(data)
  let n1 = compressStoreInto(data, scratch)
  doAssert scratch == encOld
  doAssert n1 == scratch.len
  # decode: into vs returning (borrowed path)
  var dec: seq[byte] = @[]
  let n2 = decompressInto(encOld, dec)
  doAssert dec == data
  doAssert n2 == dec.len
  doAssert BrotliDecompress(encOld) == data
  doAssert BrotliDecompressBorrowed(encOld) == data
  # reuse: second call into same scratch (capacity retained, len reset)
  let capBefore = scratch.capacity
  let enc2 = compressStore(data)
  discard compressStoreInto(data, scratch)
  doAssert scratch == enc2
  doAssert scratch.capacity >= capBefore or data.len == 0
  var dec2: seq[byte] = dec
  discard decompressInto(encOld, dec2)
  doAssert dec2 == data

# string overloads still work
doAssert decompress(compressStore("abc".repeat(200))) == "abc".repeat(200)
echo "nbrotli into check OK"
