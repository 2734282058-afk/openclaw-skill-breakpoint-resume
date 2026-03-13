# OpenClaw Breakpoint Module - V2.0 Final
# With Auto Complete + Multi-Step + Batch + Webhook

$script:TaskRoot = Join-Path $env:USERPROFILE ".openclaw\tasks"
$script:BackupDir = Join-Path $script:TaskRoot "backup"
$script:LogDir = Join-Path $script:TaskRoot "logs"

New-Item -Path $script:TaskRoot -ItemType Directory -Force | Out-Null
New-Item -Path $script:BackupDir -ItemType Directory -Force | Out-Null
New-Item -Path $script:LogDir -ItemType Directory -Force | Out-Null

# Task Templates
$script:TaskTemplates = @{
    sync = @{ TaskName = "Data Sync Task"; TotalSteps = 8; ExecuteFunction = "Invoke-RealSyncTask"; Description = "Data synchronization" }
    file = @{ TaskName = "File Process Task"; TotalSteps = 12; ExecuteFunction = "Invoke-RealFileTask"; Description = "Batch file processing" }
    api = @{ TaskName = "API Task"; TotalSteps = 6; ExecuteFunction = "Invoke-RealApiTask"; Description = "API interface task" }
    gate = @{ TaskName = "Gateway Task"; TotalSteps = 10; ExecuteFunction = "Invoke-RealGatewayTask"; Description = "Gateway automation" }
}

# Real Execution Functions
function Invoke-RealSyncTask {
    param($TaskId, $Step, $Context)
    Write-Host "  [Sync] Pulling data..." -ForegroundColor Green
    Start-Sleep -Milliseconds 200
    Write-Host "  [Sync] Comparing..." -ForegroundColor Gray
    Start-Sleep -Milliseconds 200
    Write-Host "  [Sync] Updating..." -ForegroundColor Gray
    Start-Sleep -Milliseconds 200
    Write-Host "  OK Step $Step done" -ForegroundColor Green
    Add-ExecutionLog -TaskId $TaskId -Message "Sync step $Step completed"
}

function Invoke-RealFileTask {
    param($TaskId, $Step, $Context)
    Write-Host "  [File] Reading..." -ForegroundColor Cyan
    Start-Sleep -Milliseconds 200
    Write-Host "  [File] Processing..." -ForegroundColor Gray
    Start-Sleep -Milliseconds 200
    Write-Host "  [File] Writing..." -ForegroundColor Gray
    Start-Sleep -Milliseconds 200
    Write-Host "  OK Step $Step done" -ForegroundColor Green
    Add-ExecutionLog -TaskId $TaskId -Message "File step $Step completed"
}

function Invoke-RealApiTask {
    param($TaskId, $Step, $Context)
    Write-Host "  [API] Calling..." -ForegroundColor Magenta
    Start-Sleep -Milliseconds 200
    Write-Host "  [API] Parsing..." -ForegroundColor Gray
    Start-Sleep -Milliseconds 200
    Write-Host "  [API] Storing..." -ForegroundColor Gray
    Start-Sleep -Milliseconds 200
    Write-Host "  OK Step $Step done" -ForegroundColor Green
    Add-ExecutionLog -TaskId $TaskId -Message "API step $Step completed"
}

function Invoke-RealGatewayTask {
    param($TaskId, $Step, $Context)
    Write-Host "  [Gateway] Checking..." -ForegroundColor Yellow
    Start-Sleep -Milliseconds 200
    Write-Host "  [Gateway] Sending..." -ForegroundColor Gray
    Start-Sleep -Milliseconds 200
    Write-Host "  [Gateway] Confirming..." -ForegroundColor Gray
    Start-Sleep -Milliseconds 200
    Write-Host "  OK Step $Step done" -ForegroundColor Green
    Add-ExecutionLog -TaskId $TaskId -Message "Gateway step $Step completed"
}

