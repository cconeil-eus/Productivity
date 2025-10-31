#!/bin/bash
#
# Convert PowerPoint files (ppt, pptx) to PDF using LibreOffice
#

set -e

if [ $# -lt 1 ]; then
    echo "Usage: $0 <input_file> [output_directory]" >&2
    echo "Converts PowerPoint files to PDF format" >&2
    exit 1
fi

INPUT_FILE="$1"
OUTPUT_DIR="${2:-.}"

# Check if input file exists
if [ ! -f "$INPUT_FILE" ]; then
    echo "Error: File not found: $INPUT_FILE" >&2
    exit 1
fi

# Get file extension
EXTENSION="${INPUT_FILE##*.}"
EXTENSION_LOWER=$(echo "$EXTENSION" | tr '[:upper:]' '[:lower:]')

# Check if file is PowerPoint
if [[ "$EXTENSION_LOWER" != "ppt" && "$EXTENSION_LOWER" != "pptx" ]]; then
    echo "Error: File is not a PowerPoint file (.ppt or .pptx): $INPUT_FILE" >&2
    exit 1
fi

# Create output directory if it doesn't exist
mkdir -p "$OUTPUT_DIR"

# Convert to PDF using LibreOffice in headless mode
echo "Converting $INPUT_FILE to PDF..."
libreoffice --headless --convert-to pdf --outdir "$OUTPUT_DIR" "$INPUT_FILE"

# Get the output filename
BASENAME=$(basename "$INPUT_FILE")
FILENAME="${BASENAME%.*}"
OUTPUT_FILE="$OUTPUT_DIR/$FILENAME.pdf"

if [ -f "$OUTPUT_FILE" ]; then
    echo "Success! PDF created: $OUTPUT_FILE"
    echo "$OUTPUT_FILE"
else
    echo "Error: PDF conversion failed" >&2
    exit 1
fi
