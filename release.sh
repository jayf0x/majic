#!/bin/bash
set -e

VERSION="${1:-0.1.0}"
ARCHIVE="Mejic-${VERSION}-arm64.zip"

echo "→ Building release binary..."
swift build -c release

echo "→ Archiving..."
ditto -c -k --keepParent .build/release/Mejic "$ARCHIVE"

echo "→ Tagging v${VERSION}..."
git tag -a "v${VERSION}" -m "Mejic v${VERSION}" 2>/dev/null || echo "  Tag already exists, skipping."

echo "→ Pushing tag..."
git push origin "v${VERSION}" 2>/dev/null || echo "  Tag already pushed."

echo "→ Creating GitHub release..."
gh release create "v${VERSION}" \
    "$ARCHIVE" \
    --repo jayf0x/majic \
    --title "Mejic v${VERSION}" \
    --notes "## Mejic v${VERSION}

Menu bar app that adds custom right-click actions to Finder via macOS Services — no signing, no app extensions, no Xcode.

### What's new
- Optional global keyboard shortcut per command (recorded in the UI, registered via Carbon hotkeys)
- Shortcuts trigger on Finder's current selection — no click needed

### Install
\`\`\`bash
curl -L https://github.com/jayf0x/majic/releases/download/v${VERSION}/Mejic-${VERSION}-arm64.zip -o Mejic.zip
ditto -x -k Mejic.zip .
./Mejic
\`\`\`

### Requirements
- macOS 13+
- Apple Silicon (arm64)

### Build from source
\`\`\`bash
git clone https://github.com/jayf0x/majic
cd majic
swift build -c release
.build/release/Mejic
\`\`\`"

rm -f "$ARCHIVE"
echo "✓ Released v${VERSION} — $(gh release view "v${VERSION}" --repo jayf0x/majic --json url -q .url)"
