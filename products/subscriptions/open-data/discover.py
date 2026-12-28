"""Measures connections across kinds in Wikidata, on the best known public titles only.
Written by adviser-models, for https://github.com/olejorgenbakken/ojb/issues/145. Run by .github/workflows/open-data.yml.
About 150 questions with a pause between them, some ten minutes. Needs no packages.
Hosts: query.wikidata.org and musicbrainz.org. Sends no title from anybody's diary."""
import collections, itertools, json, random, re, sys, time, urllib.error, urllib.parse, urllib.request
AGENT = {"User-Agent": "metadata-research/1 (python-urllib)"}  # generic, says nothing about who asks
P = {  # number: (name it should have, what is said about it)
 "P57": ("director", "directed"), "P170": ("creator", "created"), "P58": ("screenwriter", "wrote"), "P161": ("cast member", "is in"),
 "P725": ("voice actor", "is a voice in"), "P86": ("composer", "made the music for"), "P175": ("performer", "performs in"), "P162": ("producer", "produced"),
 "P287": ("designed by", "designed"), "P178": ("developer", "developed"), "P272": ("production company", "produced"),
 "P144": ("based on", "is based on"), "P941": ("inspired by", "is inspired by"), "P179": ("part of the series", "is part of"),
 "P8345": ("media franchise", "belongs to"), "P1434": ("takes place in fictional universe", "is set in"),
 "P840": ("narrative location", "is set in"), "P915": ("filming location", "was filmed in"), "P166": ("award received", "won"), "P737": ("influenced by", "is influenced by"),
 "P406": ("soundtrack release", "has the album"), "P942": ("theme music", "has the theme"),
 "P463": ("member of", "is a member of"), "P527": ("has part(s)", "has the member"),
 "P345": ("IMDb ID", ""), "P8013": ("Trakt.tv ID", ""), "P4947": ("TMDB movie ID", ""), "P4985": ("TMDB person ID", ""), "P434": ("MusicBrainz artist ID", ""),
 "P436": ("MusicBrainz release group ID", ""), "P2850": ("Apple Music artist ID", "")}
PEOPLE = "P57 P170 P58 P161 P725 P86 P175 P162 P287".split()
WORKS = "P144 P941 P8345 P1434 P179".split()
NOISE = "P272 P178 P840 P915 P166".split()
TITLE = PEOPLE + WORKS + NOISE + "P406 P942 P345 P8013 P4947".split()
KINDS = {"film": ("wd:Q11424", 45), "series": ("wd:Q5398426", 30), "game": ("wd:Q7889", 25)}
asked = 0
def get(url):
    global asked
    for wait in (1.5, 15, 60, 90, 120):
        time.sleep(wait); asked += 1
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers=AGENT), timeout=70) as r: return json.load(r)
        except (OSError, ValueError) as e:
            error = e
            if isinstance(e, urllib.error.HTTPError) and e.headers.get("Retry-After", "").isdigit(): time.sleep(min(int(e.headers["Retry-After"]), 300))
    if "wikidata" in url: sys.exit(f"Wikidata did not answer, and the numbers would be wrong without it: {error}\n{url[:200]}")
    print("FAILED", url[:200], error); return None
def ask(q):
    r = get("https://query.wikidata.org/sparql?" + urllib.parse.urlencode({"query": q, "format": "json"}))
    short = lambda v: re.sub(r"^http://www\.wikidata\.org/(entity|prop/direct)/", "", v)
    return [{k: short(v["value"]) for k, v in b.items()} for b in r["results"]["bindings"]] if r else []
def batches(ids, n): ids = sorted(ids); return [ids[i:i + n] for i in range(0, len(ids), n)]
def facts(ids, props, n=60):
    out = collections.defaultdict(lambda: collections.defaultdict(set))
    for some in batches(ids, n):
        for r in ask("SELECT ?i ?p ?v WHERE { VALUES ?i { %s } VALUES ?p { %s } ?i ?p ?v }" % (" ".join("wd:" + i for i in some), " ".join("wdt:" + p for p in props))):
            out[r["i"]][r["p"]].add(r["v"])
    return out
def names(ids):
    return {r["i"]: r["l"] for some in batches(ids, 200) for r in ask('SELECT ?i ?l WHERE { VALUES ?i { %s } ?i rdfs:label ?l FILTER(LANG(?l) = "en") }' % " ".join("wd:" + i for i in some))}
