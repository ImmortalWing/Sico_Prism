<#
.SYNOPSIS
  Send WM_CLOSE to a Sico Prism top-level window by PID or title.

.DESCRIPTION
  Finds a top-level window by owning PID (-ProcessId, recommended because Sico's
  D2D renderer leaves OS window titles empty) or by visible title (-Title /
  -WindowTitleExact), and posts WM_CLOSE to it. The Sico ui@1 event loop turns
  WM_CLOSE into `ui_event.closed`, letting the guest exit cleanly with code 0.

.PARAMETER ProcessId
  Owning process id (sico-runner.exe). Skips the system "Default IME" window.

.EXAMPLE
  .\tools\close-window.ps1 -ProcessId 212084
#>
param(
    [int]$ProcessId = 0,
    [string]$Title = "Sico Prism",
    [string]$WindowTitleExact = ""
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.UTF8Encoding]::new($false)

$sig = @'
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public static class Win32Close {
  public delegate bool EnumProc(IntPtr h, IntPtr d);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc p, IntPtr d);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern int GetWindowTextLength(IntPtr h);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);

  public class Found { public IntPtr H; public string Title; }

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
      list.Add(new Found { H = h, Title = t });
      return true;
    }, IntPtr.Zero);
    return list;
  }

  public static IntPtr FindByPid(uint target) {
    IntPtr found = IntPtr.Zero;
    EnumWindows((h, d) => {
      uint pid; GetWindowThreadProcessId(h, out pid);
      if (pid != target) return true;
      int len = GetWindowTextLength(h);
      var sb = new StringBuilder(len + 1);
      if (len > 0) GetWindowText(h, sb, sb.Capacity);
      if (String.Equals(sb.ToString(), "Default IME", StringComparison.OrdinalIgnoreCase)) return true;
      found = h;
      return false; // stop at the first non-IME window
    }, IntPtr.Zero);
    return found;
  }

  public static bool Close(string exact, string sub) {
    var list = Find(exact, sub);
    if (list.Count == 0) return false;
    var f = list[0];
    // WM_CLOSE = 0x0010
    return PostMessage(f.H, 0x0010, IntPtr.Zero, IntPtr.Zero);
  }

  public static bool ClosePid(uint target) {
    IntPtr h = FindByPid(target);
    if (h == IntPtr.Zero) return false;
    return PostMessage(h, 0x0010, IntPtr.Zero, IntPtr.Zero);
  }
}
'@
if (-not ('Win32Close' -as [type])) {
    Add-Type -TypeDefinition $sig
}

$ok = if ($ProcessId -gt 0) { [Win32Close]::ClosePid([uint32]$ProcessId) } else { [Win32Close]::Close($WindowTitleExact, $Title) }
if ($ok) { Write-Output "WM_CLOSE posted" } else {
    $desc = if ($ProcessId -gt 0) { "PID $ProcessId" } else { "title '$Title' (exact='$WindowTitleExact')" }
    throw "No top-level window matched $desc"
}
