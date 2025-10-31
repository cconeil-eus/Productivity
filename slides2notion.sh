#!/bin/bash
#
# Send extracted slide deck content to Notion
# Takes JSON output from extract_pdf_content.py and creates a Notion page
#

set -e

if [ $# -lt 1 ]; then
    echo "Usage: $0 <json_file> [notion_api_key] [database_id]" >&2
    echo "Sends slide deck content to Notion database" >&2
    exit 1
fi

JSON_FILE="$1"

# Get API key from parameter, environment, or fail
NOTION_API_KEY="${2:-${NOTION_API_KEY:-}}"
if [ -z "$NOTION_API_KEY" ]; then
    echo "Error: Notion API key not provided" >&2
    echo "Set NOTION_API_KEY environment variable or pass as second argument" >&2
    exit 1
fi

# Get database ID from parameter, environment, or fail
DATABASE_ID="${3:-${DATABASE_ID:-}}"
if [ -z "$DATABASE_ID" ]; then
    echo "Error: Notion database ID not provided" >&2
    echo "Set DATABASE_ID environment variable or pass as third argument" >&2
    exit 1
fi

# Check if JSON file exists
if [ ! -f "$JSON_FILE" ]; then
    echo "Error: JSON file not found: $JSON_FILE" >&2
    exit 1
fi

# Read and parse the JSON
if ! JSON_CONTENT=$(cat "$JSON_FILE"); then
    echo "Error: Could not read JSON file" >&2
    exit 1
fi

# Extract fields from JSON
TITLE=$(echo "$JSON_CONTENT" | jq -r '.title // .filename // "Untitled Presentation"')
NUM_PAGES=$(echo "$JSON_CONTENT" | jq -r '.num_pages // 0')
FILENAME=$(echo "$JSON_CONTENT" | jq -r '.filename // ""')

# Get current date
CREATED_DATE=$(date +%Y-%m-%d)

# Build the content blocks from pages
# Each page/slide will be a separate block with a heading and content
CHILDREN_BLOCKS=$(echo "$JSON_CONTENT" | jq -c '
  .pages | map(
    {
      object: "block",
      type: "heading_3",
      heading_3: {
        rich_text: [{
          type: "text",
          text: {
            content: ("Slide " + (.page_number | tostring))
          }
        }]
      }
    },
    {
      object: "block",
      type: "paragraph",
      paragraph: {
        rich_text: [{
          type: "text",
          text: {
            content: .content
          }
        }]
      }
    }
  ) | flatten
')

# Create the Notion page payload
PAYLOAD=$(jq -n \
  --arg title "$TITLE" \
  --arg filename "$FILENAME" \
  --argjson num_pages "$NUM_PAGES" \
  --arg date "$CREATED_DATE" \
  --argjson children "$CHILDREN_BLOCKS" \
  --arg database_id "$DATABASE_ID" \
  '{
    parent: { database_id: $database_id },
    properties: {
      "Name": {
        title: [
          {
            text: {
              content: $title
            }
          }
        ]
      }
    },
    children: $children
  }'
)

# Send the request to Notion's API
echo "Sending slide deck to Notion..."
echo "Title: $TITLE"
echo "Slides: $NUM_PAGES"
echo ""

RESPONSE=$(curl -s -w "\n%{http_code}" -X POST 'https://api.notion.com/v1/pages' \
  -H "Authorization: Bearer $NOTION_API_KEY" \
  -H "Content-Type: application/json" \
  -H "Notion-Version: 2022-06-28" \
  -d "$PAYLOAD")

# Extract HTTP status code and body
HTTP_STATUS=$(echo "$RESPONSE" | tail -n1)
RESPONSE_BODY=$(echo "$RESPONSE" | head -n-1)

if [ "$HTTP_STATUS" = "200" ]; then
    PAGE_URL=$(echo "$RESPONSE_BODY" | jq -r '.url // "unknown"')
    echo "Success! Page created in Notion"
    echo "URL: $PAGE_URL"
else
    echo "Error: Failed to create Notion page (HTTP $HTTP_STATUS)" >&2
    echo "$RESPONSE_BODY" | jq '.' >&2
    exit 1
fi
