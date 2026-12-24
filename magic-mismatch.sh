#!/usr/bin/env bash
set -euo pipefail

QUIET=0
RECURSIVE=0
TARGET=""

usage() {
  cat <<'USAGE'
Uso: ./magic-mismatch.sh [opciones] <archivo_o_directorio>

Opciones:
  -r, --recursive   Escanea subdirectorios
  -q, --quiet       Salida minima (OK / WARN)
  -h, --help        Muestra esta ayuda

Codigos de salida:
  0  Sin discrepancias
  1  Error de uso o ruta invalida
  2  Discrepancia detectada
USAGE
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -r|--recursive) RECURSIVE=1; shift ;;
    -q|--quiet)     QUIET=1; shift ;;
    -h|--help)      usage; exit 0 ;;
    -*)             echo "Error: opcion desconocida: $1" >&2; exit 1 ;;
    *)
      [[ -n "$TARGET" ]] && { echo "Error: solo una ruta." >&2; exit 1; }
      TARGET="$1"; shift ;;
  esac
done

[[ -z "$TARGET" ]] && { echo "Error: falta archivo o directorio." >&2; exit 1; }
[[ ! -e "$TARGET" ]] && { echo "Error: no existe $TARGET" >&2; exit 1; }

read_magic_hex() {
  od -An -tx1 -N16 "$1" 2>/dev/null | tr -d ' \n\r'
}

detect_type() {
  local hex="$1"
  if   [[ "$hex" == 7f454c46* ]]; then echo "elf"
  elif [[ "$hex" == 4d5a* ]]; then echo "pe-exe"
  elif [[ "$hex" == 25504446* ]]; then echo "pdf"
  elif [[ "$hex" == 89504e470d0a1a0a* ]]; then echo "png"
  elif [[ "$hex" == ffd8ff* ]]; then echo "jpg"
  elif [[ "$hex" == 504b0304* ]]; then echo "zip-container"
  elif [[ "$hex" == 2321* ]]; then echo "script"
  else echo "unknown"
  fi
}

is_mismatch() {
  local ext="$1" det="$2"
  [[ "$det" == "unknown" ]] && return 1
  case "$ext" in
    pdf)        [[ "$det" != "pdf" ]] ;;
    png)        [[ "$det" != "png" ]] ;;
    jpg|jpeg)   [[ "$det" != "jpg" ]] ;;
    zip|docx)   [[ "$det" != "zip-container" ]] ;;
    exe|dll)    [[ "$det" != "pe-exe" ]] ;;
    sh|py)      [[ "$det" != "script" ]] ;;
    txt|log)    [[ "$det" == "elf" || "$det" == "pe-exe" || "$det" == "pdf" || "$det" == "zip-container" ]] ;;
    *)          return 1 ;;
  esac
}

FILES=()
if [[ -f "$TARGET" ]]; then
  FILES+=("$TARGET")
elif [[ "$RECURSIVE" -eq 1 ]]; then
  while IFS= read -r -d '' f; do FILES+=("$f"); done < <(find "$TARGET" -type f -print0)
else
  while IFS= read -r -d '' f; do FILES+=("$f"); done < <(find "$TARGET" -maxdepth 1 -type f -print0)
fi

SCANNED=0
MISMATCHES=()

for file in "${FILES[@]}"; do
  [[ -r "$file" && -s "$file" ]] || continue
  base="$(basename "$file")"
  [[ "$base" == *.* ]] || continue
  ext="$(printf '%s' "${base##*.}" | tr '[:upper:]' '[:lower:]')"
  det="$(detect_type "$(read_magic_hex "$file")")"
  SCANNED=$((SCANNED + 1))
  if is_mismatch "$ext" "$det"; then
    MISMATCHES+=("$file (.$ext -> $det)")
  fi
done

if [[ "$QUIET" -eq 1 ]]; then
  [[ ${#MISMATCHES[@]} -gt 0 ]] && { echo "WARN"; exit 2; }
  echo "OK"; exit 0
fi

echo "Revisados: $SCANNED | Discrepancias: ${#MISMATCHES[@]}"
for m in "${MISMATCHES[@]:-}"; do
  [[ -n "$m" ]] && echo "  [!] $m"
done

[[ ${#MISMATCHES[@]} -gt 0 ]] && exit 2
exit 0
