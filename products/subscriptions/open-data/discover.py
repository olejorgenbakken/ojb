"""Measures connections across kinds in Wikidata, on public titles only: the best known, and some drawn at random.
Written by adviser-models, for https://github.com/olejorgenbakken/ojb/issues/145. Run by .github/workflows/open-data.yml.
About 500 questions with a pause between them, some half an hour. Needs no packages.
Hosts: query.wikidata.org, musicbrainz.org and api.listenbrainz.org. Sends no title from anybody's diary."""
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
KINDS = {"film": "wd:Q11424", "series": "wd:Q5398426", "game": "wd:Q7889"}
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
    out = {}   # many names are only there "for all languages", and English wins when both are
    for some in batches(ids, 200):
        for r in ask('SELECT ?i ?l (LANG(?l) AS ?g) WHERE { VALUES ?i { %s } ?i rdfs:label ?l FILTER(LANG(?l) IN ("en", "mul")) }' % " ".join("wd:" + i for i in some)):
            if r["g"] == "en" or r["i"] not in out: out[r["i"]] = r["l"]
    return out
def listened():
    """The artists people listen to most, by their number at MusicBrainz."""
    out = []
    for offset in range(0, 1000, 100):
        r = get(f"https://api.listenbrainz.org/1/stats/sitewide/artists?range=all_time&count=100&offset={offset}")
        some = (r or {}).get("payload", {}).get("artists", [])
        if not offset: print("   ListenBrainz says of each artist:", sorted(some[0]) if some else "nothing")
        out += [a["artist_mbid"] for a in some if a.get("artist_mbid")]
    if not out: sys.exit("ListenBrainz gave no artists, and the numbers would be wrong without them")
    return list(dict.fromkeys(out))
