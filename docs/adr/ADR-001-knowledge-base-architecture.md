---
title: "ADR-001: Knowledge base architecture"
owner: human
tags: [adr, architecture, knowledge-base]
status: approved
last_reviewed: 2026-04-06
---

# ADR-001: Startup 知识库与文档管理架构

**状态:** Accepted  
**日期:** 2026-04-06  
**决策者:** 团队全体  
**标签:** `architecture`, `knowledge-base`, `multi-agent`, `documentation`

---

## 1. 背景与问题陈述

### 1.1 团队画像

1-3 人技术 Startup 团队，同时使用多个 agentic AI（Claude Code、Cursor、Devin 等）进行并发开发。核心挑战：

- 多个 AI agent 和人类同时在代码库/知识库上工作，彼此缺乏感知
- 文档漂移：Agent A 更新了 API 文档，Agent B 基于旧版本生成集成代码
- 知识碎片化：每个 agent 的上下文窗口里有不同的"事实"
- 架构决策冲突：两个 agent 各自做出不兼容的设计选择

### 1.2 设计原则

本架构从 CHAC 框架（Compensatory Human-AI Collaboration, Kong 2025）中提取了三个核心设计原则，并将其适配到多 agent 并发开发场景：

| 原则 | CHAC 原始表述 | 本架构适配 |
|------|--------------|-----------|
| 协议外部化 | AI 行为逻辑写在版本控制的 Markdown 协议文件中，而非硬编码 | `CLAUDE.md` + `ADR/` 目录作为所有 agent 的共享认知 |
| 可证伪信任 (BFT) | 不依赖 AI 的自我解释，通过外部可审计的元数据日志检测偏差 | Agent 在 PR 中写结构化意图声明，人类审查意图与变更的一致性 |
| 失败作为一等公民 | AI 的失败是系统进化的燃料，需要显式记录和分析 | `DRIFT_LOG.md` 记录每次 agent 偏离协议的事件及根因分析 |

---

## 2. 方案评估

### 2.1 候选方案

| 维度 | Notion | Obsidian + Git | Rclone + NAS |
|------|--------|---------------|-------------|
| Agent 读写方式 | MCP/API（结构化） | 文件系统（最简单） | 文件系统（需挂载） |
| 并发冲突处理 | 平台自动合并（block 级） | Git 三路合并（最成熟） | 最后写入胜出（最弱） |
| 搜索/检索 | 内置 AI 搜索（封闭） | 自建 RAG（灵活） | 自建（搭建成本高） |
| 成本 | ~$10/人/月 | 免费（Sync 可选 $4/人/月） | 硬件一次性 $300-1000 |
| 锁定风险 | 导出质量差，风险高 | 纯 Markdown，零锁定 | 零锁定 |
| 实时协作 | 原生支持 | 弱（依赖 Git 同步） | 无 |

### 2.2 决策

**选择 Obsidian + Git** 作为主方案。

核心理由：

1. **Agent 接入零阻抗**：所有 agentic 工具都能直接读写文件系统，不需要 API 集成
2. **Git 的合并机制**：经过几十年验证的并发解决方案，团队最熟悉的模式
3. **零锁定风险**：纯 Markdown 格式，任何时候可以迁移到任何平台
4. **文档与代码同仓库**：统一的版本控制、PR review 和 CI 检查流程

### 2.3 接受的取舍

- 放弃 Notion 的实时协作体验和丰富数据库视图
- 放弃 NAS 的物理数据控制权（用云备份补偿）
- 需要团队有 Git 工作流的基本纪律性

### 2.4 重新评估触发条件

以下情况应重新审视本决策：

- 团队扩展到 5+ 人且包含非技术成员
- 需要频繁与外部协作者（投资人、客户）共享文档
- 知识库规模超过 1000 篇文档，Obsidian 搜索性能不足

---

## 3. 架构设计

### 3.1 分层架构

```
┌─────────────────────────────────────────────────┐
│  协议层 (Protocol Layer)                          │
│  Git 版本控制的 Markdown 协议文件                    │
│  ┌───────────┐ ┌────────┐ ┌───────────┐ ┌──────┐ │
│  │ CLAUDE.md │ │ ADR/*  │ │OWNERSHIP  │ │DRIFT │ │
│  │           │ │        │ │.md        │ │_LOG  │ │
│  └───────────┘ └────────┘ └───────────┘ └──────┘ │
├─────────────────────────────────────────────────┤
│  Agent 层 (Agent Layer)                           │
│  ┌──────────┐ ┌──────────┐ ┌──────────┐          │
│  │ Agent A  │ │ Agent B  │ │ Agent C  │          │
│  │ 功能开发  │ │ 文档/测试 │ │ Review   │          │
│  └──────────┘ └──────────┘ └──────────┘          │
├─────────────────────────────────────────────────┤
│  知识库层 (Knowledge Base Layer)                   │
│  Obsidian Vault = docs/ 目录                      │
│  Markdown + Backlinks + Tags + Front Matter      │
├─────────────────────────────────────────────────┤
│  合并层 (Merge Layer)                             │
│  Git: 分支隔离 → PR → 人类 Review → CI 检查        │
└─────────────────────────────────────────────────┘
```

