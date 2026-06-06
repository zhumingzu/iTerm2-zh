#!/bin/bash
# iTerm2-zh: Uninstall - restore original NIBs
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ITERM_APP="/Applications/iTerm.app"
RESOURCES="$ITERM_APP/Contents/Resources"
BACKUP_DIR="$SCRIPT_DIR/.backup"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

echo ""
echo -e "${CYAN}╔══════════════════════════════════════╗${NC}"
echo -e "${CYAN}║   iTerm2-zh 卸载                    ║${NC}"
echo -e "${CYAN}╚══════════════════════════════════════╝${NC}"
echo ""

if [ ! -d "$BACKUP_DIR" ]; then
    echo -e "${RED}✗ 未找到备份，无法卸载${NC}"
    echo -e "  请重新安装 iTerm2"
    exit 1
fi

VERSION=$(cat "$BACKUP_DIR/.version" 2>/dev/null || echo "unknown")
echo -e "  备份版本: ${GREEN}${VERSION}${NC}"

# Check if current version matches backup
CURRENT_VERSION=$(defaults read "$ITERM_APP/Contents/Info.plist" CFBundleShortVersionString 2>/dev/null || echo "unknown")
if [ "$CURRENT_VERSION" != "$VERSION" ]; then
    echo -e "${YELLOW}⚠ 当前 iTerm2 版本 ($CURRENT_VERSION) 与备份版本 ($VERSION) 不同${NC}"
    echo -e "  恢复后可能不兼容，建议重新安装 iTerm2"
    echo ""
    read -p "  继续恢复？(y/N) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 0
    fi
fi

echo -e "  ${YELLOW}恢复原始 NIB 文件...${NC}"

COUNT=0
for f in "$BACKUP_DIR"/*.nib; do
    nib_name=$(basename "$f")
    if [ -f "$RESOURCES/$nib_name" ]; then
        cp "$f" "$RESOURCES/$nib_name"
        COUNT=$((COUNT + 1))
    fi
done

echo -e "  ${GREEN}✓ 恢复了 ${COUNT} 个 NIB 文件${NC}"

# Re-sign
echo -e "  ${YELLOW}重签名...${NC}"
codesign --force --deep --sign - "$ITERM_APP" 2>/dev/null
echo -e "  ${GREEN}✓ 签名完成${NC}"

echo ""
echo -e "${GREEN}╔══════════════════════════════════════╗${NC}"
echo -e "${GREEN}║   卸载完成！请重启 iTerm2          ║${NC}"
echo -e "${GREEN}╚══════════════════════════════════════╝${NC}"
echo ""
