<#
.SYNOPSIS
  Capture a real on-screen window's client area to a PNG file (Sico Prism tooling).

.DESCRIPTION
  Finds a top-level window whose title matches -Title (or -WindowTitleExact),
  reads its client-area rectangle (the region the Sico Direct2D renderer paints,
  excluding the OS title bar and borders), copies those pixels from the screen
  with System.Drawing CopyFromScreen, and saves them as PNG. Used to produce the
  real-window evidence frames for the Prism demo apps.

  The capture is a screen grab of the live window, so the window must be visible
  and unobstructed on the interactive desktop. A foreground window covering it,
  or a minimized/hidden window, yields wrong pixels; pass -Verbose to see what
  rectangle was captured.

.PARAMETER Title
  Case-insensitive substring match against the window title.

.PARAMETER WindowTitleExact
  Exact window title match (takes precedence over -Title).

.PARAMETER Out
  Destination PNG path (parent directories are created).

.PARAMETER DpiFallback
  If client-rectangle capture fails (e.g. a window not owned by this desktop),
  capture the whole window rect instead. Defaults to $false.

.EXAMPLE
  .\tools\capture-window.ps1 -Title "Sico Prism" -Out reference\galaxy\galaxy-default.png

.NOTES
  Evidence level: runtime-verified real-window screenshot. The script never
  renders offscreen and never fabricates pixels; it copies what is on screen.
#>
param(
    [string]$Title = "Sico Prism",
    [string]$WindowTitleExact = "",
    [string]$Out = "",
    [switch]$DpiFallback
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

if (-not $Out) { throw "Out is required" }
$outFull = (Resolve-Path -LiteralPath (Split-Path -Parent $Out) -ErrorAction SilentlyContinue) -ne $null
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Out) | Out-Null

$sig = @'
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public static class Win32 {
  public delegate bool EnumProc(IntPtr h, IntPtr d);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc p, IntPtr d);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern int GetWindowTextLength(IntPtr h);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref POINT p);
  [DllImport("user32.dll")] public static extern bool GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }

  public class Found { public IntPtr H; public string Title; public RECT Win; public RECT Client; public POINT Origin; }

  public static List<Found> Find(string exact, string sub) {
    var list = new List<Found>();
    EnumWindows((h, d) => {
      if (!IsWindowVisible(h)) return true;
      int len = GetWindowTextLength(h);
      if (len == 0) return true;
      var sb = new StringBuilder(len + 1);
      GetWindowText(h, sb, sb.Capacity);
      string t = sb.ToString();
      bool match = false;
      if (!String.IsNullOrEmpty(exact)) { match = String.Equals(t, exact, StringComparison.Ordinal); }
      else if (!String.IsNullOrEmpty(sub)) { match = t.IndexOf(sub, StringComparison.OrdinalIgnoreCase) >= 0; }
      if (!match) return true;
      var f = new Found(); f.H = h; f.Title = t;
      GetWindowRect(h, out f.Win);
      GetClientRect(h, out f.Client);
      f.Origin = new POINT { X = f.Client.Left, Y = f.Client.Top };
      ClientToScreen(h, ref f.Origin);
      list.Add(f);
      return true;
    }, IntPtr.Zero);
    return list;
  }
}
'@
Add-Type -TypeDefinition $sig

$matches = [Win32]::Find($WindowTitleExact, $Title)
if ($matches.Count -eq 0) { throw "No visible top-level window found with title matching '$Title' (exact='$WindowTitleExact')" }
if ($matches.Count -gt 1) {
    Write-Verbose "Multiple windows matched '$Title'; using the first:"
    $matches | ForEach-Object { Write-Verbose ("  {0}  '{1}'" -f $_.H.ToInt64(), $_.Title) }
}

$w = $matches[0]
$cw = $w.Client.Right - $w.Client.Left
$ch = $w.Client.Bottom - $w.Client.Top
if ($cw -le 0 -or $ch -le 0) {
    if ($DpiFallback) {
        $cw = $w.Win.Right - $w.Win.Left
        $ch = $w.Win.Bottom - $w.Win.Top
        $w.Origin.X = $w.Win.Left; $w.Origin.Y = $w.Win.Top
        Write-Verbose "Client rect empty; falling back to window rect ${cw}x${ch}"
    } else {
        throw "Client rect is empty for window '$($w.Title)'"
    }
}

Write-Verbose "Window '$($w.Title)' handle=$($w.H.ToInt64()) client ${cw}x${ch} at screen ($($w.Origin.X),$($w.Origin.Y))"

$bmp = New-Object System.Drawing.Bitmap($cw, $ch)
$g = [System.Drawing.Graphics]::FromImage($bmp)
try {
    $g.CopyFromScreen($w.Origin.X, $w.Origin.Y, 0, 0, $bmp.Size)
} finally {
    $g.Dispose()
}
try {
    $savePath = Join-Path (Split-Path -Parent $Out) (Split-Path -Leaf $Out)
    $bmp.Save($savePath, [System.Drawing.Imaging.ImageFormat]::Png)
    Write-Output ("saved {0} {1}x{2}" -f $Out, $cw, $ch)
} finally {
    $bmp.Dispose()
}
