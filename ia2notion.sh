#!/bin/bash

# Get the latest markdown file from the Meetings directory
LATEST_FILE=$(ls -t ~/Library/Mobile\ Documents/27N4MQEA55~pro~writer/Documents/Meetings/*.md | head -n 1)
CONTENT=$(cat "$LATEST_FILE")

# Escape newlines and double quotes in the content
ESCAPED_CONTENT=$(echo "$CONTENT" | jq -Rs .)

# Extract only the date portion in YYYY-MM-DD format
CREATED_DATE=$(stat -f "%Sm" -t "%Y-%m-%d" "$LATEST_FILE")

# Create the JSON payload with the correct structure for the Meeting Date property
PAYLOAD=$(jq -n \
  --arg title "$(basename "$LATEST_FILE" .md)" \
  --arg content "$ESCAPED_CONTENT" \
  --arg date "$CREATED_DATE" \
  '{
    parent: { database_id: "1742727a352580a491c7df63845673a4" },
    properties: {
      "Meeting name": {
        title: [
          {
            text: { 
              content: $title 
            }
          }
        ]
      },
      "Meeting Date": {
        type: "date",
        date: { 
          start: $date 
        }
      }
    },
    children: [
      {
        object: "block",
        type: "paragraph",
        paragraph: {
          rich_text: [
            {
              text: {
                content: $content
              }
            }
          ]
        }
      }
    ]
  }'
)

# Send the request to Notion's API
curl -X POST 'https://api.notion.com/v1/pages' \
  -H "Authorization: Bearer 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" \
  -H "Content-Type: application/json" \
  -H "Notion-Version: 2022-06-28" \
  -d "$PAYLOAD"