def words(s): return {w for w in re.findall(r"\w+", s.lower()) if len(w) > 3}
def main():
    print("# 1. Do the numbers mean what we think")
    real = names(P)
    for p, (name, _) in P.items():
        if real.get(p, "").lower() != name.lower(): print("  ", p, "expected", repr(name), "got", repr(real.get(p)))
    print("# 2. The sample: 500 best known by number of languages, 500 drawn among the rest with 15 languages or more, and the artists people listen to")
    known, best, drawn = {}, collections.defaultdict(list), collections.defaultdict(list)
    for kind, q in KINDS.items():
        all_of = [r["i"] for r in sorted(ask("SELECT DISTINCT ?i ?s WHERE { ?i wdt:P31 %s ; wikibase:sitelinks ?s FILTER(?s >= 15) }" % q), key=lambda r: (-int(r["s"]), r["i"])) if r["i"] not in known]
        best[kind] = sorted(all_of[:500]); drawn[kind] = sorted(random.Random(2).sample(all_of[500:], min(500, len(all_of[500:]))))
        known |= {i: kind for i in best[kind] + drawn[kind]}; print("  ", kind, "with 15 languages or more:", len(all_of), " best known:", len(best[kind]), " drawn:", len(drawn[kind]))
    heard = listened(); at = {}
    for some in batches(heard, 80):
        for r in ask("SELECT ?i ?m WHERE { VALUES ?m { %s } ?i wdt:P434 ?m }" % " ".join(f'"{m}"' for m in some)): at.setdefault(r["m"], r["i"])
    artists = sorted(dict.fromkeys(at[m] for m in [m for m in heard if m in at][:500])); known |= {i: "artist" for i in artists if i not in known}
    print("   artists asked for:", len(heard), " not in Wikidata:", len(heard) - len(at), " used:", len(artists))
    titles = [i for i, k in known.items() if k != "artist"]; F = facts(titles, TITLE)
    for name, by in (("best known", best), ("drawn", drawn)):
        print("# 3. How well it is filled in,", name + ": share of the sample that has it, and how many on average")
        for p in TITLE: print(f"   {p:6}{P[p][0]:36}", "  ".join(f"{k} {sum(bool(F[i][p]) for i in by[k]) / max(1, len(by[k])):4.0%} ({sum(len(F[i][p]) for i in by[k]) / max(1, len(by[k])):.1f})" for k in KINDS))
    A = facts(artists, ["P463", "P527"], 150)
    print("# 4. Who ties kinds together")
    same = collections.defaultdict(set)   # a person or band is the same music as its members
    for a in artists:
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
    N = names(set(known) | middle); print("   without a name:", len((set(known) | middle) - set(N)), "of", len(set(known) | middle))
    def found(own, most=150):
        out, had = [], set()
        for m in middle:
            if works.get(m, 0) > most: continue
            here = [(i, p) for i, p in ends[m] if i in own]
            for (a, p), (b, q) in itertools.combinations(sorted(here, key=lambda x: (x[0], x[1] in ("P161", "P725"), x[1])), 2):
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
    everything = found(set(known)); top = {i for v in best.values() for i in v} | set(artists)
    actors = lambda f: {f[2], f[4]} <= {"P161", "P725"} and "P161" in (f[2], f[4])   # in both, or in one and a voice in the other
    print("   middles that cross kinds:", len(middle))
    for name, own in (("best known", top), ("best known and drawn", set(known))):
        f = found(own); print("  ", name + ":", len(f), "connections,", len(found(own, 10**9)), "without the limit on works")
        print("      by relation:", collections.Counter("-".join(sorted((x[2], x[4]))) for x in f).most_common(16))
    print("# 5. Made-up diaries, 30 of each size")
    # The artists are the 10 to 40 a person taps in a grid, and not a history of what was played.
    for name, share in (("the best known", 1), ("half of each, the closest to a person", 0.5), ("drawn", 0)):
        for size in ((195, 105, 60, 40), (28, 14, 8, 10)):
            print("  ", name + ":", sum(size), "titles and artists")
            rows = []
            for s in range(30):
                r = random.Random(s); own = set(r.sample(artists, min(size[3], len(artists))))
                for k, n in zip(KINDS, size): own |= set(r.sample(best[k], min(round(n * share), len(best[k])))) | set(r.sample(drawn[k], min(n - round(n * share), len(drawn[k]))))
                f = found(own); out = [x for x in everything if ((x[1] in own) + (x[3] in own)) == 1 and {x[1], x[3]} <= own | top]
                rows.append((len(f), sum(not actors(x) for x in f), len({x[0] for x in f}), len({x[0] for x in out}), len({x[0] for x in out if not actors(x)})))
            for j, w in enumerate(("connections", "connections, without actors in both", "different people or works behind them", "people or works with one end inside, and the other among the best known outside", "the same, without actors in both")):
                v = sorted(x[j] for x in rows); print("     ", w + ": least", v[0], "median", v[15], "most", v[-1], " diaries with none:", v.count(0))
    print("# 6. Thirty of them, to be read by a person: is it true, and is it a surprise")
    for f in random.Random(1).sample(everything, min(30, len(everything))): print("  ", say(f))
    print("# 7. Are people known by ID"); M = facts(middle, ["P345", "P4985", "P434", "P2850"], 150)
    for p in ("P345", "P4985", "P434", "P2850"): print(f"   {P[p][0]:28}{sum(bool(M[m][p]) for m in middle) / max(1, len(middle)):4.0%}")
    for p in ("P345", "P434", "P2850"):
        c = collections.Counter(v for m in middle for v in M[m][p]); print("   the same", P[p][0], "on two items:", sum(n > 1 for n in c.values()), " more than one on an item:", sum(len(M[m][p]) > 1 for m in middle))
    print("# 8. MusicBrainz: do soundtracks know their film or game")
    for kinds in (("film", "series"), ("game",)):
        some = sorted({(i, next(iter(sorted(AL[al]["P436"])))) for i in titles if known[i] in kinds for al in F[i]["P406"] if AL[al]["P436"]}); some = random.Random(3).sample(some, min(50, len(some)))
        hit = tried = 0
        for i, g in some:
            r = get(f"https://musicbrainz.org/ws/2/release-group/{g}?inc=url-rels+artist-credits&fmt=json")
            if r is None: break   # it has been asked five times, so the rest would take hours
            links = [x["url"]["resource"] for x in r.get("relations", []) if "url" in x]; tried += 1; hit += any("imdb.com" in l or "wikidata.org" in l for l in links)
        print("  ", " and ".join(kinds) + ": albums tried", tried, "with a link to IMDb or Wikidata", hit)
    print("# 9. Some examples, by name since they are well known. What Wikidata says")
    called = lambda n: f'"{n}"@en "{n}"@mul'
    for person, title in EXAMPLES:
        r = ask('SELECT DISTINCT ?p WHERE { VALUES ?tl { %s } VALUES ?xl { %s } ?t rdfs:label|skos:altLabel ?tl . ?x rdfs:label|skos:altLabel ?xl . ?t ?p ?x . FILTER(STRSTARTS(STR(?p), "http://www.wikidata.org/prop/direct/")) } LIMIT 20' % (called(title), called(person)))
        print("  ", person, "|", title, "|", sorted({P.get(x["p"], (x["p"],))[0] for x in r}) or "NOT THERE")
    print("# Questions asked:", asked)
EXAMPLES = [("Trent Reznor", "The Social Network"), ("Trent Reznor", "Quake"), ("Jonny Greenwood", "There Will Be Blood"), ("Daft Punk", "Tron: Legacy"), ("Mica Levi", "Under the Skin"),
 ("Gustavo Santaolalla", "The Last of Us"), ("Keanu Reeves", "Cyberpunk 2077"), ("Mads Mikkelsen", "Death Stranding"), ("David Bowie", "The Prestige"), ("David Bowie", "Omikron: The Nomad Soul"),
 ("Hildur Guðnadóttir", "Battlefield 2042"), ("Hildur Guðnadóttir", "Chernobyl"), ("Roadside Picnic", "Stalker"), ("Roadside Picnic", "S.T.A.L.K.E.R.: Shadow of Chernobyl"), ("Heart of Darkness", "Spec Ops: The Line"), ("Heart of Darkness", "Apocalypse Now")]
if __name__ == "__main__": main()
