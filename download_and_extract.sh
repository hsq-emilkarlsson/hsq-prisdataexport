#!/usr/bin/env bash
#
# Robust script: laddar ner zip från konfigurerade URL:er, extraherar och
# flyttar CSV-filen "Husqvarna & Gardena_all.csv" till redy/ per marknad.
# Avbryter per URL vid fel (t.ex. saknad CSV) men fortsätter med nästa URL.
#
# Icke-interaktivt: kräver inga svar i terminalen – kör bara scriptet.
#

set -euo pipefail

# Ingen inmatning från användaren – scriptet väntar aldrig på svar
exec 0</dev/null

# -----------------------------------------------------------------------------
# KONFIGURATION – lista med URL:er till .csv.zip-filer
# -----------------------------------------------------------------------------
URLS=(
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Austria_OSH/Market%20Austria%20OSH.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Sweden_EMT/Market%20Sweden%20EMT.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_United_Kingdom/Market%20United%20Kingdom.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Belgium_BEF_FR/Market%20Belgium%20BEF.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Belgium_BEF_NL/Market%20Belgium%20BEF.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Bosnia/Market%20Bosnia.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Bulgaria/Market%20Bulgaria.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Croatia_Drezga/Market%20Croatia%20Drezga.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Czech_Republic_HCS/Market%20Czech%20Republic%20HCS.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Denmark/Market%20Denmark.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Estonia/Market%20Estonia.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Finland_SE/Market%20Finland.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_France_FRY/Market%20France%20FRY.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Germany_DET/Market%20Germany%20DET.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Greece_Papadopoulos/Market%20Greece%20Papadopoulos.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Hungary/Market%20Hungary.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Ireland/Market%20Ireland.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Italy_Fercad/Market%20Italy%20Fercad.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Latvia/Market%20Latvia.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Lithuania/Market%20Lithuania.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Netherlands/Market%20Netherlands.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Norway/Market%20Norway.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Poland/Market%20Poland.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Portugal_Internaco/Market%20Portugal%20Internaco.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Romania/Market%20Romania.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Serbia/Market%20Serbia.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Slovakia_HSO/Market%20Slovakia%20HSO.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Slovenia_SIG/Market%20Slovenia%20SIG.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Spain_Internaco/Market%20Spain%20Internaco.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Switzerland_HSC_DE/Market%20Switzerland%20HSC.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Switzerland_HSC_FR/Market%20Switzerland%20HSC.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Switzerland_HSC_IT/Market%20Switzerland%20HSC.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Turkey_Cullas/Market%20Turkey%20Cullas.csv.zip"
  "https://dc-sa-prod.husqvarnagroup.com/product-exports/product-exports/Market_Ukraine_UA/Market%20Ukraine%20UA.csv.zip"











)

# Exakt filnamn på CSV som ska hittas och flyttas till redy/
CSV_FILENAME="Husqvarna & Gardena_all.csv"