def words(s): return {w for w in re.findall(r"\w+", s.lower()) if len(w) > 3}
def main():
    print("# 1. Do the numbers mean what we think")
    real = {r["i"]: r["l"] for r in ask('SELECT ?i ?l WHERE { VALUES ?i { %s } ?i rdfs:label ?l FILTER(LANG(?l) = "en") }' % " ".join("wd:" + p for p in P))}
    for p, (name, _) in P.items():
        if real.get(p, "").lower() != name.lower(): print("  ", p, "expected", repr(name), "got", repr(real.get(p)))
    print("# 2. The sample, the best known by number of languages")
    known = {}
    for kind, (q, least) in KINDS.items():
        for r in ask("SELECT DISTINCT ?i ?s WHERE { ?i wdt:P31 %s ; wikibase:sitelinks ?s FILTER(?s >= %d) } ORDER BY DESC(?s) LIMIT 500" % (q, least)): known.setdefault(r["i"], kind)
    for r in ask("SELECT DISTINCT ?i ?s WHERE { ?i wdt:P2850 ?a ; wdt:P434 ?m ; wikibase:sitelinks ?s FILTER(?s >= 70) } ORDER BY DESC(?s) LIMIT 800"): known.setdefault(r["i"], "artist")
    by = collections.defaultdict(list)
    for i, k in sorted(known.items()): by[k].append(i)
    print("  ", {k: len(v) for k, v in by.items()})
    titles = [i for i, k in known.items() if k != "artist"]; F = facts(titles, TITLE)
    print("# 3. How well it is filled in: share of the sample that has it, and how many on average")
    for p in TITLE: print(f"   {p:6}{P[p][0]:36}", "  ".join(f"{k} {sum(bool(F[i][p]) for i in by[k]) / max(1, len(by[k])):4.0%} ({sum(len(F[i][p]) for i in by[k]) / max(1, len(by[k])):.1f})" for k in KINDS))
    A = facts(by["artist"], ["P463", "P527"], 150)
    print("# 4. Who ties kinds together")
    same = collections.defaultdict(set)   # a person or band is the same music as its members
    for a in by["artist"]:
        same[a].add(a)
        for b in A[a]["P527"] | A[a]["P463"]: same[b].add(a)
    albums = {al: i for i in titles for al in F[i]["P406"]}; AL = facts(albums, ["P175", "P436"], 150) if albums else {}
    ends = collections.defaultdict(set)   # middle: (title or artist, relation)
    for i in titles:
        for p in PEOPLE + WORKS:
            for v in F[i][p]: ends[v].add((i, p))
        for al in F[i]["P406"]:
            for v in AL[al]["P175"]: ends[v].add((i, "P406"))
    for m, arts in same.items():
        if m in ends: ends[m] |= {(a, "music") for a in arts}
    middle = {m for m, e in ends.items() if len({known[i] for i, _ in e}) > 1}
    works = {r["x"]: int(r["n"]) for some in batches(middle, 40) for r in ask("SELECT ?x (COUNT(DISTINCT ?w) AS ?n) WHERE { VALUES ?x { %s } VALUES ?p { %s } ?w ?p ?x } GROUP BY ?x" % (" ".join("wd:" + m for m in some), " ".join("wdt:" + p for p in PEOPLE + WORKS)))}
    N = names(set(known) | middle)
    def found(own, most=150):
        out, had = [], set()
        for m in middle:
            if works.get(m, 0) > most: continue
            here = [(i, p) for i, p in ends[m] if i in own]
            for (a, p), (b, q) in itertools.combinations(sorted(here), 2):
                ka, kb = known[a], known[b]; screen = {"film", "series"}
                if a == b or ka == kb or {ka, kb} == screen: continue                         # it must cross kinds
                if words(N.get(a, "")) & words(N.get(b, "")): continue                        # the same name is no surprise
                if p in WORKS and q in WORKS and p != q and "P144" not in (p, q): continue
                if (m, a, b) not in had: had.add((m, a, b)); out.append((m, a, p, b, q))         # voice and cast are one
        return out
    def say(f):
        m, a, p, b, q = f; n = lambda i: N.get(i, i)
        part = lambda i, r: (f"is behind the music of {n(i)}" if i != m else "is the artist") if r == "music" else f"{'is on the music for' if r == 'P406' else P[r][1]} {n(i)} ({known[i]})"
        return f"{n(m)}: {part(a, p)}, {part(b, q)}   [{works.get(m, 0)} works]"
    everything = found(set(known)); print("   middles that cross kinds:", len(middle), " connections in the whole sample:", len(everything))
    print("   by relation:", collections.Counter("-".join(sorted((p, q))) for _, _, p, _, q in everything).most_common(14))
    print("   without the limit on works:", len(found(set(known), 10**9)))
    print("# 5. Made-up diaries from the sample, 30 of each size")
    # The artists are the 10 to 40 a person taps in a grid, and not a history of what was played.
    for size in ((195, 105, 60, 40), (28, 14, 8, 10)):
        print("  ", sum(size), "titles and artists")
        rows, extra = [], []
        for s in range(30):
            r = random.Random(s); own = set()
            for k, n in zip(("film", "series", "game", "artist"), size): own |= set(r.sample(by[k], min(n, len(by[k]))))
            f = found(own); rows.append((len(f), len({x[0] for x in f}))); extra.append(len({x[0] for x in everything if ((x[1] in own) + (x[3] in own)) == 1}))
        for j, w in ((0, "connections"), (1, "different people or works behind them")): v = sorted(x[j] for x in rows); print("     ", w, "least", v[0], "median", v[15], "most", v[-1])
        print("      people or works with one end in the diary, and the other among the best known outside it: median", sorted(extra)[15])
    print("# 6. Thirty of them, to be read by a person: is it true, and is it a surprise")
    for f in random.Random(1).sample(everything, min(30, len(everything))): print("  ", say(f))
    print("# 7. Are people known by ID"); M = facts(middle, ["P345", "P4985", "P434", "P2850"], 150)
    for p in ("P345", "P4985", "P434", "P2850"): print(f"   {P[p][0]:28}{sum(bool(M[m][p]) for m in middle) / max(1, len(middle)):4.0%}")
    for p in ("P345", "P434", "P2850"):
        c = collections.Counter(v for m in middle for v in M[m][p]); print("   the same", P[p][0], "on two items:", sum(n > 1 for n in c.values()), " more than one on an item:", sum(len(M[m][p]) > 1 for m in middle))
    print("# 8. Ten examples, by name since they are well known. What Wikidata says")
    for person, title in EXAMPLES:
        r = ask('SELECT DISTINCT ?p ?q WHERE { ?t rdfs:label "%s"@en . ?x rdfs:label "%s"@en . ?t ?p ?x . FILTER(STRSTARTS(STR(?p), "http://www.wikidata.org/prop/direct/")) OPTIONAL { ?x wdt:P463 ?q } } LIMIT 20' % (title, person))
        print("  ", person, "|", title, "|", sorted({P.get(x["p"], (x["p"],))[0] for x in r}) or "NOT THERE")
    print("# 9. MusicBrainz: do soundtracks know their film")
    some = [(i, v) for i in by["film"][:400] for v in F[i]["P406"]][:15]
    hit = 0
    for i, al in some:
        g = next(iter(AL[al]["P436"]), None); r = g and get(f"https://musicbrainz.org/ws/2/release-group/{g}?inc=url-rels+artist-credits&fmt=json")
        links = [x["url"]["resource"] for x in (r or {}).get("relations", []) if "url" in x]; hit += any("imdb.com" in l or "wikidata.org" in l for l in links)
    print("   albums tried", len(some), "with a link to IMDb or Wikidata", hit); print("# Questions asked:", asked)
EXAMPLES = [("Trent Reznor", "The Social Network"), ("Trent Reznor", "Quake"), ("Jonny Greenwood", "There Will Be Blood"), ("Daft Punk", "Tron: Legacy"), ("Mica Levi", "Under the Skin"),
 ("Gustavo Santaolalla", "The Last of Us"), ("Keanu Reeves", "Cyberpunk 2077"), ("Mads Mikkelsen", "Death Stranding"), ("David Bowie", "The Prestige"), ("David Bowie", "Omikron: The Nomad Soul"),
 ("Hildur Guðnadóttir", "Battlefield 2042"), ("Hildur Guðnadóttir", "Chernobyl"), ("Roadside Picnic", "Stalker"), ("Roadside Picnic", "S.T.A.L.K.E.R.: Shadow of Chernobyl"), ("Heart of Darkness", "Spec Ops: The Line"), ("Heart of Darkness", "Apocalypse Now")]
if __name__ == "__main__": main()
