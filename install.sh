#!/bin/bash
# iTerm2-zh: One-click Chinese localization for iTerm2
# https://github.com/zhumingzu/iTerm2-zh
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ITERM_APP="/Applications/iTerm.app"
RESOURCES="$ITERM_APP/Contents/Resources"
TRANSLATIONS="$SCRIPT_DIR/translations.json"
PATCH_SCRIPT="$SCRIPT_DIR/scripts/patch.py"
BACKUP_DIR="$SCRIPT_DIR/.backup"
WORK_DIR=$(mktemp -d)

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

cleanup() {
    rm -rf "$WORK_DIR"
}
trap cleanup EXIT

echo ""
echo -e "${CYAN}╔══════════════════════════════════════╗${NC}"
echo -e "${CYAN}║   iTerm2 简体中文汉化补丁           ║${NC}"
echo -e "${CYAN}╚══════════════════════════════════════╝${NC}"
echo ""

# 1. Check iTerm2
if [ ! -d "$ITERM_APP" ]; then
    echo -e "${RED}✗ 未找到 iTerm2，请先安装${NC}"
    exit 1
fi

VERSION=$(defaults read "$ITERM_APP/Contents/Info.plist" CFBundleShortVersionString 2>/dev/null || echo "unknown")
echo -e "  iTerm2 版本: ${GREEN}${VERSION}${NC}"

# 2. Check Python 3
if ! command -v python3 &>/dev/null; then
    echo -e "${RED}✗ 需要 Python 3${NC}"
    exit 1
fi
echo -e "  Python: $(python3 --version 2>&1)"

# 3. Check/install nibarchive
python3 -c "import nibarchive" 2>/dev/null || {
    echo -e "  ${YELLOW}安装 nibarchive 依赖...${NC}"
    pip3 install -q nibarchive 2>/dev/null || {
        VENV_DIR="$SCRIPT_DIR/.venv"
        python3 -m venv "$VENV_DIR"
        "$VENV_DIR/bin/pip" install -q nibarchive
        PYTHON="$VENV_DIR/bin/python3"
    }
}
PYTHON="${PYTHON:-python3}"

# 4. Download original iTerm2 matching installed version
VERSION_UNDERSCORE=$(echo "$VERSION" | tr '.' '_')
DOWNLOAD_URL="https://iterm2.com/downloads/stable/iTerm2-${VERSION_UNDERSCORE}.zip"
ORIGINAL_APP="$WORK_DIR/iTerm.app"

echo ""
echo -e "  ${YELLOW}下载原版 iTerm2 ${VERSION}...${NC}"
if curl -sL "$DOWNLOAD_URL" -o "$WORK_DIR/iTerm2.zip" 2>/dev/null && \
   unzip -qo "$WORK_DIR/iTerm2.zip" -d "$WORK_DIR/extracted" 2>/dev/null && \
   [ -d "$WORK_DIR/extracted/iTerm.app" ]; then
    mv "$WORK_DIR/extracted/iTerm.app" "$ORIGINAL_APP"
    echo -e "  ${GREEN}✓ 原版下载完成${NC}"
else
    echo -e "  ${RED}✗ 下载失败，请检查网络或版本号${NC}"
    echo -e "  ${YELLOW}提示: 可手动下载 iTerm2 zip 解压到 $WORK_DIR/iTerm.app${NC}"
    exit 1
fi

# 5. Backup original NIBs (first run only)
mkdir -p "$BACKUP_DIR"
BACKUP_MARKER="$BACKUP_DIR/.version"
if [ ! -f "$BACKUP_MARKER" ] || [ "$(cat "$BACKUP_MARKER")" != "$VERSION" ]; then
    echo -e "  ${YELLOW}备份原始 NIB 文件...${NC}"
    for f in "$RESOURCES"/*.nib; do
        cp "$f" "$BACKUP_DIR/$(basename "$f")"
    done
    echo "$VERSION" > "$BACKUP_MARKER"
    echo -e "  ${GREEN}✓ 备份完成${NC}"
fi

# 6. Patch all NIB files using content-aware matching
echo -e "  ${YELLOW}应用中文翻译补丁...${NC}"

TOTAL_PATCHED=0
NIB_COUNT=0

for nib_name in $(python3 -c "
import json
with open('$TRANSLATIONS') as f:
    data = json.load(f)
for name in sorted(data.keys()):
    if data[name]:
        print(name)
"); do
    old_nib="$ORIGINAL_APP/Contents/Resources/$nib_name"
    new_nib="$RESOURCES/$nib_name"

    if [ ! -f "$old_nib" ] || [ ! -f "$new_nib" ]; then
        continue
    fi

    # Copy to work dir for patching (preserve originals until we're done)
    cp "$new_nib" "$WORK_DIR/$nib_name"

    result=$($PYTHON "$PATCH_SCRIPT" "$old_nib" "$WORK_DIR/$nib_name" "$TRANSLATIONS" 2>&1)
    count=$(echo "$result" | grep -oP 'Patched \K\d+' || echo "0")

    if [ "$count" -gt 0 ] 2>/dev/null; then
        cp "$WORK_DIR/$nib_name" "$new_nib"
        TOTAL_PATCHED=$((TOTAL_PATCHED + count))
        NIB_COUNT=$((NIB_COUNT + 1))
    fi
done

echo -e "  ${GREEN}✓ 补丁完成: ${NIB_COUNT} 个 NIB, ${TOTAL_PATCHED} 条翻译${NC}"

# 7. Re-sign
echo -e "  ${YELLOW}重签名...${NC}"
codesign --force --deep --sign - "$ITERM_APP" 2>/dev/null
echo -e "  ${GREEN}✓ 签名完成${NC}"

echo ""
echo -e "${GREEN}╔══════════════════════════════════════╗${NC}"
echo -e "${GREEN}║   汉化完成！请重启 iTerm2          ║${NC}"
echo -e "${GREEN}╚══════════════════════════════════════╝${NC}"
echo ""
echo -e "  请 ${CYAN}Command+Q${NC} 完全退出 iTerm2 后重新打开"
echo -e "  卸载: ${CYAN}bash $SCRIPT_DIR/uninstall.sh${NC}"
echo ""
