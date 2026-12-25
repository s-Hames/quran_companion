#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$PROJECT_ROOT"

# Read current version and build number from pubspec.yaml (e.g. 1.0.0+1)
CURRENT_LINE=$(grep -E '^version:' pubspec.yaml | head -n 1)
CURRENT_FULL=$(echo "$CURRENT_LINE" | awk '{print $2}' | tr -d '\r')
CURRENT_VER=$(echo "$CURRENT_FULL" | cut -d'+' -f1)
CURRENT_BUILD=$(echo "$CURRENT_FULL" | cut -d'+' -f2)
if ! [[ "$CURRENT_BUILD" =~ ^[0-9]+$ ]]; then
  CURRENT_BUILD=1
fi

INPUT_VER="$1"
if [ -z "$INPUT_VER" ]; then
  echo "Current pubspec.yaml version: $CURRENT_FULL"
  read -r -p "Enter new release version (e.g. 1.0.2): " INPUT_VER
fi

# Strip optional leading 'v'
VERSION="${INPUT_VER#v}"
if [ -z "$VERSION" ]; then
  echo "❌ Version cannot be empty."
  exit 1
fi

TAG="v$VERSION"

if git rev-parse "$TAG" >/dev/null 2>&1; then
  echo "❌ Tag $TAG already exists locally. Choose a new version."
  exit 1
fi

# Increment build number if version changed or keep increasing
NEW_BUILD=$((CURRENT_BUILD + 1))
NEW_FULL="${VERSION}+${NEW_BUILD}"

echo "📝 Updating pubspec.yaml version: $CURRENT_FULL -> $NEW_FULL"
sed -i '' -E "s/^version: .*/version: ${NEW_FULL}/" pubspec.yaml

echo "📦 Staging and committing changes..."
git add .
if ! git diff --cached --quiet; then
  git commit -m "Release $TAG"
else
  echo "ℹ️  No file changes to commit."
fi

echo "🚀 Pushing branch and tag $TAG..."
git push
git tag "$TAG"
git push origin "$TAG"

echo ""
echo "✅ Release $TAG triggered!"
echo "🔗 Watch build & release progress: https://github.com/s-Hames/quran_companion/actions"
