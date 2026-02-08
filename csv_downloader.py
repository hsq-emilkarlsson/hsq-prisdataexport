#!/usr/bin/env python3
"""
Laddar ner CSV-filer från angivna URL:er och sparar dem strukturerat.
Struktur: data/ÅÅÅÅ-MM-DD/<källnamn>.csv
"""

import re
import sys
from pathlib import Path
from datetime import date

import requests
from dotenv import load_dotenv
import os

# Ladda miljövariabler från .env om filen finns
load_dotenv()

# Standardmapp för sparad data (kan överstyras med miljövariabeln BASE_DATA_DIR)
BASE_DATA_DIR = Path(os.getenv("BASE_DATA_DIR", "data"))
SOURCES_FILE = Path("sources.txt")


def sanitize_filename(name: str) -> str:
    """Gör en sträng säker som filnamn (tar bort ogiltiga tecken)."""
    name = re.sub(r'[<>:"/\\|?*]', "_", name)
    name = name.strip(" .") or "unnamed"
    return name[:200]  # Begränsa längd


def get_filename_from_url(url: str) -> str:
    """Hämta eller gissa filnamn från URL."""
    path = url.rstrip("/").split("/")[-1].split("?")[0]
    if path.lower().endswith(".csv"):
        return path
    # Gör ett kort namn från domän + sökväg
    from urllib.parse import urlparse
    parsed = urlparse(url)
    name = f"{parsed.netloc.replace('.', '_')}_{path}" if path else parsed.netloc.replace(".", "_")
    return sanitize_filename(name) + ".csv"


def ensure_dir(path: Path) -> None:
    path.mkdir(parents=True, exist_ok=True)


def download_csv(url: str, dest_path: Path, timeout: int = 60) -> bool:
    """
    Ladda ner en CSV-fil från url och spara till dest_path.
    Returnerar True vid lyckad nedladdning.
    """
    try:
        resp = requests.get(url, timeout=timeout, stream=True)
        resp.raise_for_status()
        dest_path.parent.mkdir(parents=True, exist_ok=True)
        with open(dest_path, "wb") as f:
            for chunk in resp.iter_content(chunk_size=8192):
                if chunk:
                    f.write(chunk)
        return True
    except requests.RequestException as e:
        print(f"  Fel vid nedladdning: {e}", file=sys.stderr)
        return False
    except OSError as e:
        print(f"  Fel vid skrivning: {e}", file=sys.stderr)
        return False


def read_sources(sources_path: Path) -> list[str]:
    """Läs URL:er från en fil (en per rad, # = kommentar)."""
    if not sources_path.exists():
        return []
    urls = []
    for line in sources_path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if line and not line.startswith("#"):
            urls.append(line)
    return urls


def run(
    urls: list[str] | None = None,
    sources_path: Path | None = None,
    base_dir: Path | None = None,
    subdir_by_date: bool = True,
) -> int:
    """
    Ladda ner alla angivna CSV-URL:er och spara strukturerat.
    Returnerar antal lyckade nedladdningar.
    """
    base_dir = base_dir or BASE_DATA_DIR
    sources_path = sources_path or SOURCES_FILE
    if urls is None:
        urls = read_sources(sources_path)

    if not urls:
        print("Inga URL:er angivna. Lägg till i sources.txt eller skicka som argument.", file=sys.stderr)
        return 0

    today = date.today().isoformat()
    if subdir_by_date:
        save_root = base_dir / today
    else:
        save_root = base_dir
    ensure_dir(save_root)

    ok = 0
    for i, url in enumerate(urls, 1):
        name = get_filename_from_url(url)
        dest = save_root / name
        print(f"[{i}/{len(urls)}] {url} -> {dest}")
        if download_csv(url, dest):
            ok += 1
            print(f"  Sparad: {dest}")

    print(f"\nKlar: {ok}/{len(urls)} filer nedladdade till {save_root}")
    return ok


def main() -> None:
    import argparse
    parser = argparse.ArgumentParser(description="Ladda ner CSV-filer och spara strukturerat.")
    parser.add_argument("urls", nargs="*", help="CSV-URL:er (alternativt använd sources.txt)")
    parser.add_argument("--sources", type=Path, default=SOURCES_FILE, help="Fil med URL:er (en per rad)")
    parser.add_argument("--out-dir", type=Path, default=BASE_DATA_DIR, help="Rotmapp för sparad data")
    parser.add_argument("--no-date-dir", action="store_true", help="Spara inte i undermapp per datum")
    args = parser.parse_args()

    urls = args.urls if args.urls else None
    run(
        urls=urls,
        sources_path=args.sources,
        base_dir=args.out_dir,
        subdir_by_date=not args.no_date_dir,
    )


if __name__ == "__main__":
    main()
