#!/usr/bin/env bash
# =============================================================================
#  FILE ORGANIZER SCRIPT
#  Author  : File Organizer Project
#  Version : 2.0.0
#  License : MIT
#
#  Description:
#    Automatically organizes files in a given directory into categorized
#    sub-folders. Supports dry-run mode, verbose mode, date-based sorting,
#    colored output, and a final summary report.
#
#  Usage:
#    ./file_organizer.sh [OPTIONS] [DIRECTORY]
#
#  Options:
#    -d, --dry-run       Preview moves without actually moving files
#    -v, --verbose       Show detailed output for every operation
#    -D, --by-date       Organize into Year/Month sub-folders
#    -h, --help          Show this help message and exit
# =============================================================================

# ---------------------------------------------------------------------------
# SECTION 1 — STRICT MODE
# Exit on error, treat unset variables as errors, and propagate pipe failures.
# ---------------------------------------------------------------------------
set -euo pipefail

# ---------------------------------------------------------------------------
# SECTION 2 — COLOR DEFINITIONS
# ANSI escape codes for terminal colors. Checked against a live terminal so
# the script works cleanly when output is piped or redirected.
# ---------------------------------------------------------------------------
if [[ -t 1 ]]; then          # only colorize when writing to a real terminal
  RED='\033[0;31m'
  GREEN='\033[0;32m'
  YELLOW='\033[1;33m'
  BLUE='\033[0;34m'
  CYAN='\033[0;36m'
  BOLD='\033[1m'
  RESET='\033[0m'
else
  RED='' GREEN='' YELLOW='' BLUE='' CYAN='' BOLD='' RESET=''
fi

# ---------------------------------------------------------------------------
# SECTION 3 — GLOBAL DEFAULTS
# All configurable values live here; nothing is hard-coded deeper in the
# script, making maintenance straightforward.
# ---------------------------------------------------------------------------
DRY_RUN=false          # set to true with -d / --dry-run
VERBOSE=false          # set to true with -v / --verbose
BY_DATE=false          # set to true with -D / --by-date
TARGET_DIR=""          # filled from argument or defaults to ~/Downloads

# Counters — one per category (associative array)
declare -A MOVE_COUNT
declare -A CATEGORIES

# Category → sub-folder name mapping
CATEGORIES=(
  [Images]="Images"
  [Documents]="Documents"
  [Videos]="Videos"
  [Music]="Music"
  [Archives]="Archives"
  [Others]="Others"
)

# Initialise all counters to 0
for cat in "${!CATEGORIES[@]}"; do
  MOVE_COUNT[$cat]=0
done

# ---------------------------------------------------------------------------
# SECTION 4 — EXTENSION → CATEGORY MAP
# Add new extensions here without touching any other part of the script.
# ---------------------------------------------------------------------------
get_category() {
  local ext="${1,,}"   # lowercase the extension

  case "$ext" in
    jpg|jpeg|png|gif|bmp|svg|webp|tiff|ico)
      echo "Images" ;;
    pdf|docx|doc|txt|pptx|ppt|xlsx|xls|odt|ods|odp|md|csv)
      echo "Documents" ;;
    mp4|mkv|avi|mov|wmv|flv|webm|m4v)
      echo "Videos" ;;
    mp3|wav|flac|aac|ogg|wma|m4a)
      echo "Music" ;;
    zip|tar|gz|bz2|xz|rar|7z|tgz)
      echo "Archives" ;;
    *)
      echo "Others" ;;
  esac
}

# ---------------------------------------------------------------------------
# SECTION 5 — LOGGING HELPERS
# Centralised log functions keep output consistent across the whole script.
# ---------------------------------------------------------------------------
log_info()    { echo -e "${BLUE}[INFO]${RESET}  $*"; }
log_success() { echo -e "${GREEN}[MOVED]${RESET} $*"; }
log_skip()    { echo -e "${YELLOW}[SKIP]${RESET}  $*"; }
log_dry()     { echo -e "${CYAN}[DRY]${RESET}   $*"; }
log_error()   { echo -e "${RED}[ERROR]${RESET} $*" >&2; }
log_verbose() { $VERBOSE && echo -e "        ${RESET}$*" || true; }

