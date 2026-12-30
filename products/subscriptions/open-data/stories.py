"""Makes the file for the search by description in Backrow from what `plots.py` collected.
For https://github.com/olejorgenbakken/ojb/issues/433. Needs numpy, tokenizers and onnxruntime.
The file is made from Wikipedia, so it is CC BY-SA 4.0. `Stories.swift` reads it, and `terms` is the same there."""
import argparse, collections, datetime, json, math, pathlib, re, struct, unicodedata, urllib.parse
import numpy as np

COMMON = set("""the and who his her their with for from has have was are not one man woman film movie where they
them that this into out about but because all""".split())


def terms(text):
    plain = "".join(c for c in unicodedata.normalize("NFD", text.lower()) if unicodedata.category(c) != "Mn")
    return [word for word in (some[:6] for some in re.findall("[a-z]{3,}", plain)) if word not in COMMON]


def pieces(row, most, longest=450):
    """The first lines, and the plot in parts of some sentences. The first lines often say what a series is about
    after who made it, so more of them count when there is no plot."""
    if not row["plot"]:
        return cut(row["first"], longest)[:most]
    return [row["first"][:longest], *cut(row["plot"], longest)[: most - 1]]


def cut(text, longest):
    found, piece = [], ""
    for sentence in re.split(r"(?<=[.!?])\s+", text):
        if piece and len(piece) + len(sentence) > longest:
            found.append(piece)
            piece = ""
        piece = (piece + " " + sentence).strip()
    return [*found, piece]


def meanings(texts, model, vocabulary):
    import onnxruntime, tokenizers
    read = tokenizers.Tokenizer.from_file(str(vocabulary))
    read.no_padding()
    read.enable_truncation(256)
    run = onnxruntime.InferenceSession(str(model))
    made = np.zeros((len(texts), 384), np.float32)
    order = sorted(range(len(texts)), key=lambda i: len(texts[i]))
    for start in range(0, len(order), 32):
        some = order[start : start + 32]
        ids = [one.ids for one in read.encode_batch([texts[i] for i in some])]
        wide = max(map(len, ids))
        words = np.array([one + [0] * (wide - len(one)) for one in ids], np.int64)
        mask = np.array([[1] * len(one) + [0] * (wide - len(one)) for one in ids], np.int64)
        said = run.run(None, {"input_ids": words, "attention_mask": mask, "token_type_ids": np.zeros_like(words)})[0][:, 0]
        made[some] = said / np.linalg.norm(said, axis=1, keepdims=True)
    return made


def number(n):
    made = bytearray()
    while n > 127:
        made.append(n & 127 | 128)
        n >>= 7
    made.append(n)
    return made


def build(rows, parts, made, vocabulary):
    count = [collections.Counter(terms(" ".join((row["name"], row["first"], row["plot"])))) for row in rows]
    among = collections.Counter(term for one in count for term in one)
    where = collections.defaultdict(list)
    for title, one in enumerate(count):
        for term, times in one.items():
            if among[term] > 1:
                where[term].append((title, min(times, 3)))
    words, starts, order = bytearray(), [], sorted(where)
    for term in order:
        starts.append(len(words))
        last = 0
        for title, times in where[term]:
            words += number((title - last) * 3 + times - 1)
            last = title
    middle = made.mean(axis=0)
    head = {
        "made": datetime.date.today().isoformat(),
        "from": "Wikipedia, CC BY-SA 4.0, changed into word counts and numbers",
        "titles": [[r["imdb"], re.sub(r" \([^()]*\)$", "", r["name"]), r["year"], int(r["kind"] == "series")] for r in rows],
        "lengths": [sum(one.values()) for one in count],
        "parts": parts,
        "fame": [round(math.log(row["languages"]), 3) for row in rows],
        "terms": " ".join(order),
        "vocabulary": vocabulary,
        "starts": starts,
        "counts": [len(where[term]) for term in order],
        "words": len(words),
        "middle": [round(float(x), 6) for x in middle],
    }
    head = json.dumps(head, ensure_ascii=False, separators=(",", ":")).encode()
    bits = np.packbits(made > middle, axis=1, bitorder="little").tobytes()
    return b"STORIES1" + struct.pack("<I", len(head)) + head + bytes(words) + bits


def main():
    a = argparse.ArgumentParser(description=__doc__)
    a.add_argument("--plots", type=pathlib.Path, required=True, help="what plots.py wrote")
    a.add_argument("--model", type=pathlib.Path, required=True, help="directory with model.onnx, tokenizer.json and vocab.txt")
    a.add_argument("--meanings", type=pathlib.Path, required=True, help="where the numbers are kept, since they take long to make")
    a.add_argument("--out", type=pathlib.Path, required=True, help="the file to write")
    a.add_argument("--articles", type=pathlib.Path, required=True, help="the list to write of the articles that were used")
    a.add_argument("--titles", type=int, required=True, help="how many titles, the most widespread first")
    a.add_argument("--most", type=int, default=4, help="the most parts of one story")
    options = a.parse_args()
    rows = [json.loads(line) for line in options.plots.read_text().splitlines()][: options.titles]
    texts = [pieces(row, options.most) for row in rows]
    if not options.meanings.exists():
        np.save(options.meanings, meanings([t for some in texts for t in some], options.model / "model.onnx", options.model / "tokenizer.json"))
    made = np.load(options.meanings)
    parts = [len(some) for some in texts]
    file = build(rows, parts, made[: sum(parts)], (options.model / "vocab.txt").read_text())
    options.out.write_bytes(file)
    # The licence asks for where the text is from. The history of each article says who wrote it.
    with options.articles.open("w") as list_of:
        list_of.write("IMDb\tArticle\tAddress\n")
        for row in rows:
            page = urllib.parse.quote(row["name"].replace(" ", "_"), safe="(),:!")
            list_of.write(f"{row['imdb']}\t{row['name']}\thttps://en.wikipedia.org/wiki/{page}\n")
    print(len(rows), "titles,", sum(parts), "parts,", round(len(file) / 1e6, 1), "MB")


if __name__ == "__main__":
    main()