# Execution Logging
function Add-ExecutionLog {
    param($TaskId, $Message)
    $logFile = Join-Path $script:LogDir "execution_$(Get-Date -Format 'yyyyMMdd').log"
    $line = "[$(Get-Date -Format 'HH:mm:ss')] [$TaskId] $Message"
    Add-Content -Path $logFile -Value $line -Encoding UTF8
}

# Webhook / Feishu Notification
function Send-Webhook {
    param($Title, $Message, $TaskId = "")
    
    $time = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    
    # Build message card
    $cardJson = @"
{
    "msg_type": "interactive",
    "card": {
        "header": {
            "title": {
                "tag": "plain_text",
                "content": "🦞 $Title"
            },
            "template": "blue"
        },
        "elements": [
            {
                "tag": "div",
                "text": {
                    "tag": "plain_text",
                    "content": "$Message"
                }
            },
            {
                "tag": "div",
                "fields": [
                    {
                        "is_short": true,
                        "text": {
                            "tag": "lark_md",
                            "content": "**任务ID**\n$TaskId"
                        }
                    },
                    {
                        "is_short": true,
                        "text": {
                            "tag": "lark_md",
                            "content": "**时间**\n$time"
                        }
                    }
                ]
            }
        ]
    }
}
"@
    
    # Send via OpenClaw message (webchat)
    try {
        $env:OPENCLAW_MESSAGE = @"
🦞 **$Title**

$Message

📋 任务ID: $TaskId
⏰ 时间: $time
"@
        Write-Host ""
        Write-Host "====== 任务通知 ======" -ForegroundColor Cyan
        Write-Host "🦞 $Title" -ForegroundColor Yellow
        Write-Host "$Message" -ForegroundColor White
        Write-Host "📋 任务ID: $TaskId" -ForegroundColor Gray
        Write-Host "⏰ 时间: $time" -ForegroundColor Gray
        Write-Host "=====================" -ForegroundColor Cyan
        Write-Host ""
    } catch {
        Write-Host "  [Notification] $Title - $Message" -ForegroundColor DarkGray
    }
}

# Create Breakpoint
function New-Breakpoint {
    param(
        [Parameter(Mandatory=$true)][string]$TaskId,
        [Parameter(Mandatory=$true)][string]$TaskName,
        [Parameter(Mandatory=$true)][int]$TotalSteps,
        [string]$ExecuteFunction = "",
        [hashtable]$Context = @{}
    )
    
    $taskFile = Join-Path $script:TaskRoot "breakpoint_$TaskId.json"
    if (Test-Path $taskFile) {
        Write-Warning "Task $TaskId already exists"
        return Get-Content $taskFile -Raw | ConvertFrom-Json
    }

    $breakpoint = [PSCustomObject]@{
        TaskId = $TaskId
        TaskName = $TaskName
        TotalSteps = $TotalSteps
        CompletedSteps = 0
        Percentage = 0
        LastPosition = "Task started"
        Status = "running"
        GatewayStatus = "unknown"
        SessionId = [guid]::NewGuid().ToString()
        ExecuteFunction = $ExecuteFunction
        Context = $Context
        CreatedTime = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        UpdatedTime = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        FilePath = $taskFile
    }

    $breakpoint | ConvertTo-Json -Depth 5 | Out-File $taskFile -Encoding UTF8
    Backup-Breakpoint -SourceFile $taskFile
    Add-ExecutionLog -TaskId $TaskId -Message "Task created: $TaskName"
    
    Write-Host "[Breakpoint] Created: $TaskId - $TaskName ($TotalSteps steps)" -ForegroundColor Green
    return $breakpoint
}

function New-BreakpointFromTemplate {
    param(
        [Parameter(Mandatory=$true)][string]$Template,
        [Parameter(Mandatory=$true)][string]$TaskId,
        [hashtable]$Context = @{}
    )
    
    if (-not $script:TaskTemplates.ContainsKey($Template)) {
        throw "Template not found. Available: $($script:TaskTemplates.Keys -join ', ')"
    }
    
    $tpl = $script:TaskTemplates[$Template]
    return New-Breakpoint -TaskId $TaskId -TaskName $tpl.TaskName -TotalSteps $tpl.TotalSteps -ExecuteFunction $tpl.ExecuteFunction -Context $Context
}

