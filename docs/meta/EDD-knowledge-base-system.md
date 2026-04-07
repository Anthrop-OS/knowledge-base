---
title: "EDD: Agentic knowledge base system"
owner: human
tags: [meta, edd, engineering]
status: current
last_reviewed: 2026-04-06
---

# EDD: Agentic 知识库与文档管理系统 — 工程设计文档

| 字段 | 值 |
|------|-----|
| **版本** | v1.0 |
| **日期** | 2026-04-06 |
| **状态** | 草案 |
| **关联 PRD** | PRD-knowledge-base-system.md |
| **关联 ADR** | ADR-001-knowledge-base-architecture.md |
| **作者** | [待定] |

---

## 1. 工程概述

### 1.1 系统定位

本系统不是一个传统意义上的软件产品，而是一套**约定 + 工具链 + 自动化检查**的组合。它没有自定义的服务端组件，没有数据库，没有 API server。所有"智能"来自 agent 对协议文件的遵守和 CI 脚本对规则的强制执行。

这是一个关键的架构决策：对 1-3 人 startup 来说，维护基础设施的机会成本远高于维护约定的成本。

### 1.2 设计约束

| 约束 | 来源 | 影响 |
|------|------|------|
| 零自定义后端 | 团队规模限制 | 所有逻辑通过文件系统 + Git + CI 实现 |
| Markdown-only | 可迁移性要求 | 不使用任何私有文档格式 |
| Git 作为唯一同步机制 | 成熟度和可靠性要求 | 不实现实时协作 |
| Agent 通过文件系统接入 | 零集成成本要求 | 不依赖任何平台 API |
| 680px 以下的 Obsidian 面板宽度 | 编辑体验 | 文档表格不超过 4 列 |

---

## 2. 系统架构

### 2.1 层次模型

```
┌─────────────────────────────────────────────────┐
│                 协议层 (Protocol)                  │
│   CLAUDE.md  OWNERSHIP.md  DRIFT_LOG.md  ADR/*   │
│          ↑ 人类维护  ↓ Agent/CI 读取              │
├─────────────────────────────────────────────────┤
│                 操作层 (Operation)                 │
│  ┌──────────┐ ┌──────────┐ ┌──────────┐         │
│  │ Agent A  │ │ Agent B  │ │ Agent C  │         │
│  │ feature  │ │ docs/test│ │ review   │         │
│  └────┬─────┘ └────┬─────┘ └────┬─────┘         │
│       │ branch      │ branch     │ branch        │
├───────┴─────────────┴────────────┴──────────────┤
│                 存储层 (Storage)                   │
│  ┌──────────────────────────────────────────┐    │
│  │         docs/ (Obsidian Vault)            │    │
│  │  architecture/ api/ adr/ runbooks/ meta/  │    │
│  └──────────────────────────────────────────┘    │
│  ┌──────────────────────────────────────────┐    │
│  │         Git (Merge + History)             │    │
│  │  branch isolation → PR → human review     │    │
│  └──────────────────────────────────────────┘    │
├─────────────────────────────────────────────────┤
│                 验证层 (Validation)                │
│  CI: orphan links │ ownership │ doc accompany     │
│      front matter │ portability │ drift detect     │
├─────────────────────────────────────────────────┤
│                 备份层 (Backup)                    │
│  GitHub (primary) → Backblaze B2 (cold)           │
│  Local clones (natural redundancy)                │
└─────────────────────────────────────────────────┘
```

### 2.2 数据流

#### 正常写入流

```
Human 发出指令
  → Agent 读取 CLAUDE.md (获取规范)
  → Agent 读取 OWNERSHIP.md (确认权限)
  → Agent 读取 docs/architecture/*.md (获取上下文)
  → Agent 在独立分支上修改代码 + 文档
  → Agent 提交 commit (含意图声明)
  → Agent 发起 PR
  → CI 运行验证层检查
  → Human review PR
  → 合并到 main
  → Rclone 同步备份
```

#### 偏差处理流

```
CI 检测到偏差 (或 Human 在 review 时发现)
  → 在 PR 中标注告警
  → Human 记录到 DRIFT_LOG.md
  → Human 分析根因
  → Human 更新协议文件 (CLAUDE.md / OWNERSHIP.md)
  → 下一轮 Agent 启动时读取更新后的协议
  → 偏差闭环
```

