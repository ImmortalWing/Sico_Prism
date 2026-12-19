<#
.SYNOPSIS
  Show a created-but-hidden Sico window and capture its client area to a PNG.

.DESCRIPTION
  The Sico sico:script/ui@1 D2D renderer creates its OS window with
  CreateWindowExW and never calls ShowWindow, and does not copy the guest title
  onto the OS title bar (the title is a text node inside the client area), so
  the window exists but stays invisible with an empty title. This tool finds the
  window by owning PID (-ProcessId) or by title (-Title/-WindowTitleExact), calls
  ShowWindow(SW_SHOW), posts WM_PAINT so the shell paints the already-presented
  DIB, waits for the paint, then copies the client-area pixels to a PNG.

  The captured pixels are what the real Direct2D renderer painted into the
  window's client area; the tool does not render anything itself.

.PARAMETER ProcessId
  Owning process id (sico-runner.exe). When set, the largest top-level window
  owned by the process is chosen and -Title/-WindowTitleExact are ignored.

.PARAMETER Title
  Case-insensitive substring match against the window title.

.PARAMETER WindowTitleExact
  Exact window title match (takes precedence over -Title).

.PARAMETER Out
  Destination PNG path (parent directories are created).

.PARAMETER DelayMs
  Paint settle time before the screen copy. Defaults to 900.

.EXAMPLE
  .\tools\show-capture.ps1 -ProcessId 212084 -Out reference\gallery\gallery-default.png

.NOTES
  Evidence level: runtime-verified real-window screenshot. The window is the
  runner's own OS window; only its visibility is changed by this tool.
#>
[CmdletBinding()]
param(
    [int]$ProcessId = 0,
    [string]$Title = "Sico Prism",
    [string]$WindowTitleExact = "",
    [string]$Out = "",
    [int]$DelayMs = 900,
    [int]$ExpectedWidth = 0,
    [int]$ExpectedHeight = 0,
    [int]$ClickX = -1,
    [int]$ClickY = -1
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.UTF8Encoding]::new($false)
Add-Type -AssemblyName System.Drawing

if (-not $Out) { throw "Out is required" }
$outParent = Split-Path -Parent $Out
if (-not [string]::IsNullOrWhiteSpace($outParent)) {
    New-Item -ItemType Directory -Force -Path $outParent | Out-Null
}

$sig = @'
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public static class Win32Show {
  public delegate bool EnumProc(IntPtr h, IntPtr d);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc p, IntPtr d);
  [DllImport("user32.dll")] public static extern int GetWindowTextLength(IntPtr h);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref POINT p);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint flags);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern uint GetDpiForWindow(IntPtr h);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }

  public class Found { public IntPtr H; public string Title; public RECT Client; public POINT Origin; public long Area; }

  public static List<Found> Find(string exact, string sub) {
    var list = new List<Found>();
    EnumWindows((h, d) => {
      int len = GetWindowTextLength(h);
      var sb = new StringBuilder(len + 1);
      if (len > 0) GetWindowText(h, sb, sb.Capacity);
      string t = sb.ToString();
      bool match = false;
      if (!String.IsNullOrEmpty(exact)) { match = String.Equals(t, exact, StringComparison.Ordinal); }
      else if (!String.IsNullOrEmpty(sub)) { match = t.IndexOf(sub, StringComparison.OrdinalIgnoreCase) >= 0; }
      if (!match) return true;
      var f = new Found(); f.H = h; f.Title = t;
      GetClientRect(h, out f.Client);
      f.Origin = new POINT { X = f.Client.Left, Y = f.Client.Top };
      ClientToScreen(h, ref f.Origin);
      f.Area = (long)(f.Client.Right - f.Client.Left) * (f.Client.Bottom - f.Client.Top);
      list.Add(f);
      return true;
    }, IntPtr.Zero);
    return list;
  }

  public static List<Found> FindByPid(uint target) {
    var list = new List<Found>();
    EnumWindows((h, d) => {
      uint pid; GetWindowThreadProcessId(h, out pid);
      if (pid != target) return true;
      int len = GetWindowTextLength(h);
      var sb = new StringBuilder(len + 1);
      if (len > 0) GetWindowText(h, sb, sb.Capacity);
      string t = sb.ToString();
      // Skip the system "Default IME" helper window.
      if (String.Equals(t, "Default IME", StringComparison.OrdinalIgnoreCase)) return true;
      var f = new Found(); f.H = h; f.Title = t;
      GetClientRect(h, out f.Client);
      f.Origin = new POINT { X = f.Client.Left, Y = f.Client.Top };
      ClientToScreen(h, ref f.Origin);
      f.Area = (long)(f.Client.Right - f.Client.Left) * (f.Client.Bottom - f.Client.Top);
      if (f.Area > 0) list.Add(f);
      return true;
    }, IntPtr.Zero);
    // Largest client area wins (the Sico window, not any helper).
    list.Sort((a, b) => b.Area.CompareTo(a.Area));
    return list;
  }

  public static Found Refresh(IntPtr h) {
    var f = new Found(); f.H = h;
    if (!GetClientRect(h, out f.Client)) throw new Exception("GetClientRect failed");
    f.Origin = new POINT { X = f.Client.Left, Y = f.Client.Top };
    if (!ClientToScreen(h, ref f.Origin)) throw new Exception("ClientToScreen failed");
    f.Area = (long)(f.Client.Right - f.Client.Left) * (f.Client.Bottom - f.Client.Top);
    return f;
  }

  public static void ShowAndPaint(IntPtr h) {
    ShowWindow(h, 5); // SW_SHOW
    SetForegroundWindow(h);
    BringWindowToTop(h);
    PostMessage(h, 0x000F, IntPtr.Zero, IntPtr.Zero); // WM_PAINT
  }

  public static bool Print(IntPtr h, IntPtr hdc) {
    // PW_CLIENTONLY (0x00000001) | PW_RENDERFULLCONTENT (0x00000002) = 3
    // so the capture is exactly the window's client area (the D2D frame),
    // excluding the OS title bar.
    return PrintWindow(h, hdc, 3);
  }
}
'@
if (-not ('Win32Show' -as [type])) {
    Add-Type -TypeDefinition $sig
}

