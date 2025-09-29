#!/usr/bin/env pwsh

param(
    [switch]$Json,
    [Parameter(Mandatory=$true)]
    [string]$Category,
    [Parameter(ValueFromRemainingArguments)]
    [string[]]$Args
)

$DocTitle = $Args -join " "
if (-not $DocTitle) {
    Write-Error "Usage: $($MyInvocation.MyCommand.Name) [-Json] -Category <category> <document_title>"
    Write-Error "Categories: architecture, domain, integration, operations, reference"
    exit 1
}

# Function to find the repository root
function Find-RepoRoot {
    param([string]$StartPath)
    
    $dir = $StartPath
    while ($dir -ne [System.IO.Path]::GetPathRoot($dir)) {
        if ((Test-Path (Join-Path $dir ".git")) -or (Test-Path (Join-Path $dir ".specify"))) {
            return $dir
        }
        $dir = Split-Path $dir -Parent
    }
    return $null
}

$RepoRoot = Find-RepoRoot (Get-Location).Path
if (-not $RepoRoot) {
    Write-Error "Error: Not in a Specify project directory. Run 'specify init' first."
    exit 1
}

# Check if extended memory directory exists
$ExtendedDir = Join-Path $RepoRoot ".specify/memory/extended"
if (-not (Test-Path $ExtendedDir)) {
    Write-Error "Error: Extended memory directory not found. Ensure project was initialized with extended memory support."
    exit 1
}

# Validate category
$ValidCategories = @("architecture", "domain", "integration", "operations", "reference")
if ($Category -notin $ValidCategories) {
    Write-Error "Error: Invalid category '$Category'. Must be one of: $($ValidCategories -join ', ')"
    exit 1
}

# The DocTitle is actually the SHORT_TITLE passed from the AI (already truncated to ≤100 chars)
$ShortTitle = $DocTitle

# Generate timestamp prefix (YYYYMMDD-HHMMSS)
$Timestamp = Get-Date -Format "yyyyMMdd-HHmmss"

# Generate filename from short title (kebab-case) with timestamp prefix
$TitlePart = $ShortTitle.ToLower() -replace '[^a-z0-9]', '-' -replace '-+', '-' -replace '^-', '' -replace '-$', ''
$Filename = "$Timestamp-$TitlePart.md"

# Ensure total filename length is under 255 characters
if ($Filename.Length -gt 250) {
    # Calculate available space for title part (250 - timestamp - extension - separator)
    $AvailableLength = 250 - $Timestamp.Length - 4 - 1  # 4 for ".md", 1 for "-"
    $TitlePart = $TitlePart.Substring(0, $AvailableLength)
    $Filename = "$Timestamp-$TitlePart.md"
}

# Create category directory if it doesn't exist
$CategoryDir = Join-Path $ExtendedDir $Category
if (-not (Test-Path $CategoryDir)) {
    New-Item -ItemType Directory -Path $CategoryDir -Force | Out-Null
}

# Set up document file path
$DocFile = Join-Path $CategoryDir $Filename

# Check if document already exists
if (Test-Path $DocFile) {
    if (-not $Json) {
        $confirm = Read-Host "Document '$Filename' already exists in $Category. Update it? (y/N)"
        if ($confirm -notmatch '^[Yy]$') {
            Write-Error "Operation cancelled."
            exit 1
        }
    }
}

# Copy template to document location
$Template = Join-Path $RepoRoot ".specify/templates/extended-doc-template.md"
if (Test-Path $Template) {
    Copy-Item $Template $DocFile -Force
} else {
    # Create basic template if not found
    $BasicTemplate = @"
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
"@
    Set-Content -Path $DocFile -Value $BasicTemplate -Encoding UTF8
}

# Fill basic placeholders
$Today = Get-Date -Format "yyyy-MM-dd"
$content = Get-Content $DocFile -Raw
$content = $content -replace '\[DOC_TITLE\]', $DocTitle
$content = $content -replace '\[DOC_CATEGORY\]', $Category
$content = $content -replace '\[CREATION_DATE\]', $Today
$content = $content -replace '\[LAST_UPDATED\]', $Today
$content = $content -replace '\[DOC_VERSION\]', '1.0.0'
Set-Content -Path $DocFile -Value $content -Encoding UTF8

if ($Json) {
    $result = @{
        DOC_FILE = $DocFile
        DOC_CATEGORY = $Category
        FILENAME = $Filename
    }
    $result | ConvertTo-Json -Compress
} else {
    Write-Host "DOC_FILE: $DocFile"
    Write-Host "DOC_CATEGORY: $Category"
    Write-Host "FILENAME: $Filename"
    Write-Host "Document template created successfully!"
}