---

## 3. 目录结构详细设计

### 3.1 完整目录树

```
project-root/
├── CLAUDE.md                          # Agent 认知引导 (P0)
├── README.md                          # 项目说明 (面向人类)
│
├── docs/                              # Obsidian Vault 根目录
│   ├── .obsidian/                     # Obsidian 配置
│   │   └── .gitkeep                   # 或完整提交 (见 §3.2)
│   │
│   ├── architecture/                  # 架构文档
│   │   ├── _index.md                  # 目录导航页
│   │   ├── system-overview.md         # 系统全景
│   │   ├── module-boundaries.md       # 模块边界定义
│   │   ├── data-flow.md              # 数据流图
│   │   └── tech-stack.md             # 技术选型说明
│   │
│   ├── api/                           # API 参考文档
│   │   ├── _index.md
│   │   ├── users.md                   # /api/users 端点
│   │   ├── orders.md                  # /api/orders 端点
│   │   └── _template.md              # API 文档模板
│   │
│   ├── adr/                           # 架构决策记录
│   │   ├── _index.md
│   │   ├── ADR-001-knowledge-base-architecture.md
│   │   └── _template.md              # ADR 模板
│   │
│   ├── runbooks/                      # 运维手册
│   │   ├── _index.md
│   │   ├── deployment.md
│   │   ├── incident-response.md
│   │   └── _template.md
│   │
│   └── meta/                          # 元文档
│       ├── OWNERSHIP.md               # 文档所有权映射
│       ├── DRIFT_LOG.md               # Agent 偏差记录
│       ├── glossary.md                # 项目术语表
│       └── conventions.md             # 文档编写约定
│
├── src/                               # 源代码
│   └── ...
│
├── scripts/
│   ├── ci/
│   │   ├── doc-consistency.sh         # 文档一致性检查 (P0)
│   │   ├── ownership-check.sh         # 所有权越界检测 (P1)
│   │   └── portability-check.sh       # 可移植性检查 (P1)
│   └── migrate/
│       ├── to-notion.py               # 迁移脚本骨架 (P2)
│       ├── to-gdrive.py
│       └── convert-links.py           # wikilink 转换器
│
├── .github/
│   └── workflows/
│       └── docs-check.yml             # CI 工作流定义
│
├── backup/
│   └── rclone-backup.sh               # Rclone 备份脚本
│
└── .gitignore
```

### 3.2 .obsidian/ 目录的 Git 策略

**决策**：提交核心配置，忽略缓存和个人偏好。

```gitignore
# .gitignore 中的 Obsidian 配置
docs/.obsidian/workspace.json        # 个人窗口布局
docs/.obsidian/workspace-mobile.json
docs/.obsidian/cache/
docs/.obsidian/plugins/*/data.json   # 插件个人数据

# 提交以下内容（团队一致性）
# docs/.obsidian/app.json            # 核心设置
# docs/.obsidian/appearance.json     # 主题
# docs/.obsidian/community-plugins.json  # 插件列表
# docs/.obsidian/hotkeys.json        # 快捷键
```

理由：团队共享插件列表和核心设置保证体验一致，但窗口布局和插件个人数据属于个人偏好。

---

## 4. 协议文件设计

### 4.1 CLAUDE.md 规范

