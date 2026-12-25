import json
import os
import re
from urllib.parse import urlencode
from urllib.request import urlopen

from db import connect

KEY = input("TMDB API key: ").strip()
FOLDER = os.path.join("static", "posters")
os.makedirs(FOLDER, exist_ok=True)


def clean(text):
    return re.sub(r"[^a-z0-9]", "", text.lower())


with connect() as con, con.cursor() as cur:
    cur.execute("SELECT title, poster FROM movies WHERE poster IS NOT NULL")
    movies = cur.fetchall()

for title, poster in movies:
    path = os.path.join(FOLDER, poster)
    if os.path.exists(path) and os.path.getsize(path) > 0:
        continue
    try:
        url = "https://api.themoviedb.org/3/search/movie?" + urlencode(
            {"api_key": KEY, "query": title})
        results = json.load(urlopen(url, timeout=20))["results"]
        results = [r for r in results if r.get("poster_path")]
        exact = [r for r in results if clean(r["title"]) == clean(title)]
        best = (exact or results)[0]
        image = urlopen("https://image.tmdb.org/t/p/w342" + best["poster_path"],
                        timeout=20).read()
        with open(path, "wb") as f:
            f.write(image)
        print("OK  ", title, "->", best["title"], best.get("release_date", "")[:4])
    except IndexError:
        print("NOT FOUND:", title)
    except OSError as e:
        print("FAILED:", title, e)