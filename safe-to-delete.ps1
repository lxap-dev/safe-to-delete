<#
.SYNOPSIS
    Is it safe to delete this folder? Explains the big mystery folders on a Windows PC.
.DESCRIPTION
    Without a path: measures the well-known space hogs and says for each one whether you may delete it,
    what it is for, and the correct way to shrink it. With a path: answers for that path only.
    It never deletes anything.
.PARAMETER Path
    A file or folder you want to know about.
.PARAMETER MinMB
    Hide entries smaller than this. Default 100.
.PARAMETER Json
    Print the result as JSON.
.EXAMPLE
    .\safe-to-delete.ps1
.EXAMPLE
    .\safe-to-delete.ps1 C:\Windows\Installer
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)][string]$Path,
    [ValidateRange(0, 1000000)][int]$MinMB = 100,
    [switch]$Json
)

function New-Entry($Path, $Verdict, $What, $How, [switch]$Fallback) {
    [pscustomobject]@{ Path = $Path; Verdict = $Verdict; What = $What; How = $How; Fallback = [bool]$Fallback }
}

function Get-Catalog {
    $win = $env:SystemRoot; $drive = $env:SystemDrive; $local = $env:LOCALAPPDATA; $user = $env:USERPROFILE; $data = $env:ProgramData
    # YES = delete the contents by hand. USE TOOL = there is a proper way. NO = it breaks something.
    New-Entry "$win\WinSxS" 'NO' 'Windows components, needed for updates and repairs. Explorer shows it too large, because many files are hard links that are counted twice.' 'As administrator: DISM /Online /Cleanup-Image /StartComponentCleanup'
    New-Entry "$win\Installer" 'NO' 'Installer files that programs need for updates, repairs and uninstalling. Deleting them breaks that, often months later.' 'Uninstall programs you no longer use. Windows then removes their files here.'
    New-Entry "$win\Logs\CBS" 'YES' 'Logs of Windows Update and sfc. Can grow to many GB when log compression fails.' 'As administrator: net stop TrustedInstaller, then delete the files inside, not the folder. Windows creates new ones.'
    New-Entry "$win\SoftwareDistribution\Download" 'YES' 'Downloaded Windows updates. Windows downloads again what it still needs.' 'As administrator: net stop wuauserv, delete the contents, net start wuauserv'
    New-Entry "$win\System32\DriverStore" 'NO' 'Your installed drivers. Deleting by hand can stop hardware from working.' 'Settings > System > Storage > Temporary files > Device driver packages, if offered'
    New-Entry "$win\Temp" 'YES' 'Temporary files of Windows and installers. Files in use refuse to be deleted, skip those.' 'Restart first, then delete the contents.'
    New-Entry "$win\MEMORY.DMP" 'YES' 'Memory dump of the last blue screen. Only useful if you still want to analyse that crash.' 'Delete the file as administrator.'
    New-Entry "$win\Minidump" 'YES' 'Small crash reports of past blue screens. Keep them while you are chasing a crash.' 'Delete the contents as administrator.'
    New-Entry "$win\Prefetch" 'NO' 'Helps programs start faster. It stays small and Windows cleans it up itself, so deleting only slows things down.' 'Leave it alone.'
    New-Entry $win 'NO' 'Part of Windows itself.' 'Settings > System > Storage > Temporary files shows what Windows can remove safely.' -Fallback
    New-Entry "$drive\Windows.old" 'USE TOOL' 'Your previous Windows version. Without it you cannot go back to that version. Check it for personal files first.' 'Settings > System > Storage > Cleanup recommendations or Temporary files > Previous Windows installation(s)'
    New-Entry "$drive\hiberfil.sys" 'USE TOOL' 'Stores memory for hibernation and fast startup.' 'As administrator: powercfg /h off   (turns off hibernation and fast startup, powercfg /h on brings them back)'
    New-Entry "$drive\pagefile.sys" 'NO' 'Virtual memory. Programs can crash without it.' 'Leave the size to Windows.'
    New-Entry "$drive\swapfile.sys" 'NO' 'Virtual memory for Store apps.' 'Leave it alone.'
    New-Entry "$drive\System Volume Information" 'USE TOOL' 'Restore points and file system data.' 'Search for "Create a restore point" > Configure, and lower the maximum usage.'
    New-Entry "$drive\`$Recycle.Bin" 'USE TOOL' 'The recycle bin of every user on this PC.' 'Right-click the recycle bin and empty it. Look inside first.'
    New-Entry $env:ProgramFiles 'USE TOOL' 'Installed programs.' 'Uninstall them in Settings > Apps.' -Fallback
    New-Entry ${env:ProgramFiles(x86)} 'USE TOOL' 'Installed programs.' 'Uninstall them in Settings > Apps.' -Fallback
    New-Entry "$data\Package Cache" 'NO' 'Installers that Visual Studio and others need for repairs and uninstalling.' 'Uninstall the programs instead.'
    New-Entry "$data\Microsoft\Windows\WER" 'YES' 'Error reports of crashed programs.' 'Settings > System > Storage > Temporary files > Windows error reports'
    New-Entry "$local\Temp" 'YES' 'Temporary files of your programs. Files in use refuse to be deleted, skip those.' 'Close your programs or restart first, then delete the contents.'
    New-Entry "$local\CrashDumps" 'YES' 'Memory dumps of crashed programs. Only useful for finding the cause of a crash.' 'Delete the contents.'
    New-Entry "$local\NVIDIA\DXCache" 'YES' 'Compiled shaders. Games rebuild them, so the first start afterwards may stutter.' 'Close games, then delete the contents.'
    New-Entry "$local\D3DSCache" 'YES' 'Compiled DirectX shaders. They are rebuilt when needed.' 'Settings > System > Storage > Temporary files > DirectX Shader Cache'
    New-Entry "$local\Packages" 'NO' 'Data and settings of Store apps, and the files of some WSL distributions.' 'Uninstall the app in Settings > Apps.'
    New-Entry "$local\Google\Chrome\User Data" 'USE TOOL' 'Your Chrome profile with bookmarks, passwords and extensions, plus the cache.' 'In Chrome press Ctrl+Shift+Del and choose cached images and files only.'
    New-Entry "$local\Microsoft\Edge\User Data" 'USE TOOL' 'Your Edge profile with favorites, passwords and extensions, plus the cache.' 'In Edge press Ctrl+Shift+Del and choose cached images and files only.'
    New-Entry "$local\Docker" 'USE TOOL' 'The virtual disk with all Docker images, containers and volumes.' 'docker system prune   (never delete the .vhdx file, it holds your volumes)'
    New-Entry "$local\wsl" 'NO' 'The complete disks of your WSL Linux systems, including your files.' 'Delete files inside Linux. wsl --unregister <name> removes a whole system for good.'
    New-Entry "$local\npm-cache" 'USE TOOL' 'Download cache of npm.' 'npm cache clean --force'
    New-Entry "$local\pip\cache" 'USE TOOL' 'Download cache of pip.' 'pip cache purge'
    New-Entry "$local\Yarn\Cache" 'USE TOOL' 'Download cache of Yarn.' 'yarn cache clean'
    New-Entry "$local\pnpm\store" 'USE TOOL' 'Packages your pnpm projects share. Projects can link to these files.' 'pnpm store prune'
    New-Entry "$local\go-build" 'USE TOOL' 'Build cache of Go.' 'go clean -cache'
    New-Entry "$user\.nuget\packages" 'USE TOOL' 'Downloaded .NET packages. The next build downloads them again.' 'dotnet nuget locals global-packages --clear'
    New-Entry "$user\.gradle\caches" 'YES' 'Downloads and build cache of Gradle. The next build takes longer.' 'Run gradle --stop, then delete the contents.'
    New-Entry "$user\.cargo\registry" 'YES' 'Downloaded Rust packages. Cargo downloads them again.' 'Delete the contents while no build is running.'
    New-Entry "$user\.cache\huggingface" 'USE TOOL' 'Downloaded AI models. Often tens of GB, and slow to download again.' 'hf cache ls, then hf cache rm <id>'
    New-Entry "$user\.ollama\models" 'USE TOOL' 'Downloaded Ollama models.' 'ollama list, then ollama rm <model>'
}

