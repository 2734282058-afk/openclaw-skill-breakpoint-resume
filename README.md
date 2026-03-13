# OpenClaw Breakpoint Resume Skill 🦞

Windows Gateway 断点续跑管理系统

## 功能特性

✅ 断点创建/更新/查询/删除  
✅ 4种任务模板 (sync/file/api/gate)  
✅ 真正续跑执行业务逻辑  
✅ 一次执行多步 (-Steps N)  
✅ 批量执行所有任务 (-All)  
✅ 最后一步自动完成  
✅ 定时巡检网关状态  
✅ 执行日志记录  
✅ 任务通知推送  

## 快速开始

### 安装

```bash
npx skills add 你的用户名/openclaw-skill-breakpoint-resume
```

或者手动安装：

```bash
# 克隆仓库
git clone https://github.com/你的用户名/openclaw-skill-breakpoint-resume.git
cp -r scripts/* ~/.openclaw/tasks/
```

### 使用命令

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

## 命令列表

| 命令 | 功能 |
|------|------|
| `new <id> -Template sync` | 创建数据同步任务 |
| `new <id> -Template file` | 创建文件处理任务 |
| `new <id> -Template api` | 创建API任务 |
| `new <id> -Template gate` | 创建网关任务 |
| `resume <id> -Execute` | 执行1步 |
| `resume <id> -Execute -Steps N` | 执行N步 |
| `resume -All -Execute` | 批量执行所有 |
| `list` | 列出任务 |
| `get <id>` | 查看详情 |
| `complete <id>` | 完成任务 |
| `remove <id>` | 删除任务 |
| `schedule -Interval N` | 定时巡检 |
| `logs` | 查看日志 |

## 任务模板

| 模板 | 步骤 | 说明 |
|------|------|------|
| sync | 8 | 数据同步 |
| file | 12 | 文件处理 |
| api | 6 | API调用 |
| gate | 10 | 网关自动化 |

## 文件结构

```
openclaw-skill-breakpoint-resume/
├── README.md
├── SKILL.md
└── scripts/
    ├── BreakpointModule.psm1
    └── BreakpointCLI.ps1
```

## 许可证

MIT License

---

🦞 Made for OpenClaw