# -----------------------------------------------------------------------------
# Hjälpfunktion: URL-avkodar ett path-segment (t.ex. %20 -> mellanslag)
# Hanterar %XX och + enligt application/x-www-form-urlencoded.
# -----------------------------------------------------------------------------
url_decode() {
  local s="$1"
  local result=""
  local i=0
  while (( i < ${#s} )); do
    local c="${s:i:1}"
    if [[ "$c" == "%" && ${s:i+1:2} =~ ^[0-9A-Fa-f][0-9A-Fa-f]$ ]]; then
      printf -v c '\\x%s' "${s:i+1:2}"
      result+=$(printf '%b' "$c")
      (( i += 3 ))
    elif [[ "$c" == "+" ]]; then
      result+=" "
      (( i += 1 ))
    else
      result+="$c"
      (( i += 1 ))
    fi
  done
  printf '%s' "$result"
}

# -----------------------------------------------------------------------------
# Extraherar mappnamnet direkt efter sista förekomsten av /product-exports/
# i URL:en (dvs. path-segmentet som är överordnat filnamnet).
# Exempel: .../product-exports/Market_Austria_OSH/Market%20Austria%20OSH.csv.zip
#          -> Market_Austria_OSH
# -----------------------------------------------------------------------------
get_market_folder_from_url() {
  local url="$1"
  local path
  # Ta bort protokol och host; behåll path (efter första /)
  path="${url#*://}"
  path="${path#*/}"
  path="${path%%\?*}"
  path="${path%%#*}"
  path="${path%/}"
  # Mappnamn = path-segmentet direkt före filnamnet (sista segmentet i path)
  local base
  base="${path%/*}"
  base="${base##*/}"
  url_decode "$base"
}

# -----------------------------------------------------------------------------
# Skapar mappstruktur: ./<rotmapp>/download, extracted, redy
# -----------------------------------------------------------------------------
create_dirs() {
  local root="$1"
  mkdir -p "$root/download"
  mkdir -p "$root/extracted"
  mkdir -p "$root/redy"
}

# -----------------------------------------------------------------------------
# Laddar ner en URL till angiven fil (hanterar mellanslag och specialtecken).
# -----------------------------------------------------------------------------
download_url() {
  local url="$1"
  local outfile="$2"
  if command -v curl &>/dev/null; then
    curl -fsSL -o "$outfile" -- "$url"
  elif command -v wget &>/dev/null; then
    wget -q --no-verbose -O "$outfile" -- "$url"
  else
    echo "Fel: varken curl eller wget hittades. Installera ett av dem." >&2
    exit 1
  fi
}

# -----------------------------------------------------------------------------
# Huvudlogik för en URL
# -----------------------------------------------------------------------------
process_url() {
  local url="$1"
  local market_name
  local root_dir
  local zip_path
  local csv_path

  echo "----------------------------------------"
  echo "Behandlar URL: $url"
  echo "----------------------------------------"

  market_name=$(get_market_folder_from_url "$url")
  if [[ -z "$market_name" ]]; then
    echo "Fel: kunde inte extrahera mappnamn från URL. Hoppar över." >&2
    return 1
  fi

  root_dir="./${market_name}"
  create_dirs "$root_dir"

  # Lokalt zip-filnamn: basename av URL-path, URL-avkodat (mellanslag m.m.)
  url_path="${url%%\?*}"; url_path="${url_path#*://}"; url_path="${url_path#*/}"; url_path="${url_path%/}"
  zip_basename_decoded=$(url_decode "${url_path##*/}")
  zip_path="${root_dir}/download/${zip_basename_decoded}"
  echo "Laddar ner till: $zip_path"
  if ! download_url "$url" "$zip_path"; then
    echo "Fel: nedladdning misslyckades för URL. Hoppar över." >&2
    return 1
  fi

  # Packa upp till extracted/ (relativ sökväg för portabilitet, t.ex. macOS saknar realpath)
  echo "Packar upp till: ${root_dir}/extracted/"
  if ! (cd "${root_dir}/extracted" && unzip -o -q "../download/${zip_basename_decoded}"); then
    echo "Fel: upppackning misslyckades. Hoppar över denna URL." >&2
    return 1
  fi

  # Hitta CSV med exakt namn (kan ligga i underkataloger)
  csv_path=""
  while IFS= read -r -d '' f; do
    if [[ "$(basename "$f")" == "$CSV_FILENAME" ]]; then
      csv_path=$f
      break
    fi
  done < <(find "${root_dir}/extracted" -type f -name "$CSV_FILENAME" -print0 2>/dev/null)

  if [[ -z "$csv_path" || ! -f "$csv_path" ]]; then
    echo "Fel: CSV-filen \"$CSV_FILENAME\" hittades inte under ${root_dir}/extracted/. Avbryter denna URL." >&2
    return 1
  fi

  echo "Hittade CSV: $csv_path -> flyttar till ${root_dir}/redy/"
  mv -f "$csv_path" "${root_dir}/redy/$CSV_FILENAME"
  echo "Klar för marknad: $market_name"
  return 0
}

# -----------------------------------------------------------------------------
# Kör för varje URL; vid fel för en URL loggas det och nästa körs
# -----------------------------------------------------------------------------
main() {
  local failed=0
  for url in "${URLS[@]}"; do
    [[ -z "$url" ]] && continue
    if ! process_url "$url"; then
      ((failed+=1)) || true
    fi
  done
  echo "----------------------------------------"
  echo "Slut: ${#URLS[@]} URL(er) behandlade. Misslyckade: $failed"
  [[ $failed -eq 0 ]]
}

main