```markdown
# Project: [项目名称]

## Identity
[项目使命，一句话]

## Architecture

### Modules
| Module | Path | Responsibility | Owner |
|--------|------|----------------|-------|
| Auth | src/auth/ | 认证与授权 | Agent A |
| Users | src/api/users/ | 用户 CRUD | Agent A |
| Docs | docs/ | 文档维护 | Agent B |

### Boundaries
- Auth 模块不直接访问数据库，通过 Repository 层
- API 模块不包含业务逻辑，委托给 Service 层

## Rules

### 操作规范
1. 修改任何模块前，先读取 docs/architecture/ 下对应文档
2. 代码变更必须伴随相关文档更新（见 Doc Mapping）
3. 不得修改 CLAUDE.md 和 docs/meta/OWNERSHIP.md
4. 架构级决策必须写 ADR 并等待人类批准
5. PR 描述中必须包含结构化意图声明

### 命名约定
- Files: kebab-case (user-service.ts)
- Components: PascalCase (UserProfile)
- Variables: camelCase (userName)
- Database: snake_case (user_name)
- Docs: 与代码模块同名 (auth.md ↔ src/auth/)

### 文档规范
- 所有 docs/ 下的 .md 文件必须有 YAML front matter
- 文档间引用使用 [[wikilink]] 语法（Obsidian 兼容）
- 不使用 Obsidian dataview、Templater 等不可移植插件语法
- 代码示例使用 fenced code blocks 并标注语言

## Doc Mapping

| Code Path | Doc Path | 更新触发条件 |
|-----------|----------|-------------|
| src/api/users/ | docs/api/users.md | 端点签名或行为变更 |
| src/api/orders/ | docs/api/orders.md | 端点签名或行为变更 |
| src/auth/ | docs/architecture/auth.md | 认证流程变更 |
| 任何模块 | docs/adr/ADR-xxx.md | 架构级设计决策 |
| scripts/ci/ | docs/runbooks/ci.md | CI 流程变更 |

## Intent Declaration Template

PR 描述必须包含以下结构：

    ## Intent
    - **Goal**: [本次变更的目的]
    - **Modules affected**: [涉及的代码和文档路径]
    - **Protocol reference**: [依据 CLAUDE.md 的哪条规则]
    - **Doc changes**: [文档变更摘要，或"无需文档更新"及理由]
    - **Risk**: [低/中/高] — [简述]
```

### 4.2 OWNERSHIP.md 规范

```markdown
# 文档所有权映射

> 本文件定义每个文档目录的主要维护者。
> 只有人类可以修改本文件。
> 越界修改不会被阻止，但会触发 CI 告警并记录到 DRIFT_LOG。

## 所有权表

| 目录 | 主要维护者 | 审核者 | 说明 |
|------|-----------|--------|------|
| docs/architecture/ | Human | — | 架构决策需人类直接参与 |
| docs/api/ | Agent B | Human | Agent 从代码生成，人类审核 |
| docs/adr/ | 发起者 | Human | 任何人/agent 均可发起，人类批准 |
| docs/runbooks/ | Agent B | Human | Agent 起草，人类验证可操作性 |
| docs/meta/ | Human | — | 元文档仅人类维护 |
| CLAUDE.md | Human | — | Agent 协议仅人类修改 |

## 越界处理流程

1. CI 检测到 Agent A 修改了 docs/architecture/ 下的文件
2. PR 中自动添加 [OWNERSHIP WARNING] 标签
3. Human 在 review 时决定：接受（更新 OWNERSHIP）或拒绝
4. 事件记录到 DRIFT_LOG
```

### 4.3 DRIFT_LOG.md 规范

```markdown
# Agent 偏差记录

> 记录所有 agent 偏离协议的事件，用于协议迭代和趋势分析。
> 格式化为逆序（最新在上），便于快速查阅。

## 统计

| 月份 | 总事件数 | 协议漂移 | 所有权越界 | 文档遗漏 |
|------|---------|---------|-----------|---------|
| 2026-04 | 0 | 0 | 0 | 0 |

---

## 事件记录

### DRIFT-[YYYY-MM-DD]-[序号]

- **Agent**: [Agent 标识]
- **发现者**: [Human / Agent C / CI]
- **偏差类型**: 协议漂移 / 事实错误 / 所有权越界 / 文档遗漏
- **描述**: [具体发生了什么]
- **影响范围**: [受影响的文件和模块]
- **根因分析**: [为什么会发生——协议不够清晰？上下文不足？]
- **修复措施**: [具体做了什么修复]
- **协议变更**: [是否更新了 CLAUDE.md 或 OWNERSHIP.md，如何更新]
- **状态**: 已发现 / 分析中 / 已修复 / 已闭环
```

---

## 5. CI 验证层设计

### 5.1 doc-consistency.sh（P0）

