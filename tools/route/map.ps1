<#
ASCII map of an area (water, track, roundabouts, stops, sites) for route planning.
  .\tools\route\map.ps1 -X0 400 -Y0 560 -X1 760 -Y1 800 [-Step 8] [-Port 27015]
#>
param([Parameter(Mandatory = $true)][int]$X0, [Parameter(Mandatory = $true)][int]$Y0,
  [Parameter(Mandatory = $true)][int]$X1, [Parameter(Mandatory = $true)][int]$Y1, [int]$Step = 8, [int]$Port = 27015)
$ErrorActionPreference = "Stop"
$code = "local ARGS = { x0 = $X0, y0 = $Y0, x1 = $X1, y1 = $Y1, step = $Step }`n" + (Get-Content "$PSScriptRoot\map.lua" -Raw)
$tmp = Join-Path $env:TEMP "fd-map-cmd.lua"
[IO.File]::WriteAllText($tmp, ($code -replace "`r", ""))
& "$PSScriptRoot\..\fd-rcon.ps1" -File $tmp -Port $Port
