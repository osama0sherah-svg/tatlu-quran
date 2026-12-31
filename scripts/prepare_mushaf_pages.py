#!/usr/bin/env python3
"""Fetch and validate the pinned 604-page Hafs KFGQPC SVG Mushaf source."""

import concurrent.futures
import json
import os
import re
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
APP = ROOT / "mobile_app"
PAGES = APP / "assets" / "mushaf" / "pages"
QURAN_TEXT = APP / "assets" / "quran" / "quran-uthmani.txt"
QURAN_META = APP / "assets" / "quran" / "quran-data.xml"

UPSTREAM_REPO = "quran-ws/quran-svg"
UPSTREAM_COMMIT = "22118c3c66e7e3cc1d2a82835fa3fed9e48ab184"
UPSTREAM_DIR = "mushafs/hafs/kfgqpc-1441"
RAW_BASE = (
    f"https://raw.githubusercontent.com/{UPSTREAM_REPO}/"
    f"{UPSTREAM_COMMIT}/{UPSTREAM_DIR}"
)
PAGE_COUNT = 604


def read_expected_pages():
    text = QURAN_TEXT.read_text(encoding="utf-8-sig")
    rows = []
    for line in text.splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        parts = line.split("|", 2)
        if len(parts) != 3:
            raise ValueError(f"Invalid Quran text row: {line[:80]}")
        rows.append((int(parts[0]), int(parts[1])))

    starts = [
        (int(page), int(surah), int(ayah))
        for page, surah, ayah in re.findall(
            r'<page\s+index="(\d+)"\s+sura="(\d+)"\s+aya="(\d+)"',
            QURAN_META.read_text(encoding="utf-8"),
        )
    ]
    starts.sort()
    if len(rows) != 6236 or len(starts) != PAGE_COUNT:
        raise ValueError("Quran source text or page metadata is incomplete")
    if [item[0] for item in starts] != list(range(1, PAGE_COUNT + 1)):
        raise ValueError("Quran page metadata must cover pages 1 through 604")

    expected = {page: [] for page in range(1, PAGE_COUNT + 1)}
    page_index = 0
    for surah, ayah in rows:
        while page_index + 1 < len(starts):
            _, next_surah, next_ayah = starts[page_index + 1]
            if (next_surah, next_ayah) > (surah, ayah):
                break
            page_index += 1
        expected[starts[page_index][0]].append((surah, ayah))
    return expected


def download_one(page, extension):
    name = f"{page:03d}.{extension}"
    output = PAGES / f"page_{page:03d}.{extension}"
    if output.is_file() and output.stat().st_size > 100:
        return output
    source_path = "svg" if extension == "svg" else "json"
    url = f"{RAW_BASE}/{source_path}/{name}"
    request = urllib.request.Request(
        url,
        headers={"User-Agent": "TATLU-Quran-Asset-Builder/1.0"},
    )
    with urllib.request.urlopen(request, timeout=90) as response:
        data = response.read()
    if len(data) <= 100:
        raise ValueError(f"Upstream file is unexpectedly small: {url}")
    temp = output.with_suffix(output.suffix + ".part")
    temp.write_bytes(data)
    os.replace(temp, output)
    return output


def validate_page(page, expected):
    svg_path = PAGES / f"page_{page:03d}.svg"
    json_path = PAGES / f"page_{page:03d}.json"
    svg = svg_path.read_text(encoding="utf-8")
    if not re.search(r'<svg\b[^>]*\bviewBox="[^"]+"', svg):
        raise ValueError(f"Page {page}: missing SVG viewBox")

    records = json.loads(json_path.read_text(encoding="utf-8"))
    if not isinstance(records, list) or not records:
        raise ValueError(f"Page {page}: empty or invalid ayah metadata")

    mapped = []
    for record in records:
        if not isinstance(record, dict):
            raise ValueError(f"Page {page}: invalid ayah record")
        surah = record.get("surahNumber")
        ayah = record.get("ayahNumber")
        polygon = record.get("polygon")
        if not isinstance(surah, int) or not isinstance(ayah, int):
            raise ValueError(f"Page {page}: missing ayah reference")
        if not isinstance(polygon, str) or not polygon.strip():
            raise ValueError(f"Page {page}: missing ayah polygon")
        mapped.append((surah, ayah))

    if len(mapped) != len(set(mapped)):
        raise ValueError(f"Page {page}: duplicate ayah hit regions")
    if mapped != expected:
        raise ValueError(
            f"Page {page}: ayah mapping mismatch; "
            f"expected {expected[:3]}...{expected[-3:]}, "
            f"got {mapped[:3]}...{mapped[-3:]}"
        )


def main():
    PAGES.mkdir(parents=True, exist_ok=True)
    expected = read_expected_pages()
    jobs = [
        (page, extension)
        for page in range(1, PAGE_COUNT + 1)
        for extension in ("svg", "json")
    ]
    with concurrent.futures.ThreadPoolExecutor(max_workers=16) as pool:
        futures = [pool.submit(download_one, page, ext) for page, ext in jobs]
        for future in concurrent.futures.as_completed(futures):
            future.result()

    for page in range(1, PAGE_COUNT + 1):
        validate_page(page, expected[page])

    manifest = {
        "edition": "Madinah Hafs KFGQPC 1441H",
        "source": f"https://github.com/{UPSTREAM_REPO}",
        "source_commit": UPSTREAM_COMMIT,
        "license": "KFGQPC artwork terms; CC BY 4.0 ayah metadata",
        "page_count": PAGE_COUNT,
        "validated_pages": PAGE_COUNT,
    }
    (PAGES / "source_manifest.json").write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )
    print(
        f"Validated all {PAGE_COUNT} pages and their ayah polygons "
        f"against the app Quran text/page metadata."
    )


if __name__ == "__main__":
    main()
