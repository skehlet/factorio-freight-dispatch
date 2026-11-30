<#
Shift every player entity in a box by an even offset, keeping stop settings, control behaviour
and circuit wires (moving a whole station with its roundabout). Dry run unless -Apply.
  .\tools\route\shift.ps1 -X0 -95 -Y0 -15 -X1 66.5 -Y1 50 -Dx 4 [-Dy 0] [-Apply] [-Port 27015]
#>
param([Parameter(Mandatory = $true)][double]$X0, [Parameter(Mandatory = $true)][double]$Y0,
  [Parameter(Mandatory = $true)][double]$X1, [Parameter(Mandatory = $true)][double]$Y1,
  [int]$Dx = 0, [int]$Dy = 0, [switch]$Apply, [int]$Port = 27015)
$ErrorActionPreference = "Stop"
$ap = if ($Apply) { "true" } else { "false" }
$code = "local ARGS = { x0 = $X0, y0 = $Y0, x1 = $X1, y1 = $Y1, dx = $Dx, dy = $Dy, apply = $ap }`n" + (Get-Content "$PSScriptRoot\shift.lua" -Raw)
$tmp = Join-Path $env:TEMP "fd-shift-cmd.lua"
[IO.File]::WriteAllText($tmp, ($code -replace "`r", ""))
& "$PSScriptRoot\..\fd-rcon.ps1" -File $tmp -Port $Port
