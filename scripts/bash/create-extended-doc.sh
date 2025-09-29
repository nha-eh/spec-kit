#!/usr/bin/env bash

set -e

JSON_MODE=false
CATEGORY=""
ARGS=()
for arg in "$@"; do
    case "$arg" in
        --json) JSON_MODE=true ;;
        --category=*) CATEGORY="${arg#--category=}" ;;
        --help|-h) 
            echo "Usage: $0 [--json] --category=<category> <document_title>"
            echo "Categories: architecture, domain, integration, operations, reference"
            exit 0 ;;
        *) ARGS+=("$arg") ;;
    esac
done

DOC_TITLE="${ARGS[*]}"
if [ -z "$DOC_TITLE" ]; then
    echo "Usage: $0 [--json] --category=<category> <document_title>" >&2
    exit 1
fi

# Category is now required
if [ -z "$CATEGORY" ]; then
    echo "Error: Category is required. Use --category=<category>" >&2
    echo "Categories: architecture, domain, integration, operations, reference" >&2
    exit 1
fi

# Function to find the repository root by searching for existing project markers
find_repo_root() {
    local dir="$1"
    while [ "$dir" != "/" ]; do
        if [ -d "$dir/.git" ] || [ -d "$dir/.specify" ]; then
            echo "$dir"
            return 0
        fi
        dir="$(dirname "$dir")"
    done
    echo ""
}

REPO_ROOT=$(find_repo_root "$(pwd)")
if [ -z "$REPO_ROOT" ]; then
    echo "Error: Not in a Specify project directory. Run 'specify init' first." >&2
    exit 1
fi

# Check if extended memory directory exists
EXTENDED_DIR="$REPO_ROOT/.specify/memory/extended"
if [ ! -d "$EXTENDED_DIR" ]; then
    echo "Error: Extended memory directory not found. Ensure project was initialized with extended memory support." >&2
    exit 1
fi

# Validate category
case "$CATEGORY" in
    architecture|domain|integration|operations|reference) ;;
    *) echo "Error: Invalid category '$CATEGORY'. Must be one of: architecture, domain, integration, operations, reference" >&2; exit 1 ;;
esac

# The DOC_TITLE is actually the SHORT_TITLE passed from the AI (already truncated to ≤100 chars)
SHORT_TITLE="$DOC_TITLE"

# Generate timestamp prefix (YYYYMMDD-HHMMSS)
TIMESTAMP=$(date +%Y%m%d-%H%M%S)

# Generate filename from short title (kebab-case) with timestamp prefix
TITLE_PART=$(echo "$SHORT_TITLE" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]/-/g' | sed 's/-\+/-/g' | sed 's/^-//' | sed 's/-$//')
FILENAME="${TIMESTAMP}-${TITLE_PART}.md"

# Ensure total filename length is under 255 characters
if [ ${#FILENAME} -gt 250 ]; then
    # Calculate available space for title part (250 - timestamp - extension - separator)
    AVAILABLE_LENGTH=$((250 - ${#TIMESTAMP} - 4 - 1))  # 4 for ".md", 1 for "-"
    TITLE_PART=$(echo "$TITLE_PART" | cut -c1-$AVAILABLE_LENGTH)
    FILENAME="${TIMESTAMP}-${TITLE_PART}.md"
fi

# Create category directory if it doesn't exist
CATEGORY_DIR="$EXTENDED_DIR/$CATEGORY"
mkdir -p "$CATEGORY_DIR"

# Set up document file path
DOC_FILE="$CATEGORY_DIR/$FILENAME"

# Check if document already exists
if [ -f "$DOC_FILE" ]; then
    if [ "$JSON_MODE" = false ]; then
        read -p "Document '$FILENAME' already exists in $CATEGORY. Update it? (y/N): " confirm
        if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
            echo "Operation cancelled." >&2
            exit 1
        fi
    fi
fi

# Copy template to document location
TEMPLATE="$REPO_ROOT/.specify/templates/extended-doc-template.md"
if [ -f "$TEMPLATE" ]; then
    cp "$TEMPLATE" "$DOC_FILE"
else
    # Create basic template if not found
    cat > "$DOC_FILE" << 'EOF'
# [DOC_TITLE]

## Overview

[DOC_OVERVIEW]

## Context

[DOC_CONTEXT]

## Content

### [SECTION_1_NAME]

[SECTION_1_CONTENT]

### [SECTION_2_NAME]

[SECTION_2_CONTENT]

## Related Documents

[RELATED_DOCS]

## References

[REFERENCES]

## Metadata

**Category**: [DOC_CATEGORY]
**Created**: [CREATION_DATE]
**Last Updated**: [LAST_UPDATED]
**Version**: [DOC_VERSION]
**Tags**: [DOC_TAGS]
EOF
fi

# Fill basic placeholders
TODAY=$(date +%Y-%m-%d)
sed -i.bak \
    -e "s/\[DOC_TITLE\]/$DOC_TITLE/g" \
    -e "s/\[DOC_CATEGORY\]/$CATEGORY/g" \
    -e "s/\[CREATION_DATE\]/$TODAY/g" \
    -e "s/\[LAST_UPDATED\]/$TODAY/g" \
    -e "s/\[DOC_VERSION\]/1.0.0/g" \
    "$DOC_FILE"

# Clean up backup file
rm -f "$DOC_FILE.bak"

if $JSON_MODE; then
    printf '{"DOC_FILE":"%s","DOC_CATEGORY":"%s","FILENAME":"%s"}\n' "$DOC_FILE" "$CATEGORY" "$FILENAME"
else
    echo "DOC_FILE: $DOC_FILE"
    echo "DOC_CATEGORY: $CATEGORY"
    echo "FILENAME: $FILENAME"
    echo "Document template created successfully!"
fi