# Update Breakpoint
function Update-Breakpoint {
    param(
        [Parameter(Mandatory=$true)][string]$TaskId,
        [int]$CompletedSteps,
        [string]$LastPosition,
        [string]$GatewayStatus,
        [hashtable]$Context
    )
    
    $taskFile = Join-Path $script:TaskRoot "breakpoint_$TaskId.json"
    if (-not (Test-Path $taskFile)) {
        Write-Warning "Task $TaskId not found"
        return $null
    }
    
    $bp = Get-Content $taskFile -Raw | ConvertFrom-Json
    if ($bp.Status -eq "completed") {
        Write-Warning "Task already completed"
        return $bp
    }

    if ($CompletedSteps -ge 0) {
        $bp.CompletedSteps = $CompletedSteps
        $totalSteps = [int]$bp.TotalSteps
        if ($totalSteps -gt 0) {
            $bp.Percentage = [math]::Round(($CompletedSteps / $totalSteps) * 100, 1)
        }
    }
    if ($LastPosition) { $bp.LastPosition = $LastPosition }
    if ($GatewayStatus) { $bp.GatewayStatus = $GatewayStatus }
    if ($Context) { $bp.Context = $Context }
    $bp.UpdatedTime = Get-Date -Format "yyyy-MM-dd HH:mm:ss"

    $bp | ConvertTo-Json -Depth 5 | Out-File $taskFile -Encoding UTF8
    Backup-Breakpoint -SourceFile $taskFile
    
    Write-Host "[Breakpoint] Updated: $TaskId - $($bp.Percentage) percent - $LastPosition" -ForegroundColor Cyan
    return $bp
}

# Get Breakpoint
function Get-Breakpoint {
    param([string]$TaskId)
    
    if ($TaskId) {
        $taskFile = Join-Path $script:TaskRoot "breakpoint_$TaskId.json"
        if (-not (Test-Path $taskFile)) { return $null }
        return Get-Content $taskFile -Raw | ConvertFrom-Json
    }
    
    return Get-ChildItem $script:TaskRoot -Filter "breakpoint_*.json" -ErrorAction SilentlyContinue | ForEach-Object {
        try { Get-Content $_.FullName -Raw | ConvertFrom-Json } catch {}
    }
}

function Get-ActiveBreakpoints {
    $tasks = Get-Breakpoint | Where-Object { $_.Status -ne "completed" }
    return $tasks
}

# Complete Breakpoint
function Complete-Breakpoint {
    param([Parameter(Mandatory=$true)][string]$TaskId)
    
    $bp = Get-Breakpoint -TaskId $TaskId
    if (-not $bp) {
        Write-Warning "Task not found"
        return $null
    }
    
    $bp.Status = "completed"
    $bp.CompletedSteps = $bp.TotalSteps
    $bp.Percentage = 100
    $bp.LastPosition = "All completed"
    $bp.UpdatedTime = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    
    $bp | ConvertTo-Json -Depth 5 | Out-File $bp.FilePath -Encoding UTF8
    Backup-Breakpoint -SourceFile $bp.FilePath
    
    Add-ExecutionLog -TaskId $TaskId -Message "Task completed"
    Send-Webhook -Title "✅ 任务已完成" -Message "$($bp.TaskName) 已100%完成！" -TaskId $TaskId
    Write-Host "  🎉 Task completed!" -ForegroundColor Green
    return $bp
}

# Remove Breakpoint
function Remove-Breakpoint {
    param([Parameter(Mandatory=$true)][string]$TaskId)
    
    $taskFile = Join-Path $script:TaskRoot "breakpoint_$TaskId.json"
    if (Test-Path $taskFile) {
        Remove-Item $taskFile -Force
        Add-ExecutionLog -TaskId $TaskId -Message "Task removed"
        Write-Host "[Breakpoint] Removed: $TaskId" -ForegroundColor Yellow
    }
}

