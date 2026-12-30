"""Collects what Wikipedia says happens in films and series, for the search by description in Backrow.
For https://github.com/olejorgenbakken/ojb/issues/433. Needs pyarrow. The articles are the ones that Wikimedia puts at
Hugging Face, CC BY-SA 4.0. Each file is kept in --parts, so a run that stopped goes on where it was."""
import argparse, collections, concurrent.futures, json, pathlib, re, tempfile, time, urllib.error, urllib.request
import pyarrow.compute, pyarrow.parquet
import titles

# A newer one is chosen by hand, since it could look different.
FROM = "https://huggingface.co/%s/wikimedia/structured-wikipedia/%s/693ec78d0facb1bda16ed3356728f184cf2c4c83/%s"
HEADINGS = re.compile(
    r"(plot|synopsis|summary|story|storyline|premise|overview|content|contents|setting|segments|series overview|"
    r"plot summary|plot synopsis|plot overview|(plot|premise|synopsis|setting) and (premise|plot|synopsis|setting|themes))\W*",
    re.I,
)


def text(part):
    """The paragraphs and lists of a part, with the parts in it."""
    if part["type"] in ("paragraph", "list_item"):
        yield part.get("value") or ""
    for inner in part.get("has_parts") or ():
        yield from text(inner)


def told(sections, abstract):
    parts = json.loads(sections or "[]")
    plot = " ".join(line for part in parts if HEADINGS.fullmatch(part.get("name") or "") for line in text(part))
    # The first lines say who made it and often what it is about, and stand alone when there is no part for the plot.
    first = " ".join(line for part in parts[:1] for line in text(part)) or abstract or ""
    return [re.sub(r"\s+", " ", some).strip() for some in (first[:900], plot[:9000])]


def fetch(path, file):
    """Waits as long as it is told to when there have been too many questions, and then asks once more."""
    try:
        urllib.request.urlretrieve(FROM % ("datasets", "resolve", path), file)
    except urllib.error.HTTPError as error:
        if error.code != 429:
            raise
        time.sleep(int(error.headers.get("Retry-After") or 300))
        urllib.request.urlretrieve(FROM % ("datasets", "resolve", path), file)


def read(path, wanted, parts):
    kept = parts / (pathlib.Path(path).stem + ".json")
    if kept.exists():
        return json.loads(kept.read_text())
    found = {}
    with tempfile.TemporaryDirectory(dir=parts) as place:
        file = pathlib.Path(place) / "file"
        fetch(path, file)
        table = pyarrow.parquet.ParquetFile(file)
        for group in range(table.num_row_groups):
            rows = table.read_row_group(group, columns=["name", "main_entity", "abstract", "sections"])
            entity = pyarrow.compute.struct_field(rows["main_entity"], "identifier")
            for row in rows.filter(pyarrow.compute.is_in(entity, pyarrow.array(wanted))).to_pylist():
                found[row["main_entity"]["identifier"]] = [row["name"], *told(row["sections"], row["abstract"])]
    new = kept.with_suffix(".new")
    new.write_text(json.dumps(found, ensure_ascii=False))
    new.rename(kept)
    return found


def main():
    a = argparse.ArgumentParser(description=__doc__)
    a.add_argument("--wikidata", type=pathlib.Path, required=True, help="directory for the answers from Wikidata")
    a.add_argument("--parts", type=pathlib.Path, required=True, help="directory for what is read from each file")
    a.add_argument("--out", type=pathlib.Path, required=True, help="the file to write, a title on each line")
    a.add_argument("--least", type=int, required=True, help="least number of languages with an article")
    options = a.parse_args()
    for place in (options.wikidata, options.parts):
        place.mkdir(parents=True, exist_ok=True)
    known = titles.titles(options.least, options.wikidata)
    years = {}
    ask = "SELECT ?i (MIN(YEAR(?d)) AS ?y) WHERE { VALUES ?i { %s } VALUES ?p { wdt:P577 wdt:P580 } ?i ?p ?d } GROUP BY ?i"
    for row in titles.many(known, ask, options.wikidata):
        if "y" in row:
            years[row["i"]] = int(row["y"])
    with urllib.request.urlopen(FROM % ("api/datasets", "tree", "enwiki/data?limit=1000")) as answer:
        files = [file["path"] for file in json.load(answer)]
    articles = {}
    with concurrent.futures.ThreadPoolExecutor(2) as pool:
        for some in pool.map(lambda path: read(path, sorted(known), options.parts), files):
            articles |= some
    empty = collections.Counter()
    with options.out.open("w") as out:
        # The most widespread first, as in `known`.
        for item, (languages, kind, numbers) in known.items():
            name, first, plot = articles.get(item, ("", "", ""))
            empty["no article" if not name else "no plot" if not plot else "plot"] += 1
            if first or plot:
                row = {"name": name, "kind": kind, "imdb": sorted(numbers)[0], "year": years.get(item)}
                row |= {"languages": languages, "first": first, "plot": plot}
                out.write(json.dumps(row, ensure_ascii=False) + "\n")
    print(dict(empty))


if __name__ == "__main__":
    main()