```bash
#!/bin/bash
# scripts/ci/doc-consistency.sh
# 文档一致性检查 — 在 PR CI 中运行

set -euo pipefail

ERRORS=0
WARNINGS=0

echo "╔══════════════════════════════════════╗"
echo "║   Knowledge Base Consistency Check   ║"
echo "╚══════════════════════════════════════╝"

# ─── 1. 孤立 backlink 检测 ───
echo ""
echo "▶ [1/4] Checking orphan backlinks..."

find docs/ -name '*.md' -not -path '*/\.obsidian/*' -print0 | \
  xargs -0 grep -oh '\[\[[^]]*\]\]' 2>/dev/null | \
  sed 's/\[\[//g; s/\]\]//g; s/|.*//; s/#.*//' | \
  sort -u | while read -r link; do
    # 搜索目标文件（支持不带 .md 后缀的引用）
    if ! find docs/ -name "${link}.md" -o -name "${link}" 2>/dev/null | grep -q .; then
      echo "  ✗ Orphan: [[${link}]]"
      ERRORS=$((ERRORS+1))
    fi
  done

# ─── 2. Front matter 完整性 ───
echo ""
echo "▶ [2/4] Checking front matter..."

REQUIRED_FIELDS="title owner tags status"

find docs/ -name '*.md' \
  -not -path '*/\.obsidian/*' \
  -not -name '_template.md' \
  -not -name '_index.md' \
  -print0 | while IFS= read -r -d '' file; do

  # 检查是否有 front matter
  if ! head -1 "$file" | grep -q '^---$'; then
    echo "  ✗ Missing front matter: $file"
    ERRORS=$((ERRORS+1))
    continue
  fi

  # 提取 front matter 内容
  FM=$(sed -n '/^---$/,/^---$/p' "$file" | sed '1d;$d')

  for field in $REQUIRED_FIELDS; do
    if ! echo "$FM" | grep -q "^${field}:"; then
      echo "  △ Missing field '${field}': $file"
      WARNINGS=$((WARNINGS+1))
    fi
  done
done

# ─── 3. 代码-文档伴随检查 ───
echo ""
echo "▶ [3/4] Checking doc accompaniment..."

# 获取本 PR 变更的文件列表
CHANGED_FILES=$(git diff --name-only origin/main...HEAD 2>/dev/null || \
                git diff --name-only HEAD~1 2>/dev/null || echo "")

# 定义 code → doc 映射
declare -A CODE_DOC_MAP=(
  ["src/api/users"]="docs/api/users.md"
  ["src/api/orders"]="docs/api/orders.md"
  ["src/auth"]="docs/architecture/auth.md"
)

for code_path in "${!CODE_DOC_MAP[@]}"; do
  doc_path="${CODE_DOC_MAP[$code_path]}"
  if echo "$CHANGED_FILES" | grep -q "^${code_path}/"; then
    if ! echo "$CHANGED_FILES" | grep -q "^${doc_path}"; then
      echo "  ✗ Code changed in ${code_path}/ but ${doc_path} not updated"
      ERRORS=$((ERRORS+1))
    fi
  fi
done

# ─── 4. 相对路径检查 ───
echo ""
echo "▶ [4/4] Checking for absolute paths..."

find docs/ -name '*.md' -not -path '*/\.obsidian/*' -print0 | \
  xargs -0 grep -n '](/[^)]' 2>/dev/null | while read -r match; do
    echo "  △ Absolute path detected: $match"
    WARNINGS=$((WARNINGS+1))
  done

# ─── 结果汇总 ───
echo ""
echo "════════════════════════════════════════"
echo " Results: ${ERRORS} errors, ${WARNINGS} warnings"
echo "════════════════════════════════════════"

if [ "$ERRORS" -gt 0 ]; then
  echo "❌ Check FAILED"
  exit 1
else
  echo "✓ Check passed"
  exit 0
fi
```

### 5.2 ownership-check.sh（P1）

```bash
#!/bin/bash
# scripts/ci/ownership-check.sh
# 检查 PR 中的文件变更是否在提交者的所有权范围内

set -euo pipefail

# 从 PR 环境变量获取提交者标识
AUTHOR="${PR_AUTHOR:-unknown}"

CHANGED_DOCS=$(git diff --name-only origin/main...HEAD 2>/dev/null | \
               grep '^docs/' || true)

if [ -z "$CHANGED_DOCS" ]; then
  echo "No doc changes detected."
  exit 0
fi

echo "▶ Checking ownership for author: ${AUTHOR}"

# 解析 OWNERSHIP.md 构建映射
# 简化实现：基于目录前缀匹配
while IFS= read -r changed_file; do
  OWNER=$(grep -m1 "$(dirname "$changed_file" | sed 's|docs/||')" \
    docs/meta/OWNERSHIP.md | awk -F'|' '{print $3}' | xargs)

  if [ -n "$OWNER" ] && [ "$OWNER" != "$AUTHOR" ] && [ "$OWNER" != "发起者" ]; then
    echo "  ⚠ OWNERSHIP WARNING: ${changed_file}"
    echo "    Owner: ${OWNER}, Author: ${AUTHOR}"
  fi
done <<< "$CHANGED_DOCS"
```