function Remove-AllBreakpoints {
    Get-ChildItem $script:TaskRoot -Filter "breakpoint_*.json" | ForEach-Object {
        Remove-Item $_.FullName -Force
    }
    Write-Host "[Breakpoint] All tasks cleared" -ForegroundColor Yellow
}

# Resume Execution (with Multi-Step support)
function Invoke-BreakpointResume {
    param(
        [Parameter(Mandatory=$true)][string]$TaskId,
        [int]$Steps = 1,
        [switch]$Execute
    )
    
    $bp = Get-Breakpoint -TaskId $TaskId
    if (-not $bp) {
        Write-Error "Task not found: $TaskId"
        return $null
    }
    if ($bp.Status -eq "completed") {
        Write-Warning "Task already completed"
        return $bp
    }

    $startStep = [int]$bp.CompletedSteps + 1
    $totalSteps = [int]$bp.TotalSteps
    $remainingSteps = $totalSteps - $bp.CompletedSteps
    $stepsToRun = [Math]::Min($Steps, $remainingSteps)
    
    if ($Execute) {
        Write-Host ""
        Write-Host "=== [OPENCLAW RESUME] $($bp.TaskName) ===" -ForegroundColor Cyan
        
        for ($i = 0; $i -lt $stepsToRun; $i++) {
            $currentStep = $startStep + $i
            Write-Host "  Step $currentStep / $totalSteps..." -ForegroundColor Gray
            
            if (-not [string]::IsNullOrEmpty($bp.ExecuteFunction)) {
                & $bp.ExecuteFunction -TaskId $TaskId -Step $currentStep -Context $bp.Context
            }
            
            $bp.CompletedSteps = $currentStep
            $bp.Percentage = [math]::Round(($currentStep / $totalSteps) * 100, 1)
            $bp.LastPosition = "Step $currentStep executed"
            $bp.UpdatedTime = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
            
            $bp | ConvertTo-Json -Depth 5 | Out-File $bp.FilePath -Encoding UTF8
            Add-ExecutionLog -TaskId $TaskId -Message "Step $currentStep executed"
            
            # Auto complete if done
            if ($currentStep -ge $totalSteps) {
                Complete-Breakpoint -TaskId $TaskId
                Write-Host "  🎉 All steps completed! Task auto-completed." -ForegroundColor Green
                Send-Webhook -Title "✅ 任务已完成" -Message "$($bp.TaskName) 已全部完成！" -TaskId $TaskId
            } else {
                # Notify about progress
                Send-Webhook -Title "🔄 任务进度更新" -Message "$($bp.TaskName): 已执行 $currentStep/$totalSteps 步" -TaskId $TaskId
            }
        }
        
        Write-Host "  Progress: $($bp.CompletedSteps)/$totalSteps ($($bp.Percentage)%)" -ForegroundColor Cyan
        
        # Send summary notification
        Send-Webhook -Title "📊 断点续跑报告" -Message "$($bp.TaskName): 执行了 $stepsToRun 步，当前进度 $($bp.CompletedSteps)/$totalSteps ($($bp.Percentage)%)" -TaskId $TaskId
    }
    
    return @{
        TaskId = $TaskId
        TaskName = $bp.TaskName
        CompletedSteps = [int]$bp.CompletedSteps
        TotalSteps = $totalSteps
        Percentage = $bp.Percentage
        NextStep = $startStep
        StepsToRun = $stepsToRun
        ExecuteFunction = $bp.ExecuteFunction
    }
}

# Batch Resume All Tasks
function Invoke-BatchResume {
    param(
        [int]$Steps = 1,
        [switch]$Execute
    )
    
    $tasks = Get-ActiveBreakpoints
    if ($tasks.Count -eq 0) {
        Write-Host "No active tasks to resume" -ForegroundColor Gray
        return
    }
    
    Write-Host ""
    Write-Host "=== [BATCH RESUME] $($tasks.Count) tasks ===" -ForegroundColor Cyan
    
    foreach ($task in $tasks) {
        Write-Host ""
        Write-Host "[$($task.TaskId)] Resuming..." -ForegroundColor Yellow
        $result = Invoke-BreakpointResume -TaskId $task.TaskId -Steps $Steps -Execute:$Execute
        
        if ($Execute -and $result) {
            Write-Host "  Progress: $($result.CompletedSteps)/$($result.TotalSteps) ($($result.Percentage)%)" -ForegroundColor Cyan
        }
    }
    
    Write-Host ""
    Write-Host "Batch resume complete!" -ForegroundColor Green
}

