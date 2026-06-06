<div align="center">

# 🇨🇳 iTerm2-zh

**iTerm2 简体中文汉化补丁**

[![License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![iTerm2](https://img.shields.io/badge/iTerm2-3.6.11-green.svg)](https://iterm2.com/)
[![Translations](https://img.shields.io/badge/翻译-2317_条-orange.svg)](#翻译覆盖范围)

通过 **NIBArchive 内容匹配**实现界面汉化，自动适配不同版本

与 [iTerm2 官方项目](https://github.com/gnachman/iTerm2) 无关

</div>

---

## ✨ 特性

- 🧠 **内容匹配** — 通过英文原文匹配翻译，而非硬编码 nib 对象索引，跨版本自动适配
- 📦 **一键安装** — 自动下载原版、匹配翻译、补丁、签名
- 🔄 **版本无关** — 支持任意 iTerm2 版本（需有对应原版下载）
- ↩️ **可卸载** — 一键恢复原始界面

## 🚀 安装

```bash
git clone https://github.com/zhumingzu/iTerm2-zh.git
cd iTerm2-zh
bash install.sh
```

安装脚本会自动：

1. 检测已安装的 iTerm2 版本
2. 下载对应版本的原版 iTerm2
3. 通过内容匹配找到正确的翻译位置
4. 应用中文翻译补丁
5. 重签名应用

安装完成后，**Command+Q** 完全退出 iTerm2 再重新打开即可。

### 前提条件

- macOS
- Python 3（macOS 自带）
- 网络连接（需下载原版 iTerm2）

## 🗑️ 卸载

```bash
bash uninstall.sh
```

从备份恢复所有原始 nib 文件并重签名。

## 📊 翻译覆盖范围

| 指标 | 数据 |
|------|------|
| 📦 NIB 文件数 | **70** |
| 📝 翻译条目数 | **2317** |

覆盖范围：

- 🍎 菜单栏（文件、编辑、视图、窗口等）
- ⚙️ 设置面板（所有标签页）
- 💬 对话框和提示信息
- 🔧 工具栏
- ⌨️ 快捷键设置

## ⚠️ 已知限制

- 部分文本在 iTerm2 源码中**硬编码**，无法通过 nib 补丁翻译
- iTerm2 更新后需要**重新运行**安装脚本
- 安装会移除原有代码签名并进行本地签名（ad-hoc signing），不影响正常使用

## 📐 翻译原则

- 📘 遵循 [Apple 官方中文本地化术语](https://developer.apple.com/cn/localization/)
- 🏷️ iTerm 品牌名保持英文
- 💻 技术术语（Shell、Terminal、xterm 等）保持英文
- ⌨️ 功能键、修饰键保持英文
- 🔣 格式化占位符（`%@`、`%d` 等）保持不变

## 🔧 技术原理

iTerm2 不使用 macOS 标准的 Base Internationalization，界面文本直接存储在 **NIBArchive** 二进制文件中。

传统汉化方案通过 nib 对象索引定位字符串（如 `25.NS.bytes`），但索引在不同版本间会变化，导致翻译失效。

本项目采用**内容匹配**策略：

1. 从原版 nib 提取英文字符串及其位置
2. 与翻译数据中的英文原文进行**内容匹配**（而非位置匹配）
3. 将匹配到的翻译写入新版本 nib 的正确位置

这意味着翻译数据只需维护一份，任何新版本只要英文原文没变，就能自动适配。

## 📁 项目结构

```
iTerm2-zh/
├── README.md              # 本文件
├── LICENSE                # MIT
├── install.sh             # 一键安装
├── uninstall.sh           # 一键卸载
├── translations.json      # 翻译数据（核心资产）
├── scripts/
│   └── patch.py           # 内容匹配补丁引擎
└── .backup/               # 原始 NIB 备份（安装后生成）
```

## 🤖 AI 部署指南

如果你想手动操作或集成到其他工具：

```bash
# 安装依赖
pip install nibarchive

# 单个 nib 补丁
python3 scripts/patch.py <原版.nib> <目标.nib> translations.json

# 批量补丁伪代码
for nib in nib_files:
    python3 scripts/patch.py original/$nib target/$nib translations.json

# 重签名
codesign --force --deep --sign - /Applications/iTerm.app
```

## 📄 License

[MIT](LICENSE)
