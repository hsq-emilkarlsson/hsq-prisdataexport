# HSQ-prisdataexport

Projekt för att ladda ner CSV-filer och spara dem strukturerat (t.ex. prisdata).

## Struktur för sparade filer

Filer sparas som:

```
data/
  YYYY-MM-DD/          # en mapp per nedladdningsdag
    filnamn.csv
```

Du kan ändra rotmappen via miljövariabeln `BASE_DATA_DIR` eller argumentet `--out-dir`.

## Installation

```bash
python3 -m venv .venv
source .venv/bin/activate   # Windows: .venv\Scripts\activate
pip install -r requirements.txt
```

## Användning

### 1. Med en källfil (rekommenderat)

Skapa `sources.txt` (kopiera från `sources.example.txt`) och lägg in en CSV-URL per rad:

```
https://example.com/export/prices.csv
https://annan-kalla.se/data.csv
```

Kör sedan:

```bash
python csv_downloader.py
```

### 2. Med URL:er på kommandoraden

```bash
python csv_downloader.py "https://example.com/prices.csv" "https://other.com/data.csv"
```

### 3. Alternativ

- **`--out-dir MAPP`** – ange rotmapp för sparad data (standard: `data`)
- **`--no-date-dir`** – spara inte i undermapp per datum (alla filer direkt i `--out-dir`)
- **`--sources FIL`** – använd en annan fil än `sources.txt` för URL-lista

Exempel:

```bash
python csv_downloader.py --out-dir min_data
python csv_downloader.py --no-date-dir --out-dir export
```

## Konfiguration

- **sources.txt** – lista med CSV-URL:er (en per rad; rader som börjar med `#` ignoreras)
- **.env** (valfritt) – `BASE_DATA_DIR=data` för standard datamapp

## Krav

- Python 3.10+
- Paket: `requests`, `python-dotenv` (se `requirements.txt`)
