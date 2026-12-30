$ErrorActionPreference = "Stop"
New-Item -ItemType Directory -Force probe | Out-Null
Add-Type -AssemblyName System.Drawing, System.Windows.Forms
Add-Type @"
using System; using System.Runtime.InteropServices; using System.Text;
public static class W {
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint x, uint y, uint d, UIntPtr e);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
  [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref P p);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  public struct R { public int L, T, Rt, B; } public struct P { public int X, Y; }
  public static string Front() { var s = new StringBuilder(200); GetWindowText(GetForegroundWindow(), s, 200); return s.ToString(); }
}
"@
[W]::SetProcessDPIAware() | Out-Null
$exe = "$PWD\dist\Lathe\Lathe.exe"; $col = "$env:RUNNER_TEMP\col"
function Desk($n) { $b = [System.Windows.Forms.SystemInformation]::VirtualScreen; $m = New-Object System.Drawing.Bitmap $b.Width, $b.Height; $g = [System.Drawing.Graphics]::FromImage($m); $g.CopyFromScreen(0, 0, 0, 0, $m.Size); $m.Save("$PWD\probe\$n.png"); "$n $($b.Width)x$($b.Height) front='$([W]::Front())'" }
function Click($p, $x, $y) { $q = New-Object W+P; $q.X = [int]($x * $k); $q.Y = [int]($y * $k); [W]::ClientToScreen($p.MainWindowHandle, [ref]$q) | Out-Null; [W]::SetCursorPos($q.X, $q.Y) | Out-Null; Start-Sleep -Milliseconds 200; [W]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 80; [W]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 700 }

"--- timers"
foreach ($d in 1000, 4000, 10000) {
  $env:LATHE_SHOT = "$PWD\probe\t$d.png"; $env:LATHE_SHOT_DELAY_MS = "$d"; $env:LATHE_OPEN = "1"; $env:LATHE_TAB = "3d"
  $t = Measure-Command { $p = Start-Process $exe -ArgumentList "--dir", $col -PassThru; $p.WaitForExit(60000) | Out-Null }
  "asked $d ms, ran $([int]$t.TotalMilliseconds) ms, exit $($p.ExitCode)"
}
"LATHE vars: " + (Get-ChildItem env:LATHE* | ForEach-Object { "$($_.Name)=$($_.Value)" })
Remove-Item env:LATHE_*

$k = [Math]::Min(1, [Math]::Min((1024 - 16) / 1060, (720 - 40) / 740))
"--- default folder, real window"
$p = Start-Process $exe -PassThru; Start-Sleep 5
$p.Refresh(); "handle $($p.MainWindowHandle) title '$($p.MainWindowTitle)' alive $(-not $p.HasExited)"
$p.Modules | Where-Object { $_.ModuleName -match 'vcruntime' } | ForEach-Object { $_.FileName }
"Documents: $([Environment]::GetFolderPath('MyDocuments'))"; Get-ChildItem "$([Environment]::GetFolderPath('MyDocuments'))\Lathe" -Recurse | ForEach-Object { $_.FullName }
[W]::SetForegroundWindow($p.MainWindowHandle) | Out-Null; Start-Sleep 1; Desk "1-home"
Click $p 640 200; Desk "2-opened-vase"
Click $p 252 27; Start-Sleep 2; Desk "3-tab-3d"
Click $p 1008 27; Start-Sleep 3; Desk "4-export-dialog"
[System.Windows.Forms.SendKeys]::SendWait("{ENTER}"); Start-Sleep 3; Desk "5-exported"
"after export: alive $(-not $p.HasExited)"
Get-ChildItem "$([Environment]::GetFolderPath('MyDocuments'))\Lathe" -Recurse -File | ForEach-Object { "$($_.FullName) $($_.Length)" }
Get-Content "$([Environment]::GetFolderPath('MyDocuments'))\Lathe\library.json" -TotalCount 12
Click $p 41 27; Desk "6-back-home"
$r = New-Object W+R; [W]::GetWindowRect($p.MainWindowHandle, [ref]$r) | Out-Null; "window $($r.L),$($r.T) to $($r.Rt),$($r.B)"
$p.CloseMainWindow() | Out-Null; if (-not $p.WaitForExit(8000)) { "did not close"; $p.Kill() } else { "closed, exit $($p.ExitCode)" }

"--- command line"
$x = Start-Process $exe -ArgumentList "export", "nope.json" -Wait -PassThru -RedirectStandardError probe\err.txt; "missing file: exit $($x.ExitCode)"
"redirected: " + (Get-Content probe\err.txt -Raw)
cmd /c "dist\Lathe\Lathe.exe export examples\vase.json -o probe\vase.stl 2>&1 | more"
Start-Sleep 2
foreach ($e in "planter", "vase", "vase-hollow", "vase-diamonds", "vase-creases") { Start-Process $exe -ArgumentList "export", "examples\$e.json", "-o", "probe\$e.stl" -Wait }
Get-FileHash probe\*.stl -Algorithm MD5 | ForEach-Object { "$($_.Hash.ToLower()) $(Split-Path $_.Path -Leaf)" }
Remove-Item probe\*.stl