### 3.2 协议文件详细设计

#### `CLAUDE.md`（Agent 认知引导文件）

所有 agent 在启动时必须读取的项目级规范。等同于 CHAC 的 Boot Manifest。

内容结构：

- **身份**：项目名称、目标、当前阶段、技术栈概述
- **架构约定**：目录结构、命名规范、模块边界定义
- **文档规范**：API 变更须同步 docs/api/、架构决策须写 ADR、PR 须含意图声明
- **禁止事项**：不修改非自己负责的文件、不删除 ADR、不使用不可移植语法

#### `docs/ADR/` 目录（架构决策记录）

每个 ADR 遵循统一模板，包含：状态、日期、背景、候选方案、决策、取舍、重新评估条件。

#### `OWNERSHIP.md`（文档分区所有权）

明确路径到所有者的映射。示例：

- `docs/architecture/` → Human（仅人类可修改）
- `docs/api/` → Agent B
- `docs/ADR/` → All（任何人/agent 可提交，人类审批）
- `CLAUDE.md` → Human（仅人类可修改）

#### `DRIFT_LOG.md`（偏差记录）

每条记录包含：日期、责任 agent、严重性、描述、根因、修复措施、协议改进。

### 3.3 目录结构

```
project-root/
├── CLAUDE.md                    # Agent 认知引导（协议层）
├── OWNERSHIP.md                 # 文档分区所有权（协议层）
├── DRIFT_LOG.md                 # 偏差记录（协议层）
├── docs/                        # Obsidian Vault（知识库层）
│   ├── .obsidian/               # Obsidian 配置（gitignore 可选）
│   ├── ADR/                     # 架构决策记录
│   │   ├── _template.md
│   │   └── ADR-001-*.md
│   ├── architecture/            # 系统架构文档
│   ├── api/                     # API 参考文档
│   ├── runbooks/                # 运维手册
│   └── decisions/               # 产品决策记录
├── scripts/
│   ├── check-broken-links.sh    # CI 断链检查
│   ├── check-ownership.sh       # CI 所有权合规检查
│   ├── check-portability.sh     # CI 可移植语法检查
│   ├── convert-wikilinks.sh     # Wikilink 转标准链接
│   ├── migrate-to-notion.py     # 迁移脚本骨架（预留）
│   └── migrate-to-gdrive.sh     # 迁移脚本骨架（预留）
├── src/                         # 源代码
└── .github/
    └── workflows/
        └── doc-check.yml        # CI 配置
```

### 3.4 Git 工作流

分支策略：每个 agent 在独立分支工作，通过 PR 合并到 main。

规则：
- PR 描述必须包含「## 意图声明」段落
- CI 自动检查文档一致性、断链和可移植性
- 人类作为最终审核者

---

## 4. Tech Stack

### 4.1 核心组件

| 组件 | 选择 | 理由 |
|------|------|------|
| 存储格式 | Markdown + YAML front matter | 最通用，零锁定 |
| 版本控制 | Git (GitHub/GitLab) | 行业标准，成熟的合并机制 |
| 人类编辑器 | Obsidian | Backlink/Graph View，本地优先 |
| Agent 接入 | 文件系统直接操作 | 零集成成本 |
| CI/CD | GitHub Actions | 现有基础设施 |
| 搜索（早期） | Obsidian 内置搜索 | 零额外成本，文档数 < 200 够用 |
| 搜索（扩展） | ChromaDB / SQLite-vec | 本地 embedding 搜索，按需引入 |

### 4.2 文档格式约定

所有文档使用 YAML front matter：

```yaml
---
title: "文档标题"
owner: agent-b
created: 2026-04-06
updated: 2026-04-06
status: active           # active | draft | deprecated | archived
tags: [api, auth, v2]
related:
  - "[[ADR-003-authentication-flow]]"
---
```

约定：
- `owner` 字段对应 OWNERSHIP.md 中的分配
- `related` 字段使用 Obsidian wikilink 语法，保持人类可读
- `status` 字段标记文档生命周期
- 文档间引用使用相对路径

---

## 5. 备份方案

### 5.1 策略：3-2-1 原则

| 副本 | 位置 | 类型 | 频率 |
|------|------|------|------|
| 第 1 份 | GitHub 远程仓库 | 在线 + 完整历史 | 每次 push |
| 第 2 份 | Backblaze B2 / S3 | 云端冷备份 | 每日 (cron + rclone) |
| 第 3 份 | 团队成员本地 | 本地 Git 克隆 | 每次 pull |

### 5.2 Rclone 备份配置

```bash
#!/bin/bash
# backup-knowledge-base.sh
# Cron: 0 2 * * * /path/to/backup-knowledge-base.sh

BACKUP_DATE=$(date +%Y%m%d)
LOCAL_PATH="./docs"
REMOTE="b2:knowledge-base-backup"
VERSION_DIR="b2:knowledge-base-versions/${BACKUP_DATE}"

rclone sync "${LOCAL_PATH}" "${REMOTE}/current" \
  --backup-dir "${VERSION_DIR}" \
  --log-file /var/log/kb-backup.log \
  --log-level INFO

# 清理 90 天前的版本
rclone delete "b2:knowledge-base-versions" --min-age 90d
```

