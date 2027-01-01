# Files for the search by description in Backrow

"Describe a film or series" in the app Backrow finds titles from what somebody remembers of them. The app fetches these files once, when it is asked to, and the search happens on the device.

## stories.bin

Made from articles in the English Wikipedia by their contributors, licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). This file has the same licence.

**It was changed.** The text of each article was turned into numbers that say what it is about, and into counts of the beginnings of its words. No sentences are in the file. The articles are those in Wikimedia's own dataset [structured-wikipedia](https://huggingface.co/datasets/wikimedia/structured-wikipedia), version `693ec78d`. `articles.tsv` has the name and address of every article that was used, and its history there says who wrote it.

Which articles are about films and series, their numbers at IMDb, their years and in how many languages they have an article is from Wikidata, CC0.

## Manifest.json, model.mlmodel and weight.bin

The language model [bge-small-en-v1.5](https://huggingface.co/BAAI/bge-small-en-v1.5) by BAAI, converted to Core ML with weights of 8 bits. Its licence is MIT and is in `LICENSE-bge.txt`.

## How they are made

With `plots.py`, `stories.py` and `model.py` in [products/subscriptions/open-data](https://github.com/olejorgenbakken/ojb/tree/main/products/subscriptions/open-data).