### 5.3 GitHub Actions 工作流

```yaml
# .github/workflows/docs-check.yml
name: Knowledge Base Consistency

on:
  pull_request:
    paths:
      - 'docs/**'
      - 'src/**'
      - 'CLAUDE.md'

jobs:
  doc-check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0  # 需要完整历史以比较 diff

      - name: Run consistency check
        run: bash scripts/ci/doc-consistency.sh

      - name: Run ownership check
        if: always()
        run: bash scripts/ci/ownership-check.sh
        env:
          PR_AUTHOR: ${{ github.event.pull_request.user.login }}
```

---

## 6. 备份层设计

### 6.1 Rclone 备份脚本

```bash
#!/bin/bash
# backup/rclone-backup.sh
# 每日通过 cron 或手动执行

set -euo pipefail

BACKUP_DATE=$(date +%Y%m%d)
REMOTE="b2:kb-backup"
SOURCE="./docs"

echo "[$(date)] Starting backup..."

# 增量同步到 current/，被覆盖的文件移到 versions/
rclone sync "$SOURCE" "${REMOTE}/current" \
  --backup-dir "${REMOTE}/versions/${BACKUP_DATE}" \
  --exclude '.obsidian/cache/**' \
  --exclude '.obsidian/workspace*.json' \
  --log-level INFO \
  --log-file "backup/backup-${BACKUP_DATE}.log"

# 清理超过 90 天的版本快照
rclone delete "${REMOTE}/versions" \
  --min-age 90d \
  --log-level INFO

echo "[$(date)] Backup completed."
```

### 6.2 Cron 配置

```cron
# 每天凌晨 3 点执行备份
0 3 * * * cd /path/to/project && bash backup/rclone-backup.sh
```

### 6.3 恢复流程

```bash
#!/bin/bash
# backup/restore.sh
# 从 B2 备份恢复知识库

RESTORE_DIR="./docs-restored"

echo "Restoring from B2 backup..."
rclone copy "b2:kb-backup/current" "$RESTORE_DIR"

echo "Verifying integrity..."
# 运行一致性检查
DOCS_DIR="$RESTORE_DIR" bash scripts/ci/doc-consistency.sh

echo "Restore complete. Files in: $RESTORE_DIR"
echo "To activate: rm -rf docs && mv $RESTORE_DIR docs"
```

---

## 7. 可迁移性工程

### 7.1 Wikilink 转换器

```python
#!/usr/bin/env python3
"""scripts/migrate/convert-links.py
将 Obsidian [[wikilink]] 转换为标准 Markdown [link](path) 格式
"""

import re
import sys
from pathlib import Path

def convert_wikilinks(content: str, current_file: Path, vault_root: Path) -> str:
    """
    转换规则:
    - [[target]]           → [target](relative/path/to/target.md)
    - [[target|alias]]     → [alias](relative/path/to/target.md)
    - [[target#heading]]   → [target > heading](relative/path/to/target.md#heading)
    - ![[image.png]]       → ![image.png](relative/path/to/image.png)
    """

    def resolve_link(match):
        full = match.group(1)
        is_embed = match.group(0).startswith('!')

        # 分离 alias
        if '|' in full:
            target, alias = full.split('|', 1)
        else:
            target, alias = full, None

        # 分离 heading anchor
        heading = None
        if '#' in target:
            target, heading = target.split('#', 1)

        # 查找目标文件
        target_file = None
        for f in vault_root.rglob(f'{target}.md'):
            target_file = f
            break
        if not target_file:
            for f in vault_root.rglob(target):
                target_file = f
                break

        if not target_file:
            return match.group(0)  # 无法解析，保留原样

        # 计算相对路径
        rel_path = target_file.relative_to(vault_root)
        current_dir = current_file.parent.relative_to(vault_root)

        try:
            from os.path import relpath
            relative = relpath(rel_path, current_dir)
        except ValueError:
            relative = str(rel_path)

        # 构建标准 Markdown 链接
        display = alias or target
        anchor = f'#{heading}' if heading else ''

        if is_embed:
            return f'![{display}]({relative}{anchor})'
        else:
            return f'[{display}]({relative}{anchor})'

    # 匹配 ![[...]] 和 [[...]]
    pattern = r'!?\[\[([^\]]+)\]\]'
    return re.sub(pattern, resolve_link, content)


def main():
    if len(sys.argv) < 2:
        print("Usage: convert-links.py <vault_root> [--dry-run]")
        sys.exit(1)

    vault = Path(sys.argv[1])
    dry_run = '--dry-run' in sys.argv

    for md_file in vault.rglob('*.md'):
        if '.obsidian' in str(md_file):
            continue

        original = md_file.read_text(encoding='utf-8')
        converted = convert_wikilinks(original, md_file, vault)

        if original != converted:
            if dry_run:
                print(f"Would convert: {md_file}")
            else:
                md_file.write_text(converted, encoding='utf-8')
                print(f"Converted: {md_file}")


if __name__ == '__main__':
    main()
```

