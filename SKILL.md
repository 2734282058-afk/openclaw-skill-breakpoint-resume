---
name: breakpoint-resume
description: |
  OpenClaw Windows Gateway 断点续跑管理系统。用于：
  (1) 任务断点创建、更新、查询、删除
  (2) 模板任务一键创建 (sync/file/api/gate)
  (3) 真正续跑执行业务逻辑
  (4) 一次执行多步 (-Steps N)
  (5) 批量执行所有任务 (-All)
  (6) 最后一步自动完成
  (7) 定时巡检网关状态
  (8) 执行日志记录
  触发条件：提到断点、续跑、breakpoint、resume、任务管理
---

# Breakpoint Resume - 断点续跑管理系统

## Quick Start

```powershell
# 创建模板任务
BreakpointCLI.ps1 new mytask -Template sync

# 执行任务
BreakpointCLI.ps1 resume mytask -Execute -Steps 3

# 批量执行
BreakpointCLI.ps1 resume -All -Execute

# 定时巡检
BreakpointCLI.ps1 schedule -Interval 5
```

## Commands

| Command | Description |
|---------|-------------|
| `new <id> -Template sync` | 创建数据同步任务 |
| `new <id> -Template file` | 创建文件处理任务 |
| `new <id> -Template api` | 创建API任务 |
| `new <id> -Template gate` | 创建网关任务 |
| `resume <id> -Execute` | 执行1步 |
| `resume <id> -Execute -Steps N` | 执行N步 |
| `resume -All -Execute` | 批量执行 |
| `list` | 列出所有任务 |
| `get <id>` | 查看详情 |
| `complete <id>` | 完成任务 |
| `remove <id>` | 删除任务 |
| `schedule -Interval N` | 定时巡检 |

## Scripts Location

All scripts are in: `scripts/BreakpointCLI.ps1`

Execute from skill folder or copy to `%USERPROFILE%\.openclaw\tasks\`

## Templates

- **sync** - 数据同步 (8步)
- **file** - 文件处理 (12步)
- **api** - API接口 (6步)
- **gate** - 网关自动化 (10步)
