import json
import sys
import os
import jellyfish
import textdistance

def main():
    script_dir = os.path.dirname(os.path.abspath(__file__))
    vectors_path = os.path.join(script_dir, "test_vectors.json")
    results_path = os.path.join(script_dir, "python_results.json")
    
    with open(vectors_path, "r", encoding="utf-8") as f:
        cases = json.load(f)
        
    results = []
    for case in cases:
        a = case["a"]
        b = case["b"]
        
        # Distance metrics
        lev = jellyfish.levenshtein_distance(a, b)
        osa = int(textdistance.damerau_levenshtein(a, b))
        
        # LCS length
        lcs_str = textdistance.lcsseq(a, b)
        lcs = len(lcs_str) if lcs_str else 0
        
        # Hamming distance (only if lengths are equal)
        ham = None
        if len(a) == len(b):
            ham = jellyfish.hamming_distance(a, b)
            
        # Similarities (handle empty string Jaro quirk in jellyfish)
        if len(a) == 0 and len(b) == 0:
            jaro = 1.0
            jw = 1.0
        else:
            jaro = jellyfish.jaro_similarity(a, b)
            jw = jellyfish.jaro_winkler_similarity(a, b)
        
        # Phonetic
        snd_a = jellyfish.soundex(a)
        snd_b = jellyfish.soundex(b)
        
        # Word Token similarities
        a_tokens = a.split()
        b_tokens = b.split()
        dice = textdistance.sorensen_dice(a_tokens, b_tokens)
        jaccard = textdistance.jaccard(a_tokens, b_tokens)
        cosine = textdistance.cosine(a_tokens, b_tokens)
        
        results.append({
            "a": a,
            "b": b,
            "levenshtein": lev,
            "osa": osa,
            "lcs": lcs,
            "hamming": ham,
            "jaro": jaro,
            "jaro_winkler": jw,
            "soundex_a": snd_a,
            "soundex_b": snd_b,
            "dice": dice,
            "jaccard": jaccard,
            "cosine": cosine
        })
        
    with open(results_path, "w", encoding="utf-8") as f:
        json.dump(results, f, indent=2)

if __name__ == "__main__":
    main()
