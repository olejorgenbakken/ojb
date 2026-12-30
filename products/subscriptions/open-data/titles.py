"""Makes the file from Wikidata that is in Backrow, so that nobody is told which titles a person has.
For https://github.com/olejorgenbakken/ojb/issues/427. CC0, from query.wikidata.org only. Needs no packages.
Every answer is kept in --parts, so a run that stopped goes on where it was. A new file takes a new directory."""
import argparse, collections, datetime, hashlib, json, pathlib, re, sys, time, urllib.error, urllib.parse, urllib.request

AGENT = {"User-Agent": "BackrowData/1.0 (https://backrow.download) python-urllib", "Accept": "application/sparql-results+json"}
# The order is the order of the lists each title has in the file.
FACTS = {"place": "P840", "subject": "P921", "source": "P144", "award": "P166", "period": "P2408"}
# Every subject, award and period that is used, chosen by hand. The rest is left out, since much of it is sensitive, such
# as faith, illness, sexuality and abuse, or is on so few titles that it says nothing. The app uses the names that are
# written there, since it says "About robots" and "Set in the Alps", and a like is saved under the name. "name only" is
# for places and what a title is based on, which are not chosen one by one.
KEPT, NAMES = collections.defaultdict(set), {}
for line in (pathlib.Path(__file__).parent / "titles-kept.txt").read_text().splitlines():
    if line.startswith("# "):
        kind = line[2:]
    else:
        item, name = line.split(" ", 1)
        NAMES[item] = name
        if kind != "name only":
            KEPT[kind].add(item)
STUDIO = "P272"
# Named one by one, because everything under "film" and "television series" also takes in episodes, seasons and games.
KINDS = {
    "films": "Q11424 Q202866 Q24862 Q506240 Q20650540 Q17517379 Q20667187 Q98807719 Q226730 Q93204 Q220898 Q1261214",
    "series": "Q5398426 Q117467246 Q63952888 Q1259759 Q15416 Q526877 Q117467240 Q113687694 Q113671041",
}


def ask(query, parts):
    """One question at a time, with a pause, and never again when the answer is already there."""
    kept = parts / (hashlib.sha256(query.encode()).hexdigest()[:16] + ".json")
    if kept.exists():
        return json.loads(kept.read_text())
    error = None
    for wait in (1.5, 15, 60, 120, 240):
        time.sleep(wait)
        try:
            body = urllib.parse.urlencode({"query": query}).encode()
            request = urllib.request.Request("https://query.wikidata.org/sparql", data=body, headers=AGENT)
            with urllib.request.urlopen(request, timeout=90) as answer:
                # An answer that was cut off is still a 200, and is not JSON.
                found = json.load(answer)["results"]["bindings"]
        except (OSError, ValueError) as failure:
            error = failure
            after = failure.headers.get("Retry-After", "") if isinstance(failure, urllib.error.HTTPError) else ""
            time.sleep(int(after) if after.isdigit() else 0)
            continue
        rows = [{k: v["value"].removeprefix("http://www.wikidata.org/entity/") for k, v in row.items()} for row in found]
        new = kept.with_suffix(".new")
        new.write_text(json.dumps(rows, ensure_ascii=False))
        new.rename(kept)
        return rows
    sys.exit(f"Wikidata did not answer. Run it again to go on from here: {error}\n{query[:200]}")


def many(ids, query, parts, size=400):
    """The same question about many items, some at a time. The order is fixed, so that the parts are found again."""
    ids = sorted(ids)
    for i in range(0, len(ids), size):
        yield from ask(query % " ".join("wd:" + item for item in ids[i : i + size]), parts)


def titles(least, parts):
    """Every film and series with an article in at least this many languages, the most widespread first."""
    found = {}
    for kind, classes in KINDS.items():
        for one in classes.split():
            query = "SELECT ?i ?s ?n WHERE { ?i wdt:P31 wd:%s ; wikibase:sitelinks ?s ; wdt:P345 ?n FILTER(?s >= %d) }"
            for row in ask(query % (one, least), parts):
                if re.fullmatch(r"tt\d+", row["n"]):
                    found.setdefault(row["i"], (int(row["s"]), kind, set()))[2].add(row["n"])
    return dict(sorted(found.items(), key=lambda item: (-item[1][0], item[0])))


