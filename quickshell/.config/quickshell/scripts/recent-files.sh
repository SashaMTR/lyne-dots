#!/usr/bin/env python3
"""Print existing files from the freedesktop recent-documents list."""
import os
import urllib.parse
import xml.etree.ElementTree as ET

path = os.path.expanduser("~/.local/share/recently-used.xbel")
if not os.path.exists(path):
    raise SystemExit(0)

try:
    root = ET.parse(path).getroot()
except Exception:
    raise SystemExit(0)

seen = set()
for bookmark in root.iter():
    if not bookmark.tag.endswith("bookmark"):
        continue
    href = bookmark.attrib.get("href", "")
    if not href.startswith("file://"):
        continue
    file_path = urllib.parse.unquote(urllib.parse.urlparse(href).path)
    if not os.path.isfile(file_path) or file_path in seen:
        continue
    seen.add(file_path)
    print(file_path)
    if len(seen) >= 40:
        break
