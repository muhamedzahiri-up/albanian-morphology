"""Build the compound inventory from the same MIT-licensed UniParser snapshot.

Usage: python3 scripts/compounds.py sqi_lexemes_N.txt sqi_lexemes_A.txt wordlist.csv
See data/UNIPARSER-LICENSE.txt. Pinned source directory:
https://github.com/timarkh/uniparser-grammar-albanian/tree/28c54799162fe53a16456539411faaa0030323da

The full spelling must be attested. The two-part segmentations and POS rules
are project annotations, not segmentation labels provided by UniParser.
"""
import csv
import re
import sys

from adjectives import LEX_SHA
from expand import ALPHA, DATA, FREQ_SHA, NOUN_SHA, checked

# Limit automatic splits to productive noun heads. A "deriv" tag by itself
# does not distinguish compounding from derivation by an affix.
HEADS = set("""dorë shpirt zemër mendje gojë buzë kokë bark këmbë qime dritë fytyrë
bisht lesh ballë fjalë shtat faqe gjak gjethe hundë jetë lëkurë qafë degë punë fat
gjuhë trup vetull bri farë vesh fletë ujë derë gushë hije besë cipë fije grykë
kockë mjekër pendë sy flokë bukë gjumë sqep tru""".split())
EXCLUDE = {"shtatanëtarësh", "jetëshkrimor", "dorëshkrimor", "punërryeshëm",
           "mendjeshitës", "sylarmë", "sylëshuar"}

# Require an explicit boundary for noun pairs. This avoids treating frequent
# suffixes such as -tar as independent words when matching a dictionary.
NOUN_PAIRS = {
    "hekur": "udhë beton",
    "krye": """qytet ministër ministre fjalë artikull gjykatës gjyqtar diplomat komandant
        redaktor redaktore mjek infermier infermiere inxhinier kuzhinier këshilltar
        prokuror prokurore polic prift trajner trajnere mjeshtër punëtor punëtore
        inspektor titull shkronjë mësues mësuese bashkiak""",
    "vend": """banim lindje ngjarje ndodhje nisje mbërritje takim votim qëndrim pushim
        kalim burim grumbullim prodhim parkim strehim varrim""",
    "pikë": "nisje pyetje takim pamje kalim kontroll mbështetje vështrim çuditje presje",
    "fletë": "dalje hyrje leje porosi pagesë votim thirrje palosje",
    "udhë": "kryq rrëfyes rrëfyese përshkrim tregues",
    "letër": "njoftim këmbim porosi thirrje",
    "punë": "dhënës dhënëse marrës marrëse",
    "gjak": "derdhje dhënës dhënëse marrje rrjedhje",
    "ujë": "matës mbledhës ngrohës",
    "rrugë": "dalje kalim kryq zgjidhje",
    "buzë": "qeshje det",
    "dritë": "hije",
    "jetë": "shkrim gjatësi",
    "fjalë": "formim kryq",
    "dorë": "shkrim heqje shtrëngim",
    "kokë": "dhimbje",
    "lule": "borë dielli dele dimër kumbull vjeshtë",
}


def entries(path, digest, part):
    words = {}
    for block in checked(path, digest).split("-lexeme"):
        fields = dict(re.findall(r"^ (\w+): (.+)$", block, re.M))
        tags = fields.get("gramm", "").split(",")
        if tags[0] != part or {"nonst", "Gheg", "dial", "prop", "surname", "abbr"} & set(tags):
            continue
        if ALPHA.fullmatch(fields["lex"]):
            words.setdefault(fields["lex"], set()).update(tags)
    return words


def build(noun_file, adj_file, frequencies):
    nouns = entries(noun_file, NOUN_SHA, "NOUN")
    adjectives = entries(adj_file, LEX_SHA, "A")
    rows = set()
    for word, tags in adjectives.items():
        if "deriv" not in tags or word in EXCLUDE:
            continue
        for i in range(2, len(word)-1):
            left, right = word[:i], word[i:]
            # flokë is the plural of flok, used here as a combining form.
            if left in HEADS and (left in nouns or left == "flokë") and right in adjectives:
                rows.add((left, right, "ADJ", "uniparser"))
    for left, options in NOUN_PAIRS.items():
        for right in options.split():
            if left in nouns and right in nouns and "deriv" in nouns.get(left+right, set()):
                rows.add((left, right, "N", "uniparser"))

    # Documented in DLI Albanian, vol. 7, lesson 70, p. 182. Also attested
    # in the pinned word list, though not a headword in sqi_lexemes_A.txt.
    # https://fsi-languages.yojik.eu/languages/DLI/Albanian/Volume%2007.pdf#page=188
    corpus = checked(frequencies, FREQ_SHA)
    if not re.search(r"^faqezi\t[1-9]\d*$", corpus, re.M):
        raise ValueError("Missing corpus evidence for faqezi")
    rows.add(("faqe", "zi", "ADJ", "wordlist"))
    with (DATA / "compounds.csv").open("w", newline="", encoding="utf-8") as out:
        writer = csv.writer(out, lineterminator="\n")
        writer.writerow(["left", "right", "category", "evidence"])
        writer.writerows(sorted(rows))
    print(len({a+b for a, b, *_ in rows}), "distinct compounds")


if __name__ == "__main__":
    build(*sys.argv[1:])