### 7.2 可移植性 CI 检查

```bash
#!/bin/bash
# scripts/ci/portability-check.sh
# 检测不可移植的 Obsidian 特有语法

set -euo pipefail

WARNINGS=0

echo "▶ Checking portability..."

# 检测 dataview 查询
find docs/ -name '*.md' -not -path '*/\.obsidian/*' -print0 | \
  xargs -0 grep -ln '```dataview' 2>/dev/null | while read -r f; do
    echo "  ⚠ Dataview query in: $f"
    WARNINGS=$((WARNINGS+1))
  done

# 检测 Templater 语法
find docs/ -name '*.md' -not -path '*/\.obsidian/*' -print0 | \
  xargs -0 grep -ln '<%.*%>' 2>/dev/null | while read -r f; do
    echo "  ⚠ Templater syntax in: $f"
    WARNINGS=$((WARNINGS+1))
  done

# 检测 Obsidian Callout (> [!note] 等)
find docs/ -name '*.md' -not -path '*/\.obsidian/*' -print0 | \
  xargs -0 grep -ln '> \[!' 2>/dev/null | while read -r f; do
    echo "  △ Callout syntax in: $f (partially portable)"
    WARNINGS=$((WARNINGS+1))
  done

# 检测 Obsidian 注释 %%...%%
find docs/ -name '*.md' -not -path '*/\.obsidian/*' -print0 | \
  xargs -0 grep -ln '%%' 2>/dev/null | while read -r f; do
    echo "  ⚠ Obsidian comment in: $f"
    WARNINGS=$((WARNINGS+1))
  done

echo ""
echo "Portability warnings: ${WARNINGS}"
[ "$WARNINGS" -eq 0 ] && echo "✓ All docs are portable"
```

---

## 8. 文档模板设计

### 8.1 API 文档模板

```markdown
---
title: "[端点名称] API"
owner: agent-b
tags: [api, module-name]
status: current
last_reviewed: YYYY-MM-DD
---

# [端点名称] API

## 概述

[一句话描述此端点的用途]

## 端点

| Method | Path | 认证 |
|--------|------|------|
| GET | /api/v1/resource | Bearer Token |
| POST | /api/v1/resource | Bearer Token |

## 请求

### GET /api/v1/resource

**Query Parameters**

| 参数 | 类型 | 必填 | 说明 |
|------|------|------|------|
| page | integer | 否 | 页码，默认 1 |
| limit | integer | 否 | 每页数量，默认 20 |

### POST /api/v1/resource

**Request Body**

    {
      "name": "string (required)",
      "email": "string (required)"
    }

## 响应

**200 OK**

    {
      "id": "uuid",
      "name": "string",
      "created_at": "ISO 8601"
    }

## 错误码

| 状态码 | 含义 | 处理建议 |
|--------|------|---------|
| 400 | 参数校验失败 | 检查请求体格式 |
| 401 | 未认证 | 检查 Bearer Token |
| 404 | 资源不存在 | 确认 ID 有效性 |

## 关联文档

- 架构: [[module-boundaries]]
- 认证: [[auth]]
```

### 8.2 ADR 模板

```markdown
---
title: "ADR-[编号]: [标题]"
owner: [发起者]
tags: [adr, 相关模块]
status: 草案
last_reviewed: YYYY-MM-DD
---

# ADR-[编号]: [标题]