$foundWindows = @(if ($ProcessId -gt 0) { [Win32Show]::FindByPid([uint32]$ProcessId) } else { [Win32Show]::Find($WindowTitleExact, $Title) })
if ($foundWindows.Count -eq 0) {
    $desc = if ($ProcessId -gt 0) { "PID $ProcessId" } else { "title matching '$Title' (exact='$WindowTitleExact')" }
    throw "No top-level window found for $desc"
}
Write-Verbose "Matched $($foundWindows.Count) window(s); using the largest:"
$foundWindows | ForEach-Object { Write-Verbose ("  handle={0}  area={1}  '{2}'" -f $_.H.ToInt64(), $_.Area, $_.Title) }

function Capture-PngBytes {
    param([IntPtr]$Handle, [int]$Width, [int]$Height)
    $bmp = New-Object System.Drawing.Bitmap($Width, $Height)
    try {
        $g = [System.Drawing.Graphics]::FromImage($bmp)
        try {
            $hdc = $g.GetHdc()
            try {
                $ok = [Win32Show]::Print($Handle, $hdc)
            } finally {
                $g.ReleaseHdc($hdc)
            }
        } finally {
            $g.Dispose()
        }
        if (-not $ok) { throw "PrintWindow failed for handle $($Handle.ToInt64())" }
        $stream = New-Object System.IO.MemoryStream
        try {
            $bmp.Save($stream, [System.Drawing.Imaging.ImageFormat]::Png)
            return $stream.ToArray()
        } finally {
            $stream.Dispose()
        }
    } finally {
        $bmp.Dispose()
    }
}

$w = $foundWindows[0]
[Win32Show]::ShowAndPaint($w.H)
if ($ClickX -ge 0 -and $ClickY -ge 0) {
    $lParam = [IntPtr](($ClickY -band 0xFFFF) * 0x10000 + ($ClickX -band 0xFFFF))
    [Win32Show]::PostMessage($w.H, 0x0201, [IntPtr]::Zero, $lParam) | Out-Null
}
[System.Threading.Thread]::Sleep($DelayMs)
$w = [Win32Show]::Refresh($w.H)

$cw = $w.Client.Right - $w.Client.Left
$ch = $w.Client.Bottom - $w.Client.Top
if ($cw -le 0 -or $ch -le 0) { throw "Client rect is empty for window handle $($w.H.ToInt64())" }
if ($ExpectedWidth -gt 0 -and $cw -ne $ExpectedWidth) {
    throw "Captured width $cw does not match declared width $ExpectedWidth"
}
if ($ExpectedHeight -gt 0 -and $ch -ne $ExpectedHeight) {
    throw "Captured height $ch does not match declared height $ExpectedHeight"
}
$dpi = [Win32Show]::GetDpiForWindow($w.H)
if ($dpi -eq 0) { throw 'GetDpiForWindow failed' }

$first = Capture-PngBytes -Handle $w.H -Width $cw -Height $ch
$second = Capture-PngBytes -Handle $w.H -Width $cw -Height $ch
$sha = [System.Security.Cryptography.SHA256]::Create()
try {
    $firstHash = [BitConverter]::ToString($sha.ComputeHash($first)).Replace('-', '').ToLowerInvariant()
    $secondHash = [BitConverter]::ToString($sha.ComputeHash($second)).Replace('-', '').ToLowerInvariant()
} finally {
    $sha.Dispose()
}
$repeatMatch = $firstHash -ceq $secondHash
if (-not $repeatMatch) {
    throw "Two captures of the same state differed: $firstHash vs $secondHash"
}
$savePath = [System.IO.Path]::GetFullPath($Out)
[System.IO.File]::WriteAllBytes($savePath, $first)
Write-Output ("saved {0} {1}x{2} (PrintWindow) dpi={3} repeat_match=true sha256={4}" -f
    $Out, $cw, $ch, $dpi, $firstHash)
