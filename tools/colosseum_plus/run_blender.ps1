# COLOSSEUM+ (round 4): run a Blender export script HEADLESS with every file Blender writes kept
# under a scratch folder (TEMP/TMP + BLENDER_USER_CONFIG / SCRIPTS / DATAFILES / EXTENSIONS),
# so nothing lands on the system drive. Blender 4.2 LTS; one process, BelowNormal, killed on timeout.
#   .\tools\colosseum_plus\run_blender.ps1 -Scratch G:\some\scratch -Out src\colosseum\plus\data\models
param([Parameter(Mandatory = $true)][string]$Scratch,
      [string]$Script = "$PSScriptRoot\make_test_assets.py",
      [string]$Out = "$PSScriptRoot\..\..\src\colosseum\plus\data\models",
      [string]$Blender = "C:\Program Files\Blender Foundation\Blender 4.2\blender.exe",
      [int]$TimeoutSec = 300)
foreach ($d in "tmp", "config", "config\ext", "scripts", "datafiles") { New-Item -ItemType Directory -Force "$Scratch\$d" | Out-Null }
$env:TEMP = "$Scratch\tmp"; $env:TMP = "$Scratch\tmp"; $env:TMPDIR = "$Scratch\tmp"
$env:BLENDER_USER_CONFIG = "$Scratch\config"; $env:BLENDER_USER_RESOURCES = "$Scratch\config"
$env:BLENDER_USER_SCRIPTS = "$Scratch\scripts"; $env:BLENDER_USER_DATAFILES = "$Scratch\datafiles"
$env:BLENDER_USER_EXTENSIONS = "$Scratch\config\ext"
$p = Start-Process -FilePath $Blender -ArgumentList @('-b', '--factory-startup', '--python', "`"$Script`"", '--', "`"$Out`"") -PassThru -NoNewWindow `
  -RedirectStandardOutput "$Scratch\blender_stdout.txt" -RedirectStandardError "$Scratch\blender_stderr.txt"
try { $p.PriorityClass = 'BelowNormal' } catch {}
if (-not $p.WaitForExit($TimeoutSec * 1000)) { "timeout: killing pid $($p.Id)"; Stop-Process -Id $p.Id -Force }
Get-Content "$Scratch\blender_stdout.txt" | Select-String "EXPORTED|DONE|Error"
