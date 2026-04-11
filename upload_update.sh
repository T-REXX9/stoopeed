#!/bin/bash

# StooPeed App Update Upload Script
# Usage: ./upload_update.sh <apk_file> <version> <build_number> <release_type> [platform]
# Example: ./upload_update.sh build/app/outputs/flutter-app-release.apk 1.0.1 2 patch android

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check arguments
if [ $# -lt 4 ]; then
    echo -e "${RED}Usage: $0 <apk_file> <version> <build_number> <release_type> [platform]${NC}"
    echo ""
    echo "Arguments:"
    echo "  apk_file      Path to APK or IPA file"
    echo "  version       Version string (e.g., 1.0.1)"
    echo "  build_number  Build number integer (e.g., 2)"
    echo "  release_type  major|minor|patch|critical"
    echo "  platform      android|ios|all (default: auto-detect)"
    echo ""
    echo "Example:"
    echo "  $0 build/app/outputs/flutter-app-release.apk 1.0.1 2 patch android"
    exit 1
fi

APK_FILE="$1"
VERSION="$2"
BUILD_NUMBER="$3"
RELEASE_TYPE="$4"
PLATFORM="${5:-.}"

# Validate APK file exists
if [ ! -f "$APK_FILE" ]; then
    echo -e "${RED}Error: File not found: $APK_FILE${NC}"
    exit 1
fi

# Auto-detect platform if not specified
if [ "$PLATFORM" = "." ]; then
    if [[ "$APK_FILE" == *.apk ]]; then
        PLATFORM="android"
    elif [[ "$APK_FILE" == *.ipa ]]; then
        PLATFORM="ios"
    else
        echo -e "${RED}Error: Could not detect platform. Please specify: android or ios${NC}"
        exit 1
    fi
fi

# Validate platform
if [[ ! "$PLATFORM" =~ ^(android|ios|all)$ ]]; then
    echo -e "${RED}Error: Invalid platform. Must be: android|ios|all${NC}"
    exit 1
fi

# Validate release type
if [[ ! "$RELEASE_TYPE" =~ ^(major|minor|patch|critical)$ ]]; then
    echo -e "${RED}Error: Invalid release type. Must be: major|minor|patch|critical${NC}"
    exit 1
fi

# Calculate file size and hash
FILE_SIZE=$(stat -f%z "$APK_FILE" 2>/dev/null || stat -c%s "$APK_FILE" 2>/dev/null)
FILE_HASH=$(shasum -a 256 "$APK_FILE" | awk '{print $1}')
FILENAME=$(basename "$APK_FILE")

echo -e "${YELLOW}=== StooPeed App Update Upload ===${NC}"
echo ""
echo "File:          $FILENAME"
echo "Version:       $VERSION"
echo "Build:         $BUILD_NUMBER"
echo "Platform:      $PLATFORM"
echo "Release Type:  $RELEASE_TYPE"
echo "Size:          $((FILE_SIZE / 1024 / 1024))MB"
echo "SHA256:        $FILE_HASH"
echo ""

# Get Supabase project reference
SUPABASE_PROJECT_REF="fevdccbmjejkzyofzwpx"  # From your project settings

echo -e "${YELLOW}Uploading to Supabase Storage...${NC}"
echo "Bucket: app-updates"
echo "Path: ${PLATFORM}/${VERSION}/${FILENAME}"
echo ""

# Construct the public URL (Supabase storage bucket path)
DOWNLOAD_URL="https://${SUPABASE_PROJECT_REF}.supabase.co/storage/v1/object/public/app-updates/${PLATFORM}/${VERSION}/${FILENAME}"

echo -e "${YELLOW}To upload, use Supabase dashboard or run:${NC}"
echo "supabase storage upload app-updates $APK_FILE --path ${PLATFORM}/${VERSION}/${FILENAME}"
echo ""
echo -e "${YELLOW}File will be available at:${NC}"
echo "$DOWNLOAD_URL"
echo ""

# Prompt for description
echo -e "${YELLOW}Enter description (or press Enter to skip):${NC}"
read -r DESCRIPTION

# Generate SQL insert statement
echo ""
echo -e "${YELLOW}=== SQL to insert in Supabase console ===${NC}"
echo ""
cat << EOF
insert into public.app_updates (
  version,
  build_number,
  platform,
  release_type,
  description,
  download_url,
  file_size_bytes,
  file_hash,
  created_by
) values (
  '$VERSION',
  $BUILD_NUMBER,
  '$PLATFORM',
  '$RELEASE_TYPE',
  '$DESCRIPTION',
  '$DOWNLOAD_URL',
  $FILE_SIZE,
  '$FILE_HASH',
  (select id from public.profiles where account_role = 'admin' limit 1)
);
EOF

echo ""
echo -e "${GREEN}✓ Copy the SQL above and run it in Supabase console${NC}"
echo ""
echo -e "${YELLOW}Rollout options:${NC}"
echo ""
echo "Start gradual rollout (25%):"
echo "  UPDATE public.app_updates SET rollout_percentage = 25 WHERE version = '$VERSION';"
echo ""
echo "Increase to 50%:"
echo "  UPDATE public.app_updates SET rollout_percentage = 50 WHERE version = '$VERSION';"
echo ""
echo "Full rollout (100%):"
echo "  UPDATE public.app_updates SET rollout_percentage = 100 WHERE version = '$VERSION';"
echo ""
echo "Make mandatory:"
echo "  UPDATE public.app_updates SET is_mandatory = true WHERE version = '$VERSION';"
echo ""
