#!/usr/bin/env python3
"""Latest Arch Linux and CachyOS news, as JSON."""
import json
import re
import urllib.request
import xml.etree.ElementTree as ET

FEEDS = [
    ("Arch", "https://archlinux.org/feeds/news/"),
    ("CachyOS", "https://cachyos.org/rss.xml"),
]
UA = {"User-Agent": "lyne-news/1.0"}


def text(node, tag):
    child = node.find(tag)
    return (child.text or "").strip() if child is not None else ""


def parse(feed, source):
    try:
        request = urllib.request.Request(feed, headers=UA)
        with urllib.request.urlopen(request, timeout=10) as response:
            root = ET.fromstring(response.read())
    except Exception:
        return []

    items = []
    for item in root.iter():
        if item.tag.endswith("item") or item.tag.endswith("entry"):
            title = text(item, "title")
            link = text(item, "link")
            if link == "":
                link_node = item.find("link")
                if link_node is not None:
                    link = link_node.attrib.get("href", "")
            date = text(item, "pubDate") or text(item, "updated") or text(item, "published")
            if title == "":
                continue
            items.append({
                "source": source,
                "title": re.sub(r"\s+", " ", title),
                "link": link,
                "date": date,
            })
    return items


all_items = []
for source, url in FEEDS:
    all_items.extend(parse(url, source))
print(json.dumps(all_items[:30]))