# ---------------------------------------------------------------------------
# SECTION 6 — SAFE MOVE HELPER
# Appends _1, _2 … to the destination filename to avoid overwriting an
# existing file that has the same name.
# ---------------------------------------------------------------------------
safe_move() {
  local src="$1"
  local dest_dir="$2"
  local filename
  filename="$(basename "$src")"
  local dest="${dest_dir}/${filename}"

  # If destination already exists, find an available name
  if [[ -e "$dest" ]]; then
    local base="${filename%.*}"
    local ext="${filename##*.}"
    # Handle files with no extension
    [[ "$base" == "$filename" ]] && ext="" || ext=".$ext"
    local counter=1
    while [[ -e "${dest_dir}/${base}_${counter}${ext}" ]]; do
      ((counter++))
    done
    dest="${dest_dir}/${base}_${counter}${ext}"
    log_verbose "Renamed to avoid collision → $(basename "$dest")"
  fi

  if $DRY_RUN; then
    log_dry "'$filename'  →  $dest_dir/"
  else
    mv -- "$src" "$dest"
    log_success "'$filename'  →  $dest_dir/"
  fi
}

# ---------------------------------------------------------------------------
# SECTION 7 — DATE-BASED DESTINATION RESOLVER
# When --by-date is active the destination folder becomes:
#   <category>/<YEAR>/<Month-Name>
# The file modification time (mtime) is used.
# ---------------------------------------------------------------------------
date_sub_path() {
  local file="$1"
  # stat is POSIX but the flag differs between Linux and macOS
  if stat --version &>/dev/null 2>&1; then
    # GNU stat (Linux)
    local mtime
    mtime="$(stat -c '%Y' "$file")"
  else
    # BSD stat (macOS / Git-Bash fallback)
    local mtime
    mtime="$(stat -f '%m' "$file")"
  fi
  local year month_num month_name
  year=$(date -d "@$mtime" +"%Y"   2>/dev/null || date -r "$mtime" +"%Y")
  month_num=$(date -d "@$mtime" +"%m" 2>/dev/null || date -r "$mtime" +"%m")
  month_name=$(date -d "@$mtime" +"%B" 2>/dev/null || date -r "$mtime" +"%B")
  echo "${year}/${month_num}-${month_name}"
}

# ---------------------------------------------------------------------------
# SECTION 8 — PROCESS A SINGLE FILE
# Determines the category, builds the destination path, creates the folder
# if required, then delegates to safe_move.
# ---------------------------------------------------------------------------
process_file() {
  local file="$1"

  # Skip anything that is not a regular file
  [[ -f "$file" ]] || { log_verbose "Skipping non-file: $file"; return; }

  local filename
  filename="$(basename "$file")"
  local extension="${filename##*.}"
  # Files with no extension or a leading dot (hidden files) go to Others
  [[ "$filename" == "$extension" || "$filename" == ".$extension" ]] && extension=""

  local category
  category="$(get_category "$extension")"

  # Build destination directory path
  local dest_dir="${TARGET_DIR}/${CATEGORIES[$category]}"

  if $BY_DATE; then
    local sub
    sub="$(date_sub_path "$file")"
    dest_dir="${dest_dir}/${sub}"
  fi

  # Create destination folder (silent when in dry-run mode)
  if ! $DRY_RUN; then
    mkdir -p "$dest_dir"
  fi

  log_verbose "File: '$filename' | Ext: '${extension:-none}' | Category: $category"

  safe_move "$file" "$dest_dir"

  # Increment counter
  MOVE_COUNT[$category]=$(( MOVE_COUNT[$category] + 1 ))
}

# ---------------------------------------------------------------------------
# SECTION 9 — SUMMARY REPORT
# Prints a formatted table of files moved per category and a grand total.
# ---------------------------------------------------------------------------
print_summary() {
  local total=0
  echo ""
  echo -e "${BOLD}══════════════════════════════════════${RESET}"
  echo -e "${BOLD}         ORGANIZER  SUMMARY           ${RESET}"
  echo -e "${BOLD}══════════════════════════════════════${RESET}"
  printf "  %-15s  %s\n" "Category" "Files Moved"
  echo "  ─────────────  ───────────"
  for cat in Images Documents Videos Music Archives Others; do
    printf "  %-15s  %d\n" "$cat" "${MOVE_COUNT[$cat]}"
    total=$(( total + MOVE_COUNT[$cat] ))
  done
  echo "  ─────────────  ───────────"
  printf "  %-15s  %d\n" "TOTAL" "$total"
  echo -e "${BOLD}══════════════════════════════════════${RESET}"
  if $DRY_RUN; then
    echo -e "${CYAN}  ⚑  DRY-RUN mode — no files were moved.${RESET}"
  fi
  echo ""
}