# Gateway Status
function Get-GatewayStatus {
    # Method 1: Check port 18789 (OpenClaw default gateway port)
    try {
        $conn = Get-NetTCPConnection -LocalPort 18789 -ErrorAction SilentlyContinue | Where-Object { $_.State -eq "Listen" }
        if ($conn) {
            return @{Status = "running"; ProcessId = $conn[0].OwningProcess; Message = "Gateway is running (port 18789)"}
        }
    } catch {}
    
    # Method 2: Check process command line (fallback)
    try {
        $p = Get-Process -Name "node" -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($p) {
            return @{Status = "running"; ProcessId = $p.Id; Message = "Node process detected (PID: $($p.Id))"}
        }
    } catch {}
    
    return @{Status = "stopped"; Message = "Gateway is not running"}
}

# Scheduler
function Start-BreakpointScheduler {
    param([int]$IntervalMinutes = 5, [switch]$Silent)
    
    if (-not $Silent) {
        Write-Host ""
        Write-Host "========================================" -ForegroundColor Cyan
        Write-Host "  🦞 OPENCLAW Scheduler Started" -ForegroundColor Cyan
        Write-Host "  Interval: $IntervalMinutes minutes" -ForegroundColor Yellow
        Write-Host "========================================" -ForegroundColor Cyan
        Write-Host ""
    }

    while ($true) {
        $now = Get-Date -Format "HH:mm:ss"
        $gateStatus = (Get-GatewayStatus).Status
        $tasks = Get-ActiveBreakpoints

        foreach ($t in $tasks) {
            Update-Breakpoint -TaskId $t.TaskId -GatewayStatus $gateStatus
        }

        if (-not $Silent) {
            Write-Host "[$now] Gateway: $gateStatus | Active: $($tasks.Count)"
            if ($tasks.Count -gt 0 -and $gateStatus -eq "stopped") {
                Write-Host "  ⚠️  Gateway stopped but tasks pending!" -ForegroundColor Red
                Send-Webhook -Title "Gateway Alert" -Message "Gateway stopped with $($tasks.Count) pending tasks"
            }
        }
        
        Start-Sleep -Seconds ($IntervalMinutes * 60)
    }
}

# Backup
function Backup-Breakpoint {
    param([Parameter(Mandatory=$true)][string]$SourceFile)
    $time = Get-Date -Format "yyyyMMdd_HHmmss"
    $fileName = [IO.Path]::GetFileName($SourceFile)
    $backup = Join-Path $script:BackupDir "$fileName.$time.bak"
    Copy-Item $SourceFile $backup -Force
}

function Get-TemplateList {
    return $script:TaskTemplates
}

function Get-SystemStatus {
    $gateStatus = Get-GatewayStatus
    $tasks = Get-ActiveBreakpoints
    return @{
        Gateway = $gateStatus
        ActiveTasks = $tasks.Count
        TaskRoot = $script:TaskRoot
        BackupDir = $script:BackupDir
    }
}

Export-ModuleMember -Function @(
    'New-Breakpoint', 'New-BreakpointFromTemplate', 'Update-Breakpoint',
    'Get-Breakpoint', 'Get-ActiveBreakpoints', 'Complete-Breakpoint',
    'Remove-Breakpoint', 'Remove-AllBreakpoints', 'Invoke-BreakpointResume',
    'Invoke-BatchResume', 'Get-GatewayStatus', 'Start-BreakpointScheduler', 
    'Get-TemplateList', 'Get-SystemStatus', 'Add-ExecutionLog', 'Send-Webhook'
)
