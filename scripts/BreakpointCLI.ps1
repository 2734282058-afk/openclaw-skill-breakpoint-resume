# OpenClaw Breakpoint CLI - V2.0 Final
param(
    [Parameter(Position=0)][string]$Action = "help",
    [Parameter(Position=1)][string]$TaskId = "",
    [string]$TaskName = "",
    [int]$TotalSteps = 0,
    [int]$CompletedSteps = 0,
    [string]$LastPosition = "",
    [string]$Template = "",
    [switch]$Execute,
    [switch]$All,
    [int]$Steps = 1,
    [int]$Interval = 5,
    [switch]$Json
)

$ModulePath = "$PSScriptRoot\BreakpointModule.psm1"
if (-not (Test-Path $ModulePath)) {
    $ModulePath = "$env:USERPROFILE\.openclaw\tasks\BreakpointModule.psm1"
}

Import-Module $ModulePath -Force

function Show-BreakpointInfo {
    param($bp)
    if (-not $bp) {
        Write-Host "Task not found" -ForegroundColor Red
        return
    }
    $progress = [math]::Round(($bp.CompletedSteps / $bp.TotalSteps) * 100)
    Write-Host ""
    Write-Host "====== OpenClaw Breakpoint ======" -ForegroundColor Cyan
    Write-Host "[ID] $($bp.TaskId)"
    Write-Host "[Name] $($bp.TaskName)"
    Write-Host "[Status] $($bp.Status)"
    Write-Host "[Progress] $($bp.CompletedSteps)/$($bp.TotalSteps) ($progress%)"
    Write-Host "[Position] $($bp.LastPosition)"
    Write-Host "[Gateway] $($bp.GatewayStatus)"
    Write-Host "[Session] $($bp.SessionId)"
    Write-Host "[Function] $($bp.ExecuteFunction)"
    Write-Host "[Created] $($bp.CreatedTime)"
    Write-Host "[Updated] $($bp.UpdatedTime)"
    Write-Host "==============================" -ForegroundColor Cyan
    Write-Host ""
}

function Out-Json {
    param($Data)
    if ($Json -and $Data) {
        $Data | ConvertTo-Json -Depth 10
    }
}