# ---------------------------------------------------------------------------
# SECTION 10 — HELP / USAGE
# ---------------------------------------------------------------------------
show_help() {
  cat <<EOF

${BOLD}FILE ORGANIZER SCRIPT v2.0.0${RESET}

${BOLD}USAGE:${RESET}
  ./file_organizer.sh [OPTIONS] [DIRECTORY]

${BOLD}ARGUMENTS:${RESET}
  DIRECTORY   Path to the directory to organize.
              Defaults to ~/Downloads if omitted.

${BOLD}OPTIONS:${RESET}
  -d, --dry-run    Preview what would happen without moving files.
  -v, --verbose    Show extra detail for every operation.
  -D, --by-date    Organize into Year/Month sub-folders inside each category.
  -h, --help       Show this help message and exit.

${BOLD}EXAMPLES:${RESET}
  ./file_organizer.sh                          # Organize ~/Downloads
  ./file_organizer.sh ~/Desktop                # Organize ~/Desktop
  ./file_organizer.sh -d ~/Downloads           # Dry-run on ~/Downloads
  ./file_organizer.sh -v -D ~/Downloads        # Verbose + date-based sort
  ./file_organizer.sh --dry-run --by-date .    # Dry-run current directory

${BOLD}CATEGORIES:${RESET}
  Images    → .jpg .jpeg .png .gif .bmp .svg .webp .tiff .ico
  Documents → .pdf .docx .doc .txt .pptx .xlsx .odt .md .csv
  Videos    → .mp4 .mkv .avi .mov .wmv .flv .webm .m4v
  Music     → .mp3 .wav .flac .aac .ogg .wma .m4a
  Archives  → .zip .tar .gz .bz2 .xz .rar .7z .tgz
  Others    → everything else

EOF
}

# ---------------------------------------------------------------------------
# SECTION 11 — ARGUMENT PARSING
# Supports both short (-d) and long (--dry-run) flags, in any order.
# ---------------------------------------------------------------------------
parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -d|--dry-run)  DRY_RUN=true;  shift ;;
      -v|--verbose)  VERBOSE=true;  shift ;;
      -D|--by-date)  BY_DATE=true;  shift ;;
      -h|--help)     show_help; exit 0 ;;
      -*)
        log_error "Unknown option: $1"
        echo "Run with --help for usage."
        exit 1
        ;;
      *)
        # First non-flag argument is treated as the target directory
        if [[ -z "$TARGET_DIR" ]]; then
          TARGET_DIR="$1"
        else
          log_error "Too many arguments."
          exit 1
        fi
        shift
        ;;
    esac
  done

  # Default directory
  if [[ -z "$TARGET_DIR" ]]; then
    TARGET_DIR="${HOME}/Downloads"
    log_info "No directory specified. Defaulting to: $TARGET_DIR"
  fi

  # Expand tilde and resolve path
  TARGET_DIR="${TARGET_DIR/#\~/$HOME}"

  # Validate the target directory
  if [[ ! -d "$TARGET_DIR" ]]; then
    log_error "Directory does not exist: $TARGET_DIR"
    exit 1
  fi
}

# ---------------------------------------------------------------------------
# SECTION 12 — MAIN ENTRY POINT
# Ties together argument parsing, file discovery, processing, and summary.
# ---------------------------------------------------------------------------
main() {
  parse_args "$@"

  echo ""
  echo -e "${BOLD}╔══════════════════════════════════════╗${RESET}"
  echo -e "${BOLD}║       FILE  ORGANIZER  v2.0.0        ║${RESET}"
  echo -e "${BOLD}╚══════════════════════════════════════╝${RESET}"
  echo ""
  log_info "Target directory : $TARGET_DIR"
  $DRY_RUN && log_info "Mode             : DRY-RUN (no files will be moved)"
  $BY_DATE && log_info "Sorting          : By date (Year/Month)"
  echo ""

  # Collect all files in the top-level of TARGET_DIR (not recursive)
  # Use find to handle filenames with spaces safely
  local file_list=()
  while IFS= read -r -d '' file; do
    file_list+=("$file")
  done < <(find "$TARGET_DIR" -maxdepth 1 -type f -print0)

  if [[ ${#file_list[@]} -eq 0 ]]; then
    log_info "No files found in $TARGET_DIR. Nothing to do."
    print_summary
    exit 0
  fi

  log_info "Found ${#file_list[@]} file(s). Starting organization…"
  echo ""

  # Process each file
  for file in "${file_list[@]}"; do
    process_file "$file"
  done

  print_summary
}

# Run!
main "$@"