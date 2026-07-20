import gleeunit/should
import starfuzz/phonetic

pub fn soundex_test() {
  phonetic.soundex("Washington") |> should.equal("W252")
  phonetic.soundex("Lee") |> should.equal("L000")
  phonetic.soundex("Gutierrez") |> should.equal("G362")
  phonetic.soundex("Pfister") |> should.equal("P236")
  phonetic.soundex("Jackson") |> should.equal("J250")
  phonetic.soundex("Tymczak") |> should.equal("T522")
  phonetic.soundex("Ashcroft") |> should.equal("A261")
  phonetic.soundex("Robert") |> should.equal("R163")
  phonetic.soundex("Rupert") |> should.equal("R163")
  phonetic.soundex("") |> should.equal("")
}

pub fn same_soundex_test() {
  phonetic.same_soundex("Robert", "Rupert") |> should.equal(True)
  phonetic.same_soundex("Robert", "Rubin") |> should.equal(False)
  phonetic.same_soundex("", "") |> should.equal(True)
}