try {
    switch ($Action.ToLower()) {
        "new" {
            if (-not $TaskId) {
                Write-Host "Usage: new <taskId> [-TaskName] [-TotalSteps] [-Template sync|file|api|gate]" -ForegroundColor Yellow
                break
            }
            
            if ($Template) {
                $bp = New-BreakpointFromTemplate -Template $Template -TaskId $TaskId
            } else {
                if (-not $TaskName) { $TaskName = "Task_$TaskId" }
                if ($TotalSteps -le 0) { $TotalSteps = 10 }
                $bp = New-Breakpoint -TaskId $TaskId -TaskName $TaskName -TotalSteps $TotalSteps
            }
            Show-BreakpointInfo $bp
            Out-Json $bp
        }
        
        "update" {
            if (-not $TaskId) {
                Write-Host "Usage: update <taskId> [-CompletedSteps N] [-LastPosition]" -ForegroundColor Yellow
                break
            }
            $bp = Update-Breakpoint -TaskId $TaskId -CompletedSteps $CompletedSteps -LastPosition $LastPosition
            Show-BreakpointInfo $bp
            Out-Json $bp
        }
        
        "get" {
            if (-not $TaskId) {
                Write-Host "Usage: get <taskId>" -ForegroundColor Yellow
                break
            }
            $bp = Get-Breakpoint -TaskId $TaskId
            if ($bp) { Show-BreakpointInfo $bp }
            else { Write-Host "Task not found" -ForegroundColor Red }
            Out-Json $bp
        }
        
        "list" {
            $tasks = Get-Breakpoint
            if ($tasks) {
                Write-Host ""
                Write-Host "====== Task List ======" -ForegroundColor Cyan
                $tasks | ForEach-Object {
                    $progress = [math]::Round(($_.CompletedSteps / $_.TotalSteps) * 100)
                    $statusIcon = if ($_.Status -eq "completed") { "OK" } else { ">>" }
                    Write-Host "$statusIcon [$($_.TaskId)] $($_.TaskName) - $progress%"
                }
                Write-Host ""
                Write-Host "Total: $($tasks.Count)" -ForegroundColor Gray
                Write-Host ""
            } else {
                Write-Host "No tasks" -ForegroundColor Gray
            }
            Out-Json $tasks
        }
        
        "resume" {
            if ($All) {
                if ($Execute) {
                    Invoke-BatchResume -Steps $Steps -Execute
                } else {
                    Write-Host "Usage: resume -All -Execute [-Steps N]" -ForegroundColor Yellow
                    Write-Host "Example: resume -All -Execute -Steps 3" -ForegroundColor Gray
                }
                break
            }
            
            if (-not $TaskId) {
                Write-Host "Usage: resume <taskId> [-Execute] [-Steps N]" -ForegroundColor Yellow
                Write-Host "       resume -All -Execute [-Steps N]" -ForegroundColor Yellow
                break
            }
            
            if ($Execute) {
                $result = Invoke-BreakpointResume -TaskId $TaskId -Steps $Steps -Execute
            } else {
                $bp = Get-Breakpoint -TaskId $TaskId
                if ($bp) {
                    $nextStep = [int]$bp.CompletedSteps + 1
                    $remaining = [int]$bp.TotalSteps - [int]$bp.CompletedSteps
                    Write-Host ""
                    Write-Host "====== Resume Info ======" -ForegroundColor Cyan
                    Write-Host "Task: $($bp.TaskName)"
                    Write-Host "Current: $($bp.CompletedSteps)/$($bp.TotalSteps) ($($bp.Percentage)%)"
                    Write-Host "Remaining: $remaining steps"
                    Write-Host "Function: $($bp.ExecuteFunction)"
                    Write-Host ""
                    Write-Host "Use -Execute to run" -ForegroundColor Yellow
                    Write-Host "Use -Steps N to run N steps" -ForegroundColor Yellow
                    Write-Host ""
                } else {
                    Write-Host "Task not found" -ForegroundColor Red
                }
            }
        }
        
        "complete" {
            if (-not $TaskId) {
                Write-Host "Usage: complete <taskId>" -ForegroundColor Yellow
                break
            }
            $bp = Complete-Breakpoint -TaskId $TaskId
            Show-BreakpointInfo $bp
            Out-Json $bp
        }
        
        "remove" {
            if ($All) {
                Get-Breakpoint | ForEach-Object { Remove-Breakpoint -TaskId $_.TaskId }
                Write-Host "All tasks cleared" -ForegroundColor Green
            } elseif ($TaskId) {
                Remove-Breakpoint -TaskId $TaskId
                Write-Host "Removed: $TaskId" -ForegroundColor Green
            } else {
                Write-Host "Usage: remove <taskId> or remove -All" -ForegroundColor Yellow
            }
        }
        
        "schedule" {
            Write-Host "Starting scheduler (interval: $Interval min)..." -ForegroundColor Cyan
            Write-Host "Press Ctrl+C to stop" -ForegroundColor Gray
            Start-BreakpointScheduler -IntervalMinutes $Interval
        }
        
        "template" {
            Write-Host ""
            Write-Host "====== Templates ======" -ForegroundColor Cyan
            Write-Host "sync  - Data Sync (8 steps)"
            Write-Host "file  - File Process (12 steps)"
            Write-Host "api   - API Task (6 steps)"
            Write-Host "gate  - Gateway Task (10 steps)"
            Write-Host ""
            Write-Host "Usage: new <taskId> -Template <name>" -ForegroundColor Yellow
            Write-Host ""
        }
        
        "gateway" {
            $status = Get-GatewayStatus
            Write-Host ""
            Write-Host "====== Gateway ======" -ForegroundColor Cyan
            Write-Host "Status: $($status.Status)"
            Write-Host "Message: $($status.Message)"
            if ($status.ProcessId) { Write-Host "PID: $($status.ProcessId)" }
            Write-Host ""
            Out-Json $status
        }
        
        "status" {
            $sys = Get-SystemStatus
            Write-Host ""
            Write-Host "====== Status ======" -ForegroundColor Cyan
            Write-Host "Gateway: $($sys.Gateway.Status)"
            Write-Host "Active: $($sys.ActiveTasks)"
            Write-Host "Dir: $($sys.TaskRoot)"
            Write-Host ""
            Out-Json $sys
        }
        
        "logs" {
            $logs = Get-ChildItem "$env:USERPROFILE\.openclaw\tasks\logs" -Filter "*.log" -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
            if ($logs) {
                Write-Host ""
                Write-Host "====== Logs ======" -ForegroundColor Cyan
                Get-Content $logs.FullName -Tail 15
                Write-Host ""
            } else {
                Write-Host "No logs" -ForegroundColor Gray
            }
        }
        
        "help" {
            Write-Host ""
            Write-Host "====== OpenClaw Breakpoint CLI V2.0 ======" -ForegroundColor Cyan
            Write-Host ""
            Write-Host "Commands:"
            Write-Host "  new <id> [-TaskName] [-TotalSteps]    Create task"
            Write-Host "  new <id> -Template <template>         Create from template"
            Write-Host "  update <id> [-Steps] [-Pos]           Update progress"
            Write-Host "  get <id>                             View details"
            Write-Host "  list                                 List tasks"
            Write-Host "  resume <id>                          View resume info"
            Write-Host "  resume <id> -Execute                 Execute"
            Write-Host "  resume <id> -Execute -Steps N        Execute N steps"
            Write-Host "  resume -All -Execute                 Batch execute all"
            Write-Host "  complete <id>                        Mark complete"
            Write-Host "  remove <id> | -All                   Delete task(s)"
            Write-Host "  schedule [-Interval N]               Start scheduler"
            Write-Host "  template                             View templates"
            Write-Host "  gateway                              Gateway status"
            Write-Host "  status                               System status"
            Write-Host "  logs                                 View logs"
            Write-Host ""
            Write-Host "Examples:"
            Write-Host "  new mytask -Template sync"
            Write-Host "  resume mytask -Execute"
            Write-Host "  resume mytask -Execute -Steps 3"
            Write-Host "  resume -All -Execute -Steps 2"
            Write-Host "  schedule -Interval 5"
            Write-Host "==============================" -ForegroundColor Cyan
            Write-Host ""
        }
        
        default {
            Write-Host "Unknown command: $Action" -ForegroundColor Red
            Write-Host "Use 'help' for commands" -ForegroundColor Gray
        }
    }
} catch {
    Write-Host "Error: $_" -ForegroundColor Red
}