def collect(least, parts):
    known = titles(least, parts)
    facts = collections.defaultdict(lambda: collections.defaultdict(set))
    asked = " ".join("wdt:" + p for p in (*FACTS.values(), STUDIO))
    names = {p: name for name, p in FACTS.items()} | {STUDIO: "studio"}
    for row in many(known, "SELECT ?i ?p ?v WHERE { VALUES ?i { %s } VALUES ?p { " + asked + " } ?i ?p ?v }", parts):
        if re.fullmatch(r"Q\d+", row["v"]):  # not the ones that are said to be unknown
            facts[row["i"]][names[row["p"].rsplit("/", 1)[-1]]].add(row["v"])
    # The addresses of those with four titles were looked through on 2026-12-30. Among the smaller ones were some that
    # make pornography, and one with a name somebody had spoiled. Look through the new ones after each run.
    made = collections.Counter(v for of in facts.values() for v in of.pop("studio", ()))
    studios = {v for v, times in made.items() if times >= 4} - KEPT["left out"]
    sites = {}
    for row in many(studios, "SELECT ?i ?u WHERE { VALUES ?i { %s } ?i wdt:P856 ?u }", parts):
        if re.match("https?://", row["u"]):
            sites[row["i"]] = min(row["u"], sites.get(row["i"], row["u"]), key=lambda u: (len(u), u))
    used = collections.Counter((name, v) for of in facts.values() for name, some in of.items() for v in some)
    # What few titles have ties little together. A story is told anew less often than a town is used.
    shared = {v for (name, v), times in used.items() if times >= {"place": 5, "source": 3}.get(name, sys.maxsize)}
    shared -= KEPT["left out"]
    # Real people are left out: what a film is about can be the worst that happened to somebody. So are countries, which
    # come from Trakt, and continents.
    out = "SELECT ?i WHERE { VALUES ?i { %s } VALUES ?c { wd:Q5 wd:Q3624078 wd:Q6256 wd:Q3024240 wd:Q5107 } ?i wdt:P31 ?c }"
    shared -= {row["i"] for row in many(shared, out, parts)}
    labels = {}  # many names are only there "for all languages", and English wins when both are
    query = 'SELECT ?i ?l (LANG(?l) AS ?g) WHERE { VALUES ?i { %s } ?i rdfs:label ?l FILTER(LANG(?l) IN ("en", "mul")) }'
    kept = {v: name for name, some in KEPT.items() for v in some}
    years = {v for of in facts.values() for v in of["period"]}
    for row in many(shared | set(sites) | set(kept) | years, query, parts):
        if row["g"] == "en" or row["i"] not in labels:
            labels[row["i"]] = NAMES.get(row["i"], row["l"])
    decades = {labels[v]: v for v in KEPT["period"]}
    for of in facts.values():
        # A film set in 1944 is set in the 1940s, and the war is a subject also when it is said to be the time.
        of["period"] = {decades.get(re.sub(r"^(1[89]\d)\d$", r"\g<1>0s", labels.get(v, "")), v) for v in of["period"]}
        of["subject"] |= of["period"] & KEPT["subject"]
        for name in FACTS:
            of[name] &= KEPT.get(name, shared)
    return known, facts, labels, {labels[v]: site for v, site in sites.items() if v in labels}


def build(known, facts, labels, sites):
    # Two things with one name are one here, and it is the most used. The most used come first, so that most places in the
    # list are short numbers.
    used = collections.Counter(v for of in facts.values() for name in FACTS for v in of[name] if v in labels)
    order = [v for v, _ in sorted(used.items(), key=lambda item: (-item[1], int(item[0][1:])))]
    names, place = {}, {}
    for v in order:
        place[v] = names.setdefault(labels[v], len(names))
    file = {"made": datetime.date.today().isoformat(), "from": "Wikidata, CC0", "facts": list(FACTS)}
    file["values"], file["sites"] = list(names), sites
    # In the order of how many languages have an article.
    for kind in KINDS:
        file[kind] = []
    for item, (_, kind, numbers) in known.items():
        row = [sorted({place[v] for v in facts[item][name] if v in place}) for name in FACTS]
        while row and not row[-1]:
            row.pop()
        if row:
            file[kind] += [[number, *row] for number in sorted(numbers)]
    return file


def main():
    a = argparse.ArgumentParser(description=__doc__)
    a.add_argument("--parts", type=pathlib.Path, required=True, help="directory for the answers")
    a.add_argument("--out", type=pathlib.Path, required=True, help="the file to write")
    a.add_argument("--least", type=int, required=True, help="least number of languages with an article")
    options = a.parse_args()
    options.parts.mkdir(parents=True, exist_ok=True)
    known, facts, labels, sites = collect(options.least, options.parts)
    file = build(known, facts, labels, sites)
    options.out.write_text(json.dumps(file, ensure_ascii=False, separators=(",", ":")))
    print(*(f"{len(file[kind])} {kind}" for kind in KINDS), f"{len(file['values'])} values", sep=", ")


if __name__ == "__main__":
    main()
