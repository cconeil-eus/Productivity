#!/usr/bin/env python3
"""
Extract text content from PDF files page by page.
Each page represents a slide in a presentation.
"""

import sys
import json
from pathlib import Path
from pypdf import PdfReader


def extract_pdf_content(pdf_path):
    """
    Extract text content from a PDF file, page by page.

    Args:
        pdf_path: Path to the PDF file

    Returns:
        dict: Dictionary containing metadata and page content
    """
    try:
        pdf_path = Path(pdf_path)

        if not pdf_path.exists():
            return {"error": f"File not found: {pdf_path}"}

        if not pdf_path.suffix.lower() == '.pdf':
            return {"error": f"Not a PDF file: {pdf_path}"}

        reader = PdfReader(str(pdf_path))

        # Extract metadata
        metadata = reader.metadata
        num_pages = len(reader.pages)

        # Extract text from each page
        pages = []
        for i, page in enumerate(reader.pages, 1):
            text = page.extract_text()
            pages.append({
                "page_number": i,
                "content": text.strip() if text else ""
            })

        result = {
            "filename": pdf_path.name,
            "title": pdf_path.stem,
            "num_pages": num_pages,
            "metadata": {
                "author": metadata.get("/Author", "") if metadata else "",
                "creator": metadata.get("/Creator", "") if metadata else "",
                "producer": metadata.get("/Producer", "") if metadata else "",
                "subject": metadata.get("/Subject", "") if metadata else "",
                "title": metadata.get("/Title", "") if metadata else ""
            },
            "pages": pages
        }

        return result

    except Exception as e:
        return {"error": f"Error processing PDF: {str(e)}"}


def main():
    if len(sys.argv) != 2:
        print("Usage: extract_pdf_content.py <pdf_file>", file=sys.stderr)
        sys.exit(1)

    pdf_path = sys.argv[1]
    result = extract_pdf_content(pdf_path)

    if "error" in result:
        print(json.dumps(result, indent=2), file=sys.stderr)
        sys.exit(1)

    # Output as JSON
    print(json.dumps(result, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
