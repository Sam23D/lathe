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
  [DllImport("user32.dll")] public static extern IntPtr WindowFromPoint(P p);
  public static string At(P p) { var s = new StringBuilder(200); GetWindowText(WindowFromPoint(p), s, 200); return s.ToString(); }
  public struct R { public int L, T, Rt, B; } public struct P { public int X, Y; }
  public static string Front() { var s = new StringBuilder(200); GetWindowText(GetForegroundWindow(), s, 200); return s.ToString(); }
}
"@
[W]::SetProcessDPIAware() | Out-Null
$exe = "$PWD\dist\Lathe\Lathe.exe"; $col = "$env:RUNNER_TEMP\col"
function Desk($n) { $b = [System.Windows.Forms.SystemInformation]::VirtualScreen; $m = New-Object System.Drawing.Bitmap $b.Width, $b.Height; $g = [System.Drawing.Graphics]::FromImage($m); $g.CopyFromScreen(0, 0, 0, 0, $m.Size); $m.Save("$PWD\probe\$n.png"); "$n $($b.Width)x$($b.Height) front='$([W]::Front())'" }
function Click($p, $x, $y) { $q = New-Object W+P; $q.X = [int]($x * $k); $q.Y = [int]($y * $k); [W]::ClientToScreen($p.MainWindowHandle, [ref]$q) | Out-Null; [W]::SetCursorPos($q.X, $q.Y) | Out-Null; Write-Host "  click $($q.X),$($q.Y) on '$([W]::At($q))' front '$([W]::Front())'"; Start-Sleep -Milliseconds 200; [W]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 80; [W]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 700 }

Add-Type @"
using System; using System.Collections.Generic; using System.Runtime.InteropServices; using System.Text;
public static class L {
  delegate bool E(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(E e, IntPtr l);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint p);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] static extern bool IsWindowEnabled(IntPtr h);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
  public static string Of(uint pid) {
    var o = new List<string>(); var f = GetForegroundWindow();
    EnumWindows((h, l) => { uint p; GetWindowThreadProcessId(h, out p); if (p == pid && IsWindowVisible(h)) { var s = new StringBuilder(99); GetWindowText(h, s, 99); o.Add("'" + s + "'" + (IsWindowEnabled(h) ? "" : " disabled") + (h == f ? " FRONT" : "")); } return true; }, IntPtr.Zero);
    return string.Join(", ", o);
  }
}
"@
$k = [double]680 / 740
$docs = "$([Environment]::GetFolderPath('MyDocuments'))\Lathe"

foreach ($n in 1..6) {
  "--- round $n"
  $p = Start-Process $exe -PassThru; Start-Sleep 4; $p.Refresh()
  "start: $([L]::Of($p.Id)) | front '$([W]::Front())'"
  [W]::SetForegroundWindow($p.MainWindowHandle) | Out-Null; Start-Sleep 1
  Click $p 640 200
  "opened: $([L]::Of($p.Id)) | front '$([W]::Front())'"
  if ($n % 2 -eq 0) { Click $p 252 27; Start-Sleep 2 }
  Click $p 1008 27
  $p.Refresh(); $c1 = $p.TotalProcessorTime.TotalMilliseconds; Start-Sleep 3; $p.Refresh(); "  dialog open 3 s: processor $([int]($p.TotalProcessorTime.TotalMilliseconds - $c1)) ms"
  foreach ($w in 1..4) { "  +$w`: $([L]::Of($p.Id)) | front '$([W]::Front())'"; if ([W]::Front() -eq "Export STL") { break }; Start-Sleep -Milliseconds 700 }
  Desk "r$n"
  if ([W]::Front() -eq "Export STL") {
    [System.Windows.Forms.SendKeys]::SendWait($(if ($n -eq 3) { "{ESC}" } else { "round$n{ENTER}" })); $t0 = Get-Date; $p.Refresh(); $c0 = $p.TotalProcessorTime.TotalMilliseconds; $f = "$docs\round$n.stl"
    while (-not (Test-Path $f) -and ((Get-Date) - $t0).TotalSeconds -lt 25) { Start-Sleep -Milliseconds 100 }
    $p.Refresh(); "  file: $(Test-Path $f) after $([int]((Get-Date) - $t0).TotalMilliseconds) ms, processor $([int]($p.TotalProcessorTime.TotalMilliseconds - $c0)) ms"
    Start-Sleep 1
    "after: $([L]::Of($p.Id)) | front '$([W]::Front())'"
  }
  Desk "r$n-after"
  $p.CloseMainWindow() | Out-Null; if (-not $p.WaitForExit(8000)) { "did not close"; $p.Kill() } else { "closed, exit $($p.ExitCode)" }
}
Get-ChildItem $docs -File | ForEach-Object { "$($_.Name) $($_.Length)" }

"--- command line"
$x = Start-Process $exe -ArgumentList "export", "nope.json" -Wait -PassThru -RedirectStandardError probe\err.txt; "missing file: exit $($x.ExitCode)"
"redirected: " + (Get-Content probe\err.txt -Raw)
cmd /c "dist\Lathe\Lathe.exe export examples\vase.json -o probe\vase.stl 2>&1 | more"
Start-Sleep 2
foreach ($e in "planter", "vase", "vase-hollow", "vase-diamonds", "vase-creases") { Start-Process $exe -ArgumentList "export", "examples\$e.json", "-o", "probe\$e.stl" -Wait }
Get-FileHash probe\*.stl -Algorithm MD5 | ForEach-Object { "$($_.Hash.ToLower()) $(Split-Path $_.Path -Leaf)" }
Remove-Item probe\*.stl
