#!/bin/bash
# Keeps Localizable.xcstrings and the spreadsheet for translators in step with the text in Sources/,
# then reports on each language.
#   ./scripts/sync-strings.sh          # updates both
#   ./scripts/sync-strings.sh --check  # changes nothing; fails if either is out of date
# Needs full Xcode, and Sparkle in Vendor/ (./build.sh fetches it).
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ $# -gt 1 || ( $# -eq 1 && "$1" != "--check" ) ]]; then
    echo "usage: $0 [--check]" >&2
    exit 1
fi

CATALOG="Localizable.xcstrings"
TEMPLATE="docs/translation-template.csv"
export PYTHONDONTWRITEBYTECODE=1
SPARKLE_DIR="$PWD/Vendor/VerifiedSparkle"

if ! xcrun --find xcstringstool >/dev/null 2>&1; then
    echo "error: xcstringstool not found. Install Xcode and select it with xcode-select." >&2
    exit 1
fi
if [[ ! -d "$SPARKLE_DIR" ]]; then
    echo "error: Sparkle is missing. Run ./build.sh first." >&2
    exit 1
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/strings"

# The compiler writes down every localizable string it sees, the same way Xcode does.
swiftc -Onone -target arm64-apple-macosx27.3 -parse-as-library -swift-version 6 \
    -F "$SPARKLE_DIR" -framework Sparkle \
    -emit-localized-strings -emit-localized-strings-path "$tmp/strings" \
    Sources/*/*.swift -o "$tmp/Disbar"

cp "$CATALOG" "$tmp/$CATALOG"
xcrun xcstringstool sync "$tmp/$CATALOG" --stringsdata "$tmp"/strings/*.stringsdata

if [[ "${1:-}" == "--check" ]]; then
    if ! python3 scripts/strings_report.py --same "$CATALOG" "$tmp/$CATALOG"; then
        echo "error: $CATALOG is out of date. Run ./scripts/sync-strings.sh and review the changes." >&2
        exit 1
    fi
    if ! python3 scripts/translation.py export | cmp -s - "$TEMPLATE"; then
        echo "error: $TEMPLATE is out of date. Run ./scripts/sync-strings.sh." >&2
        exit 1
    fi
else
    cp "$tmp/$CATALOG" "$CATALOG"
    python3 scripts/translation.py export > "$tmp/template.csv"
    cp "$tmp/template.csv" "$TEMPLATE"
fi
python3 scripts/strings_report.py "$CATALOG"