function Find-Entry([string]$Path, $Catalog) {
    $full = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path).TrimEnd('\')
    $Catalog | Where-Object {
        $_.Path -and ($full -eq $_.Path -or $full.StartsWith("$($_.Path)\", [StringComparison]::OrdinalIgnoreCase))
    } | Sort-Object { $_.Path.Length } -Descending | Select-Object -First 1
}

function Measure-Paths([string[]]$Paths) {
    if (-not ('SafeToDelete.Sizer' -as [type])) {
        Add-Type -TypeDefinition @'
using System; using System.Collections.Generic; using System.IO; using System.Threading.Tasks;
namespace SafeToDelete {
  public class Size { public long Bytes; public long Skipped; }
  public static class Sizer {
    public static Size[] Measure(string[] paths) {
      var result = new Size[paths.Length];
      Parallel.For(0, paths.Length, new ParallelOptions { MaxDegreeOfParallelism = 4 }, i => result[i] = One(paths[i]));
      return result;
    }
    static Size One(string path) {
      var size = new Size();
      if (!Directory.Exists(path)) {
        try { size.Bytes = new FileInfo(path).Length; } catch (Exception) { size.Skipped++; }
        return size;
      }
      var todo = new Stack<DirectoryInfo>();
      todo.Push(new DirectoryInfo(path));
      while (todo.Count > 0) {
        try {
          foreach (var item in todo.Pop().EnumerateFileSystemInfos()) {
            try {
              // Links point to data that lives somewhere else.
              if ((item.Attributes & FileAttributes.ReparsePoint) != 0 && item is DirectoryInfo) continue;
              var file = item as FileInfo;
              if (file != null) size.Bytes += file.Length; else todo.Push((DirectoryInfo)item);
            } catch (Exception) { size.Skipped++; }
          }
        } catch (Exception) { size.Skipped++; }
      }
      return size;
    }
  }
}
'@
    }
    , [SafeToDelete.Sizer]::Measure($Paths)
}

function Test-Entry([string]$Path) {
    # Protected system files such as pagefile.sys are visible in a listing even when Test-Path fails.
    if (Test-Path -LiteralPath $Path) { return $true }
    $null -ne (Get-ChildItem -LiteralPath (Split-Path $Path) -Force -ErrorAction SilentlyContinue | Where-Object FullName -eq $Path)
}

function Get-Answer($Path, $Catalog) {
    $entry = Find-Entry $Path $Catalog
    if (-not $entry) {
        $entry = New-Entry $Path 'UNKNOWN' 'Not in the catalog, so there is no safe answer.' 'If you do not know what created it, do not delete it. Rename it first and see whether anything breaks.'
    }
    $entry | Select-Object @{ n = 'Asked'; e = { $Path } }, Path, Verdict, What, How
}

function Get-SpaceReport($Catalog, [int]$MinMB) {
    $found = @($Catalog | Where-Object { -not $_.Fallback -and (Test-Entry $_.Path) })
    if (-not $found) { return }
    $sizes = Measure-Paths @($found.Path)
    $rows = for ($i = 0; $i -lt $found.Count; $i++) {
        $found[$i] | Select-Object Path, Verdict, What, How, @{ n = 'Bytes'; e = { $sizes[$i].Bytes } }, @{ n = 'Incomplete'; e = { $sizes[$i].Skipped -gt 0 } }
    }
    # An unreadable folder may be huge, so it is shown even when the measured part is small.
    $rows | Where-Object { $_.Bytes -ge $MinMB * 1MB -or $_.Incomplete } | Sort-Object Bytes -Descending
}

function Show-Entry($Entry, [string]$Prefix) {
    $color = @{ 'YES' = 'Green'; 'USE TOOL' = 'Yellow'; 'NO' = 'Red'; 'UNKNOWN' = 'Gray' }[$Entry.Verdict]
    Write-Host ("`n  {0,-9}" -f $Entry.Verdict) -ForegroundColor $color -NoNewline
    Write-Host " $Prefix$($Entry.Path)"
    Write-Host "            $($Entry.What)" -ForegroundColor Gray
    Write-Host "            How: $($Entry.How)"
}

# Dot-sourcing loads the functions only, which is what the tests do.
if ($MyInvocation.InvocationName -ne '.') {
    $catalog = @(Get-Catalog)
    if ($Path) {
        $answer = Get-Answer $Path $catalog
        if ($Json) { $answer | ConvertTo-Json }
        else {
            Show-Entry $answer
            if ($answer.Verdict -ne 'UNKNOWN' -and $Path.TrimEnd('\') -ne $answer.Path) { Write-Host "            (This answer is for the whole folder above, which contains $Path)" -ForegroundColor DarkGray }
            Write-Host ''
        }
    } else {
        if (-not $Json) { Write-Host "`nMeasuring the usual suspects, this can take a minute..." -ForegroundColor DarkGray }
        $rows = @(Get-SpaceReport $catalog $MinMB)
        if ($Json) { ConvertTo-Json -InputObject $rows }
        else {
            foreach ($row in $rows) {
                $size = $(if ($row.Incomplete) { 'at least ' }) + ('{0:n1} GB  ' -f ($row.Bytes / 1GB))
                Show-Entry $row $size
            }
            if ($rows | Where-Object Incomplete) {
                $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
                $hint = $(if ($isAdmin) { 'Windows protects them even from administrators.' } else { 'Run as administrator for full sizes.' })
                Write-Host "`n  'at least' means some files could not be read. $hint" -ForegroundColor DarkGray
            }
            Write-Host "`nsafe-to-delete 0.1.1 deleted nothing.`n" -ForegroundColor DarkGray
        }
    }
}
