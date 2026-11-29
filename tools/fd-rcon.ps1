<#
Minimal Source-RCON client for the server started by `fd.ps1 host`.
  .\tools\fd-rcon.ps1 "/sc rcon.print(game.tick)"
  .\tools\fd-rcon.ps1 -File script.lua      (sent as one /sc command, in freight-dispatch's
                                            Lua state so `storage` is the mod's; -Level for the scenario's)
Prints the server's reply.
#>
param([string]$Command, [string]$File, [switch]$Level, [string]$Address = "127.0.0.1", [int]$Port = 27015)
$ErrorActionPreference = "Stop"
if ($File) {
  $prefix = if ($Level) { "/sc " } else { "/sc __freight-dispatch__ " }
  $Command = $prefix + ((Get-Content $File -Raw) -replace "`r", "")
}
$pw = (Get-Content "$env:TEMP\fd-host\rcon-password.txt").Trim()
$client = New-Object System.Net.Sockets.TcpClient($Address, $Port)
$stream = $client.GetStream()
$stream.ReadTimeout = 15000
function Send-Packet([int]$id, [int]$type, [string]$body) {
  $b = [Text.Encoding]::UTF8.GetBytes($body)
  $ms = New-Object IO.MemoryStream
  $w = New-Object IO.BinaryWriter($ms)
  $w.Write([int](10 + $b.Length)); $w.Write($id); $w.Write($type); $w.Write($b); $w.Write([byte]0); $w.Write([byte]0)
  $a = $ms.ToArray(); $stream.Write($a, 0, $a.Length)
}
function Read-Exact([int]$n) {
  $buf = New-Object byte[] $n; $got = 0
  while ($got -lt $n) { $r = $stream.Read($buf, $got, $n - $got); if ($r -le 0) { throw "connection closed" }; $got += $r }
  $buf
}
function Read-Packet {
  $size = [BitConverter]::ToInt32((Read-Exact 4), 0)
  $p = Read-Exact $size
  @{ id = [BitConverter]::ToInt32($p, 0); type = [BitConverter]::ToInt32($p, 4)
     body = [Text.Encoding]::UTF8.GetString($p, 8, $size - 10) }
}
Send-Packet 1 3 $pw
do { $r = Read-Packet } while ($r.type -ne 2)
if ($r.id -eq -1) { throw "RCON auth failed" }
Send-Packet 2 2 $Command
$r = Read-Packet
$r.body
$client.Close()
