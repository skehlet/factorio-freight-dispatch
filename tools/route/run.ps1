<#
Send the route builder to a Freight Dispatch server over RCON.
  .\tools\route\run.ps1 -Route routes\dunville-pineford.lua -Action plan [-Port 27015]
  -Action check reports like plan but draws nothing.
The route file must contain a Lua table: { route = {...}, signal_every = 68, announce = "..." }.
#>
param([Parameter(Mandatory = $true)][string]$Route, [ValidateSet("plan", "build", "check")][string]$Action = "plan", [int]$Port = 27015)
$ErrorActionPreference = "Stop"
$here = $PSScriptRoot
$bp = (Get-Content "$here\blueprints.lua" -Raw) -replace "(?m)^return\s*", ""
$args_ = (Get-Content (Resolve-Path $Route) -Raw).Trim()
$code = "local BP = $bp`nlocal ARGS = $args_`nARGS.action = '$Action'`n" + (Get-Content "$here\builder.lua" -Raw)
$tmp = Join-Path $env:TEMP "fd-route-cmd.lua"
[IO.File]::WriteAllText($tmp, ($code -replace "`r", ""))
& "$here\..\fd-rcon.ps1" -File $tmp -Port $Port