| 字段 | 值 |
|------|-----|
| **状态** | 草案 / 讨论中 / 已批准 / 已废弃 |
| **日期** | YYYY-MM-DD |
| **决策者** | [人名或角色] |
| **废弃** | [如适用] 被 ADR-xxx 取代 |

## 背景

[为什么需要做这个决策？问题是什么？]

## 决策

[选择了什么方案？]

## 备选方案

### 方案 A: [名称]
- 优势: ...
- 劣势: ...

### 方案 B: [名称]
- 优势: ...
- 劣势: ...

## 后果

[这个决策带来的正面和负面后果]

## 关联

- 相关 ADR: [[ADR-xxx]]
- 相关模块: [[module-name]]
- PR: #xxx
```

---

## 9. 扩展路径

### 9.1 Embedding 搜索层（Phase 4）

当文档数超过 200 篇时，评估引入语义搜索：

```
方案 A: ChromaDB (本地)
  - 优势: 零外部依赖，Python 生态集成好
  - 劣势: 需维护索引更新

方案 B: SQLite-vec (本地)
  - 优势: 单文件数据库，极简
  - 劣势: 生态较新

方案 C: Obsidian Smart Connections 插件
  - 优势: 零代码，Obsidian 原生
  - 劣势: 只对人类有用，agent 无法调用

实现方案: Git hook (post-commit) 触发增量 embedding 更新
查询接口: CLI 工具 → Agent 通过 shell 调用
```

### 9.2 多 LLM Agent 适配（Phase 2）

不同 LLM（Claude、GPT、Gemini）对协议文件的解读可能不同：

```
CLAUDE.md     → Claude Code / Cursor (Claude backend)
GEMINI.md     → Gemini CLI / Google AI Studio
COPILOT.md    → GitHub Copilot Workspace

方案: 维护一个通用的 AGENT_PROTOCOL.md，
     各 LLM 特定文件通过 include 或 symlink 引用通用部分，
     仅添加平台特定的格式适配。
```

---

## 10. 风险与技术债务

| 风险 | 当前状态 | 触发条件 | 应对方案 |
|------|---------|---------|---------|
| CI 脚本 false positive | 可接受 | 复杂目录重组 | 逐步完善匹配规则 |
| DRIFT_LOG 过长 | 不存在 | > 100 条记录 | 迁移到结构化 YAML/JSON |
| Git 合并冲突频率上升 | 不存在 | 团队 > 3 人 | 细化 OWNERSHIP 粒度 |
| Obsidian 插件不兼容 | 低风险 | 插件更新 | 锁定插件版本 |
| Markdown 格式不一致 | 中风险 | 多 agent 写入 | 引入 markdownlint CI |

---

## 附录 A：依赖清单

| 组件 | 版本要求 | 用途 | 可替代方案 |
|------|---------|------|-----------|
| Git | >= 2.30 | 版本控制与合并 | — |
| Obsidian | >= 1.5 | 人类编辑与浏览 | VS Code, Logseq |
| GitHub Actions | — | CI 验证 | GitLab CI, CircleCI |
| Rclone | >= 1.60 | 备份同步 | restic, borgbackup |
| Backblaze B2 | — | 冷备份存储 | AWS S3, Google Cloud Storage |
| Bash | >= 4.0 | CI 脚本 | Python 重写 |
| Python | >= 3.10 | 迁移脚本 | Node.js 重写 |

## 附录 B：术语表

| 术语 | 定义 |
|------|------|
| Agent | 自主执行编码任务的 AI 实例（如 Claude Code session） |
| Protocol Drift | Agent 在长时间交互中逐渐偏离既定协议的现象 |
| BFT | Building Falsifiable Trust，通过外部可审计机制而非 AI 自我解释建立信任 |
| Intent Declaration | Agent 在 PR 中对变更目的和影响的结构化声明 |
| DRIFT_LOG | 记录 agent 偏差事件的日志，用于协议迭代 |
| Vault | Obsidian 的工作空间概念，本质上是一个 Markdown 文件目录 |
| Wikilink | Obsidian 的内部链接语法 `[[target]]` |
| ADR | Architecture Decision Record，架构决策记录 |
| Front Matter | Markdown 文件头部的 YAML 元数据块 |
| Cognitive Bootstrapping | 通过结构化协议文件将 LLM 引导到正确工作状态的过程 |
