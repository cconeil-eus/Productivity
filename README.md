# Productivity Automation Scripts

A collection of scripts to automate document processing and synchronization with Notion.

## Features

- **iA Writer to Notion**: Automatically sync markdown meeting notes from iA Writer to Notion
- **Slide Decks to Notion**: Convert PowerPoint presentations to PDF, extract content, and send to Notion

## Scripts

### 1. iA Writer to Notion (`ia2notion.sh`)

Sends the latest markdown file from iA Writer's Meetings directory to a Notion database.

**Usage:**
```bash
./ia2notion.sh
```

### 2. Slide Deck Processing

A suite of tools to process slide decks (PowerPoint and PDF) and extract their content to Notion.

#### Main Script: `process_slides.sh`

The main orchestration script that handles the entire workflow.

**Usage:**
```bash
# Process a single PowerPoint file
./process_slides.sh presentation.pptx

# Process a single PDF file
./process_slides.sh slides.pdf

# Process all files in a directory
./process_slides.sh -r ~/Documents/Presentations

# Process with custom Notion settings
./process_slides.sh -k YOUR_API_KEY -d YOUR_DATABASE_ID presentation.pptx

# Dry run to see what would be processed
./process_slides.sh --dry-run -r ~/Documents/Presentations
```

**Options:**
- `-h, --help`: Show help message
- `-k, --api-key KEY`: Notion API key
- `-d, --database ID`: Notion database ID
- `-o, --output-dir DIR`: Output directory for converted PDFs
- `-r, --recursive`: Process directories recursively
- `--keep-temp`: Keep temporary files after processing
- `--dry-run`: Show what would be processed without actually doing it

#### Component Scripts

These scripts are used internally by `process_slides.sh` but can also be used independently:

**`convert_to_pdf.sh`** - Convert PowerPoint to PDF
```bash
./convert_to_pdf.sh presentation.pptx [output_directory]
```

**`extract_pdf_content.py`** - Extract text from PDF slides
```bash
./extract_pdf_content.py slides.pdf > output.json
```

**`slides2notion.sh`** - Send extracted content to Notion
```bash
./slides2notion.sh content.json [api_key] [database_id]
```

## Setup

### Prerequisites

1. **Python 3** with pip
2. **LibreOffice** (for PowerPoint to PDF conversion)
3. **jq** (for JSON processing)
4. **curl** (for API requests)

### Installation

1. Install required Python packages:
```bash
pip3 install --user pypdf
```

2. Make scripts executable:
```bash
chmod +x *.sh *.py
```

3. Configure Notion credentials:
   - Get your Notion API key from https://www.notion.so/my-integrations
   - Get your database ID from the database URL or properties
   - Create a `.env` file from the template:
     ```bash
     cp .env.example .env
     ```
   - Edit `.env` and add your credentials:
     ```bash
     NOTION_API_KEY=your_actual_api_key_here
     DATABASE_ID=your_actual_database_id_here
     ```
   - Load the environment variables:
     ```bash
     source .env
     ```
   - Or pass credentials via command-line arguments (see usage below)

## Configuration

### Environment Variables

You can configure the scripts using environment variables:

```bash
export NOTION_API_KEY="your_api_key_here"
export DATABASE_ID="your_database_id_here"
export TEMP_DIR="/path/to/temp/directory"  # Optional, defaults to /tmp/slides_processing
```

### Notion Database Setup

For slide decks, your Notion database should have at least:
- A **Name** property (title type) - for the presentation title
- Optionally: **Date**, **Tags**, or other properties can be added in the future

The script will create a new page for each slide deck with:
- Title: The filename (without extension)
- Content: Each slide as a separate section with "Slide N" heading followed by the text content

## How It Works

### Slide Deck Processing Pipeline

1. **Conversion** (if needed): PowerPoint files (.ppt, .pptx) are converted to PDF using LibreOffice headless mode
2. **Extraction**: Text content is extracted from each PDF page/slide using the pypdf library
3. **Formatting**: Content is structured as JSON with metadata and per-slide text
4. **Upload**: The structured content is sent to Notion via their API, creating a new page with headings for each slide

### Supported File Types

- **PowerPoint**: `.ppt`, `.pptx` (converted to PDF first)
- **PDF**: `.pdf` (processed directly)

## Examples

### Process a Single Presentation

```bash
./process_slides.sh ~/Documents/Q4-Review.pptx
```

### Batch Process All Presentations in a Directory

```bash
./process_slides.sh -r ~/Documents/Presentations/2024/
```

### Preview What Would Be Processed

```bash
./process_slides.sh --dry-run -r ~/Documents/Presentations/
```

### Use Custom Notion Settings

```bash
export NOTION_API_KEY="ntn_your_api_key"
export DATABASE_ID="your_database_id"
./process_slides.sh presentation.pptx
```

## Troubleshooting

### LibreOffice Conversion Issues

If PowerPoint conversion fails, ensure:
- LibreOffice is installed: `which libreoffice`
- The file is not corrupted
- You have write permissions to the output directory

### PDF Extraction Issues

If text extraction fails:
- Ensure the PDF is not image-based (scanned documents)
- For image-based PDFs, you'll need OCR (future enhancement)
- Check that pypdf is installed: `python3 -c "import pypdf"`

### Notion API Errors

Common issues:
- **401 Unauthorized**: Check your API key
- **404 Not Found**: Verify the database ID
- **403 Forbidden**: Ensure the integration has access to the database

To check your Notion setup:
```bash
curl -X POST 'https://api.notion.com/v1/pages' \
  -H "Authorization: Bearer YOUR_API_KEY" \
  -H "Notion-Version: 2022-06-28"
```

## Future Enhancements

Potential improvements:
- [ ] OCR support for image-based PDFs
- [ ] Extract images from slides
- [ ] Preserve formatting and styling
- [ ] Support for other presentation formats (Google Slides, Keynote)
- [ ] Progress bars for batch processing
- [ ] Duplicate detection
- [ ] Custom property mapping
- [ ] Export to other formats (Markdown, HTML)

## Security Notes

⚠️ **Important**: The scripts are designed with security best practices:
- **No hardcoded credentials**: API keys must be provided via environment variables or command-line arguments
- **`.env` file support**: Store credentials in `.env` file (automatically excluded from git via `.gitignore`)
- **GitHub push protection**: The repository is protected against accidental credential commits
- **Best practices**:
  - Never commit `.env` files with real credentials
  - Use Notion's OAuth for multi-user scenarios
  - Rotate API keys regularly
  - Limit integration permissions to only required databases

## License

These scripts are provided as-is for personal productivity automation.
