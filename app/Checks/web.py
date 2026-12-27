#!/usr/bin/env python3
# Tasks on real, public websites, without signing in, buying or sending anything: app/Checks/web.py [names …]
# What is right is told from the answer and from the pages that are open in the end. Prices and dates change, so read
# the answers too. It works in a Chrome window of its own and closes that window afterwards.

import re
import subprocess
import sys
import threading
import time
from functools import partial
from http.server import ThreadingHTTPServer
from pathlib import Path

import browser
from browser import CLOSER, PORT, Site, build_closer, chrome
from tasks import LOG, ask

START = "start.html"


def says(*words: str):
    return lambda said, titles: all(re.search(word, said, re.I) for word in words)


def shows(*words: str):
    return lambda said, titles: any(all(re.search(word, title, re.I) for word in words) for title in titles)


# name: what is asked, and how to tell that it was done
TASKS = {
    "wiki-fact": ("Search Wikipedia for Chandrayaan-3 and tell me on which date it landed on the moon", says(r"23", r"Aug", r"2023")),
    "wiki-section": ("Open the Wikipedia article about Mysore Palace and tell me who designed it", says(r"Irwin")),
    "wiki-hi": ("Wikipedia par Hampi ka page kholo aur batao yeh kis state mein hai", says(r"Karnataka|कर्नाटक")),
    "github": ("Open the GitHub repo of Flask by Pallets and tell me which licence it has", says(r"BSD")),
    "github-issues": ("Go to github.com/pallets/flask and open its list of issues", shows(r"issues", r"flask")),
    "docs": ("Search MDN for Array flatMap and tell me what it returns", says(r"array")),
    "python": ("Go to python.org, open the downloads page and tell me the newest Python 3 version it offers", says(r"3\.1\d")),
    "books": ("Go to books.toscrape.com, open the Travel category and tell me the cheapest book there", says(r"Full Moon|Neither Here|Himalayas|Great Railway|Year in|Under the Tuscan|See America|Vagabonding|1,000 Places|Road|Thailand")),
    "books-page": ("Go to books.toscrape.com, go to page 2 and tell me the first book on it", says(r"In Her Wake")),
    "quotes": ("Open quotes.toscrape.com, find the quotes tagged humor and tell me who said the first one", says(r"Austen")),
    "form": ("Open httpbin.org/forms/post, put in the name Asha and telephone 12345, choose a medium pizza with bacon and tell me when it is filled in, don't submit it", shows(r"httpbin|start")),
    "weather": ("Search Google for the weather in Mumbai tomorrow and tell me the temperature", says(r"\d\d")),
    "maps": ("Open Google Maps and show me the way from MG Road Bengaluru to Kempegowda airport", shows(r"Maps")),
    "flights": ("Find flights from Bengaluru to Delhi on 5 January on Google Flights and tell me the cheapest one", says(r"\d")),
    "news": ("Open Hacker News and tell me the title of the story with the most points on the front page", says(r"\w")),
    "two-tabs": ("Open wikipedia.org and python.org in two tabs, then close the Wikipedia one", lambda said, titles: any("python" in t.lower() for t in titles) and not any("wikipedia" in t.lower() for t in titles)),
    "amazon": ("Search Amazon for a wireless mouse, sort by price from low to high and tell me the first result", says(r"₹|rs|rupee|\d")),
    "compare": ("Compare the populations of Mysuru and Mangaluru from their Wikipedia pages and tell me which city is bigger", says(r"Mys")),
}


def window() -> list[str]:
    """The titles of the tabs in the window that has our start page."""
    return subprocess.run([str(CLOSER), "--list", "Baaz test"], capture_output=True, text=True).stdout.splitlines()


def main() -> None:
    build_closer()
    server = ThreadingHTTPServer(("127.0.0.1", PORT), partial(Site, directory=str(Path(__file__).with_name("site"))))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    good, spent, questions = 0, 0.0, 0
    names = sys.argv[1:] or list(TASKS)
    for name in names:
        request, is_done = TASKS[name]
        browser.SEEN.clear()
        chrome(START + "?1", START + "?2")
        said, seconds, steps, asked = ask(request, 60)
        titles = window()
        done = bool(is_done(said, titles)) and said.startswith("done")
        good, spent, questions = good + done, spent + seconds, questions + asked
        (LOG.parent / f"Baaz-task-{name}.log").write_text(LOG.read_text())
        print(f"{'ok   ' if done else 'WRONG'} {name:13} {seconds:5.1f} s {steps:3} steps {asked} questions  {said[:230]}\n       {titles}", flush=True)
        subprocess.run([str(CLOSER), "--window", "Baaz test"])
        time.sleep(0.3)
    print(f"{good} of {len(names)} done, {spent / len(names):.1f} s each, {questions} questions")


if __name__ == "__main__":
    main()
