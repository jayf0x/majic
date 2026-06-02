#!/bin/bash
set -e

VERSION="${1:-0.1.0}"
ZIP_ARCHIVE="Mejic-${VERSION}-arm64.zip"
DMG_ARCHIVE="Mejic-${VERSION}.dmg"

echo "→ Building release binary..."
swift build -c release

# ── Zip (flat — binary at root, required by brew + mise) ────────────────────
echo "→ Creating zip..."
zip -j "$ZIP_ARCHIVE" .build/release/Mejic
ZIP_SHA256=$(shasum -a 256 "$ZIP_ARCHIVE" | awk '{print $1}')
echo "  SHA256: $ZIP_SHA256"

# ── DMG ─────────────────────────────────────────────────────────────────────
echo "→ Building DMG..."
bash scripts/build-dmg.sh "$VERSION"

# ── Homebrew tap formula ─────────────────────────────────────────────────────
echo "→ Updating Homebrew formula..."
FORMULA="homebrew-tap/Formula/mejic.rb"
sed -i '' \
    -e "s|vVERSION_PLACEHOLDER|v${VERSION}|g" \
    -e "s|VERSION_PLACEHOLDER|${VERSION}|g" \
    -e "s|SHA256_PLACEHOLDER|${ZIP_SHA256}|g" \
    "$FORMULA"

# ── Git tag + push ────────────────────────────────────────────────────────────
echo "→ Tagging v${VERSION}..."
git tag -a "v${VERSION}" -m "Mejic v${VERSION}" 2>/dev/null || echo "  Tag already exists, skipping."
git push origin "v${VERSION}" 2>/dev/null || echo "  Tag already pushed."

# ── GitHub release ────────────────────────────────────────────────────────────
echo "→ Creating GitHub release..."
gh release create "v${VERSION}" \
    "$ZIP_ARCHIVE" \
    "$DMG_ARCHIVE" \
    --repo jayf0x/majic \
    --title "Mejic v${VERSION}" \
    --notes "## Mejic v${VERSION}

Menu bar app that adds custom right-click actions to Finder via macOS Services — no signing, no app extensions, no Xcode.

### Install

**Homebrew** (recommended):
\`\`\`bash
brew install jayf0x/majic/mejic
\`\`\`

**mise:**
\`\`\`bash
mise use -g ubi:jayf0x/majic
\`\`\`

**DMG:** Download \`Mejic-${VERSION}.dmg\`, open it, drag Mejic to Applications.

### Uninstall
- brew: \`brew uninstall mejic\`
- mise: \`mise uninstall -g ubi:jayf0x/majic\`
- DMG: delete \`/Applications/Mejic.app\`

### Requirements
- macOS 13+
- Apple Silicon (arm64)"

rm -f "$ZIP_ARCHIVE" "$DMG_ARCHIVE"

# ── Push updated tap formula ──────────────────────────────────────────────────
echo "→ Pushing Homebrew tap formula..."
(
    cd homebrew-tap
    git add Formula/mejic.rb
    git commit -m "Update mejic to v${VERSION}" 2>/dev/null || echo "  Nothing to commit."
    git push origin main
)

echo "✓ Released v${VERSION} — $(gh release view "v${VERSION}" --repo jayf0x/majic --json url -q .url)"
