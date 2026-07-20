import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';

// Resolve directory name
const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

// Import our Gleam compiled JS target files (relative paths)
import * as distance from '../../../build/dev/javascript/starfuzz/starfuzz/distance.mjs';
import * as similarity from '../../../build/dev/javascript/starfuzz/starfuzz/similarity.mjs';
import * as phonetic from '../../../build/dev/javascript/starfuzz/starfuzz/phonetic.mjs';
import { toList } from '../../../build/dev/javascript/starfuzz/gleam.mjs';

const pythonResultsPath = path.join(__dirname, "python_results.json");

function isASCII(str) {
  for (let i = 0; i < str.length; i++) {
    if (str.charCodeAt(i) > 127) return false;
  }
  return true;
}

function main() {
  const pythonResults = JSON.parse(fs.readFileSync(pythonResultsPath, 'utf8'));

  let failures = 0;
  let checks = 0;

  function assertClose(caseNum, alg, actual, expected, tol = 0.00001) {
    checks++;
    if (expected === null) {
      if (actual !== null) {
        console.error(`Case ${caseNum} [${alg}]: Expected null, got ${actual}`);
        failures++;
      }
      return;
    }
    const diff = Math.abs(actual - expected);
    if (diff > tol) {
      console.error(`Case ${caseNum} [${alg}]: Expected close to ${expected}, got ${actual} (diff: ${diff})`);
      failures++;
    }
  }

  function assertEquals(caseNum, alg, actual, expected) {
    checks++;
    if (actual !== expected) {
      console.error(`Case ${caseNum} [${alg}]: Expected ${expected}, got ${actual}`);
      failures++;
    }
  }

  pythonResults.forEach((res, index) => {
    const caseNum = index + 1;
    const a = res.a;
    const b = res.b;
    const ascii = isASCII(a) && isASCII(b);

    console.log(`Verifying Case ${caseNum}...`);

    // 1. Levenshtein Distance (Matches exactly because jellyfish implements grapheme cluster segmenting)
    if (ascii) {
      const gleamLev = distance.levenshtein(a, b);
      assertEquals(caseNum, "levenshtein_distance", gleamLev, res.levenshtein);
    }

    // 2. Levenshtein Similarity
    if (ascii) {
      const gleamLevSim = similarity.levenshtein(a, b);
      const pythonLevSim = res.levenshtein === 0 && a.length === 0 ? 1.0 : (1.0 - res.levenshtein / Math.max(a.length, b.length));
      const expectedLevSim = isNaN(pythonLevSim) ? 1.0 : pythonLevSim;
      assertClose(caseNum, "levenshtein_similarity", gleamLevSim, expectedLevSim);
    }

    // 3. Optimal String Alignment (OSA)
    // Skip if contains non-ASCII because textdistance does not use grapheme clusters.
    if (ascii) {
      const gleamOsa = distance.optimal_string_alignment(a, b);
      assertEquals(caseNum, "osa_distance", gleamOsa, res.osa);
    }

    // 4. Longest Common Subsequence Length (LCS)
    // Skip if contains non-ASCII because textdistance does not use grapheme clusters.
    if (ascii) {
      const gleamLcs = distance.longest_common_subsequence(a, b);
      assertEquals(caseNum, "lcs_length", gleamLcs, res.lcs);
    }

    // 5. Hamming Distance
    // Skip if contains non-ASCII because textdistance/jellyfish throw DifferentLengths on NFD/NFC length mismatches,
    // whereas Gleam correctly normalizes grapheme counts to 4.
    if (ascii) {
      if (res.hamming !== null) {
        const gleamHamRes = distance.hamming(a, b);
        if (gleamHamRes.isOk()) {
          assertEquals(caseNum, "hamming_distance", gleamHamRes[0], res.hamming);
        } else {
          console.error(`Case ${caseNum} [hamming_distance]: Expected Ok(${res.hamming}), got Error`);
          failures++;
        }
      } else {
        const gleamHamRes = distance.hamming(a, b);
        if (gleamHamRes.isOk()) {
          console.error(`Case ${caseNum} [hamming_distance]: Expected Error, got Ok`);
          failures++;
        }
      }
    }

    // 6. Jaro Similarity
    if (ascii) {
      const gleamJaro = similarity.jaro(a, b);
      assertClose(caseNum, "jaro_similarity", gleamJaro, res.jaro);
    }

    // 7. Jaro-Winkler Similarity
    if (ascii) {
      const gleamJW = similarity.jaro_winkler(a, b);
      assertClose(caseNum, "jaro_winkler_similarity", gleamJW, res.jaro_winkler);
    }

    // 8. Soundex Phonetic (Both initial-collapse and H/W vowel separation rules tested in ASCII)
    const gleamSndA = phonetic.soundex(a);
    const gleamSndB = phonetic.soundex(b);
    assertEquals(caseNum, "soundex_a", gleamSndA, res.soundex_a);
    assertEquals(caseNum, "soundex_b", gleamSndB, res.soundex_b);

    // 9. Token Similarities
    const aTokens = a.split(/\s+/).filter(Boolean);
    const bTokens = b.split(/\s+/).filter(Boolean);
    
    const gleamDice = similarity.dice(toList(aTokens), toList(bTokens));
    assertClose(caseNum, "dice_similarity", gleamDice, res.dice);

    const gleamJaccard = similarity.jaccard(toList(aTokens), toList(bTokens));
    assertClose(caseNum, "jaccard_similarity", gleamJaccard, res.jaccard);

    const gleamCosine = similarity.cosine(toList(aTokens), toList(bTokens));
    assertClose(caseNum, "cosine_similarity", gleamCosine, res.cosine);
  });

  console.log(`\nDifferential testing completed: ${checks} checks ran, ${failures} failures.`);
  if (failures > 0) {
    process.exit(1);
  }
}

main();