### 5.3 恢复验证

每季度执行恢复演练：从 B2 恢复 → 验证文件完整性 → 验证 backlink 有效性 → 验证 Git 历史。

---

## 6. 可迁移性

### 6.1 迁移成本矩阵

| 目标平台 | 内容迁移 | 链接保留 | 元数据保留 | 总体难度 |
|----------|---------|---------|-----------|---------|
| Google Drive | 直接上传 / Pandoc 转 Docs | 超链接（降级） | 丢失 | 低 |
| Notion | API 批量导入 | Page mention（两遍） | Multi-select | 中 |
| Logseq | 直接复制 | 完整保留 | 完整保留 | 极低 |
| Docusaurus / GitBook | 重组目录 + 导航配置 | 标准 MD 链接 | 部分保留 | 中 |
| Confluence | API 导入 | Confluence 链接 | 标签映射 | 高 |

### 6.2 可迁移性保障约定

1. 内容与元数据分离：正文纯 Markdown，元数据在 YAML front matter
2. 相对路径引用：所有文档间链接用相对路径
3. 避免不可移植语法：不使用 dataview 查询等 Obsidian 特有功能
4. CI 可移植性检查：自动检测不可移植语法的引入
5. 预留迁移脚本骨架：`scripts/migrate-to-notion.py`、`scripts/migrate-to-gdrive.sh`

### 6.3 Wikilink 转换工具

```bash
#!/bin/bash
# scripts/convert-wikilinks.sh
# 将 [[wikilink]] 转换为标准 Markdown 链接
SRC="${1:?用法: convert-wikilinks.sh <source-dir> <output-dir>}"
DST="${2:?用法: convert-wikilinks.sh <source-dir> <output-dir>}"

mkdir -p "$DST"
cp -r "$SRC"/* "$DST"/

find "$DST" -name "*.md" -exec sed -i.bak \
  -e 's/\[\[\([^]|]*\)|\([^]]*\)\]\]/[\2](\1.md)/g' \
  -e 's/\[\[\([^]]*\)\]\]/[\1](\1.md)/g' \
  {} \;

find "$DST" -name "*.bak" -delete
echo "转换完成: $DST"
```

---

## 7. CI 检查设计

### 7.1 GitHub Actions 配置

```yaml
name: Documentation Consistency Check
on:
  pull_request:
    paths: ['docs/**', 'src/**']

jobs:
  check-docs:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Check broken backlinks
        run: bash scripts/check-broken-links.sh
      - name: Check OWNERSHIP compliance
        run: bash scripts/check-ownership.sh
      - name: Check portable syntax
        run: bash scripts/check-portability.sh
      - name: Check intent statement in PR
        run: |
          if ! echo "${{ github.event.pull_request.body }}" | grep -q "## 意图声明"; then
            echo "::error::PR 描述中缺少「## 意图声明」段落"
            exit 1
          fi
```

### 7.2 断链检查脚本

```bash
#!/bin/bash
# scripts/check-broken-links.sh
VAULT="${1:-.}/docs"
ERRORS=0

grep -roh '\[\[[^]]*\]\]' "$VAULT" | sort -u | while read -r link; do
  target=$(echo "$link" | sed 's/\[\[//;s/\]\]//;s/|.*//')
  if ! find "$VAULT" -name "${target}.md" | grep -q .; then
    echo "::warning::断链: $link -> ${target}.md 不存在"
    ERRORS=$((ERRORS + 1))
  fi
done

exit $ERRORS
```

---

## 8. 启动清单

按优先级排列，预计总耗时半天：

- [ ] 创建 `docs/` 目录结构和 `.obsidian/` 配置
- [ ] 编写 `CLAUDE.md`（项目协议）
- [ ] 编写 `OWNERSHIP.md`（文档分区）
- [ ] 创建 `docs/ADR/_template.md`
- [ ] 配置 `.github/workflows/doc-check.yml`
- [ ] 编写 `scripts/check-broken-links.sh`
- [ ] 配置 Rclone 备份 cron job
- [ ] 团队成员各自配置 Obsidian 打开 `docs/` vault
- [ ] 将本 ADR 作为 `docs/ADR/ADR-001-knowledge-base-architecture.md` 提交

---

## 9. 参考

- Kong, J. (2025). *Mind Guarding Mind: A Framework for Compensatory Human-AI Collaboration.* CHAC Workbench. https://github.com/Anthrop-OS/chac-workbench
- Anthropic. (2026). *2026 Agentic Coding Trends Report.*
- Rath, A. (2026). *Agent Drift: Quantifying Behavioral Degradation in Multi-Agent LLM Systems.* arXiv:2601.04170.

---

*本 ADR 由人机协作生成。人类提供方向和价值判断，AI 执行架构设计和文档编写。*
