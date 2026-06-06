<div align="center">

<img src="https://img.shields.io/badge/iTerm2-3.6.11-blue?style=for-the-badge&logo=iterm2&logoColor=white" alt="iTerm2">
<img src="https://img.shields.io/badge/macOS-required-red?style=for-the-badge&logo=apple&logoColor=white" alt="macOS">
<img src="https://img.shields.io/badge/License-MIT-green?style=for-the-badge" alt="License">

# 🇨🇳 iTerm2-zh

**iTerm2 简体中文汉化补丁**

通过 **NIBArchive 内容匹配**实现界面汉化，自动适配不同版本

[![GitHub stars](https://img.shields.io/github/stars/zhumingzu/iTerm2-zh?style=social)](https://github.com/zhumingzu/iTerm2-zh)
[![GitHub forks](https://img.shields.io/github/forks/zhumingzu/iTerm2-zh?style=social)](https://github.com/zhumingzu/iTerm2-zh)

</div>

---

## ✨ 为什么选择这个项目？

传统汉化方案把翻译和 nib 对象索引**硬绑定**，iTerm2 一更新就全部失效。

本项目采用**内容匹配**策略 — 通过英文原文定位翻译，而非依赖 nib 内部索引。这意味着：

- 🔄 **版本更新后**只需重新运行安装脚本
- 🧠 **自动适配** — 英文原文没变的字符串，翻译自动跟随
- 📦 **翻译数据独立** — 不绑定特定版本的 nib 结构

## 🚀 快速开始

```bash
# 克隆项目
git clone https://github.com/zhumingzu/iTerm2-zh.git
cd iTerm2-zh

# 一键汉化
bash install.sh
```

然后 **⌘ Command+Q** 完全退出 iTerm2，重新打开即可看到中文界面。

> **前提条件：** macOS + Python 3（系统自带）+ 网络连接（需下载原版 iTerm2）

## 🗑️ 卸载

```bash
bash uninstall.sh
```

从备份恢复所有原始 nib 文件并重签名，iTerm2 恢复英文界面。

## 📊 翻译覆盖范围

| 指标 | 数据 |
|:-----|:-----|
| 📦 NIB 文件 | 70 个 |
| 📝 翻译条目 | 2317 条 |

<details>
<summary>📋 覆盖详情（点击展开）</summary>

- 🍎 **菜单栏** — 文件、编辑、视图、窗口、Shell 等全部菜单
- ⚙️ **设置面板** — 通用、外观、Profiles、快捷键、高级等所有标签页
- 💬 **对话框** — 确认、警告、错误提示
- 🔧 **工具栏** — 状态栏组件、标签页
- ⌨️ **快捷键设置** — 按键绑定面板
- 🔍 **搜索/查找** — 查找面板、全局搜索
- 📡 **SSH 配置** — SSH 连接管理窗口
- 📜 **脚本控制台** — 脚本管理界面

</details>

## ⚠️ 已知限制

- 部分文本在源码中**硬编码**，无法通过 nib 补丁翻译
- iTerm2 更新后需**重新运行** `install.sh`
- 安装会移除原有代码签名并进行本地签名（ad-hoc signing），不影响正常使用

## 📐 翻译原则

| 原则 | 说明 |
|:-----|:-----|
| 📘 Apple 术语 | 遵循 [Apple 官方中文本地化术语](https://developer.apple.com/cn/localization/) |
| 🏷️ 品牌名 | iTerm2 保持英文 |
| 💻 技术术语 | Shell、Terminal、xterm 等保持英文 |
| ⌨️ 按键名 | Command、Option、Control 等保持英文 |
| 🔣 占位符 | `%@`、`%d` 等格式化符号保持不变 |

## 🔧 技术原理

```
┌─────────────────────────────────────────────────────┐
│                   iTerm2 NIB 文件                    │
│                                                     │
│   ┌──────────┐  ┌──────────┐  ┌──────────┐         │
│   │ Object 0 │  │ Object 1 │  │ Object 2 │  ...    │
│   │"File"    │  │"Edit"    │  │"View"    │         │
│   └──────────┘  └──────────┘  └──────────┘         │
│                                                     │
│   传统方案: 按索引定位 (Object 0 → "文件")           │
│   ❌ 版本更新后索引变化 → 翻译失效                    │
│                                                     │
│   本项目: 按内容匹配 ("File" → "文件")               │
│   ✅ 只要英文原文不变 → 翻译自动适配                  │
└─────────────────────────────────────────────────────┘
```

**流程：**

1. 下载与已安装版本对应的原版 iTerm2
2. 从原版 nib 提取英文字符串及其位置
3. 与翻译数据中的英文原文进行**内容匹配**
4. 将匹配到的翻译写入当前版本 nib 的正确位置
5. 重签名应用

## 📁 项目结构

```
iTerm2-zh/
├── README.md              # 本文件
├── LICENSE                # MIT 许可证
├── install.sh             # 一键安装
├── uninstall.sh           # 一键卸载
├── translations.json      # 翻译数据（2317 条）
└── scripts/
    └── patch.py           # 内容匹配补丁引擎
```

## 🤖 手动部署 / AI 集成

```bash
# 安装依赖
pip install nibarchive

# 单文件补丁
python3 scripts/patch.py <原版.nib> <目标.nib> translations.json

# 重签名
codesign --force --deep --sign - /Applications/iTerm.app
```

## 🙏 致谢

- [iTerm2](https://iterm2.com/) — macOS 上最强大的终端模拟器
- [nibarchive](https://pypi.org/project/nibarchive/) — NIBArchive 解析库
- 翻译参考 [Apple 官方中文本地化术语](https://developer.apple.com/cn/localization/)

## 📄 License

[MIT](LICENSE) © [zhumingzu](https://github.com/zhumingzu)
