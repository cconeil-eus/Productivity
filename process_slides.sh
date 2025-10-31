#!/bin/bash
#
# Main orchestration script to process slide decks and send to Notion
# Handles both PowerPoint and PDF files
#

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Configuration
TEMP_DIR="${TEMP_DIR:-/tmp/slides_processing}"
NOTION_API_KEY="${NOTION_API_KEY:-}"
DATABASE_ID="${DATABASE_ID:-}"

usage() {
    cat << EOF
Usage: $0 [OPTIONS] <file_or_directory>

Process slide decks (PowerPoint or PDF) and send content to Notion.

OPTIONS:
    -h, --help              Show this help message
    -k, --api-key KEY       Notion API key (required if not in environment)
    -d, --database ID       Notion database ID (required if not in environment)
    -o, --output-dir DIR    Output directory for converted PDFs (default: /tmp/slides_processing)
    -r, --recursive         Process directories recursively
    --keep-temp             Keep temporary files after processing
    --dry-run               Show what would be processed without actually doing it

EXAMPLES:
    # Process a single PowerPoint file
    $0 presentation.pptx

    # Process a single PDF file
    $0 slides.pdf

    # Process all files in a directory
    $0 -r ~/Documents/Presentations

    # Process with custom Notion settings
    $0 -k YOUR_API_KEY -d YOUR_DATABASE_ID presentation.pptx

EOF
}

# Parse command line arguments
RECURSIVE=false
KEEP_TEMP=false
DRY_RUN=false

while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            usage
            exit 0
            ;;
        -k|--api-key)
            NOTION_API_KEY="$2"
            shift 2
            ;;
        -d|--database)
            DATABASE_ID="$2"
            shift 2
            ;;
        -o|--output-dir)
            TEMP_DIR="$2"
            shift 2
            ;;
        -r|--recursive)
            RECURSIVE=true
            shift
            ;;
        --keep-temp)
            KEEP_TEMP=true
            shift
            ;;
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        -*)
            echo "Error: Unknown option: $1" >&2
            usage
            exit 1
            ;;
        *)
            INPUT="$1"
            shift
            ;;
    esac
done

if [ -z "$INPUT" ]; then
    echo "Error: No input file or directory specified" >&2
    usage
    exit 1
fi

if [ ! -e "$INPUT" ]; then
    echo "Error: File or directory not found: $INPUT" >&2
    exit 1
fi

# Validate Notion credentials (not needed for dry-run)
if [ "$DRY_RUN" = false ]; then
    if [ -z "$NOTION_API_KEY" ]; then
        echo "Error: Notion API key not provided" >&2
        echo "Set NOTION_API_KEY environment variable or use -k option" >&2
        exit 1
    fi

    if [ -z "$DATABASE_ID" ]; then
        echo "Error: Notion database ID not provided" >&2
        echo "Set DATABASE_ID environment variable or use -d option" >&2
        exit 1
    fi
fi

# Create temp directory
mkdir -p "$TEMP_DIR"

process_file() {
    local file="$1"
    local extension="${file##*.}"
    local extension_lower=$(echo "$extension" | tr '[:upper:]' '[:lower:]')
    local basename=$(basename "$file")
    local filename="${basename%.*}"

    echo ""
    echo "=========================================="
    echo "Processing: $file"
    echo "=========================================="

    if [ "$DRY_RUN" = true ]; then
        echo "[DRY RUN] Would process: $file"
        return 0
    fi

    local pdf_file=""

    # Convert PowerPoint to PDF if needed
    if [[ "$extension_lower" == "ppt" || "$extension_lower" == "pptx" ]]; then
        echo "Step 1/3: Converting PowerPoint to PDF..."
        pdf_file=$("$SCRIPT_DIR/convert_to_pdf.sh" "$file" "$TEMP_DIR" | tail -n1)

        if [ ! -f "$pdf_file" ]; then
            echo "Error: Conversion failed for $file" >&2
            return 1
        fi
    elif [[ "$extension_lower" == "pdf" ]]; then
        echo "Step 1/3: File is already PDF, skipping conversion"
        pdf_file="$file"
    else
        echo "Warning: Unsupported file type: $extension (skipping)" >&2
        return 0
    fi

    # Extract content from PDF
    echo "Step 2/3: Extracting content from PDF..."
    local json_file="$TEMP_DIR/${filename}.json"

    if ! "$SCRIPT_DIR/extract_pdf_content.py" "$pdf_file" > "$json_file"; then
        echo "Error: Content extraction failed for $pdf_file" >&2
        return 1
    fi

    # Send to Notion
    echo "Step 3/3: Sending to Notion..."
    if "$SCRIPT_DIR/slides2notion.sh" "$json_file" "$NOTION_API_KEY" "$DATABASE_ID"; then
        echo "✓ Successfully processed: $basename"

        # Clean up temp files if requested
        if [ "$KEEP_TEMP" = false ]; then
            rm -f "$json_file"
            if [[ "$extension_lower" == "ppt" || "$extension_lower" == "pptx" ]]; then
                rm -f "$pdf_file"
            fi
        fi
    else
        echo "Error: Failed to send to Notion: $file" >&2
        return 1
    fi
}

# Process input
if [ -f "$INPUT" ]; then
    # Single file
    process_file "$INPUT"
elif [ -d "$INPUT" ]; then
    # Directory
    echo "Processing directory: $INPUT"
    echo "Recursive: $RECURSIVE"
    echo ""

    if [ "$RECURSIVE" = true ]; then
        FIND_DEPTH=""
    else
        FIND_DEPTH="-maxdepth 1"
    fi

    # Find all PowerPoint and PDF files
    FILES=$(find "$INPUT" $FIND_DEPTH -type f \( -iname "*.ppt" -o -iname "*.pptx" -o -iname "*.pdf" \) | sort)

    if [ -z "$FILES" ]; then
        echo "No slide deck files found in $INPUT" >&2
        exit 0
    fi

    FILE_COUNT=$(echo "$FILES" | wc -l)
    echo "Found $FILE_COUNT file(s) to process"
    echo ""

    SUCCESS_COUNT=0
    FAIL_COUNT=0

    while IFS= read -r file; do
        if process_file "$file"; then
            ((SUCCESS_COUNT++))
        else
            ((FAIL_COUNT++))
        fi
    done <<< "$FILES"

    echo ""
    echo "=========================================="
    echo "Processing complete!"
    echo "Success: $SUCCESS_COUNT"
    echo "Failed: $FAIL_COUNT"
    echo "=========================================="

    if [ $FAIL_COUNT -gt 0 ]; then
        exit 1
    fi
else
    echo "Error: Input is neither a file nor directory: $INPUT" >&2
    exit 1
fi

if [ "$KEEP_TEMP" = false ] && [ -d "$TEMP_DIR" ]; then
    # Only remove if directory is empty or only contains our temp files
    rmdir "$TEMP_DIR" 2>/dev/null || true
fi

echo ""
echo "Done!"
