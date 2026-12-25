# Plain asserts, so the tests run the same in Windows PowerShell 5.1 and PowerShell 7 without modules.
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\..\safe-to-delete.ps1"
$script:count = 0
function Assert-Equal($Actual, $Expected, $Name) {
    if ("$Actual" -cne "$Expected") { throw "$Name`: expected '$Expected', got '$Actual'" }
    $script:count++
}
$catalog = @(Get-Catalog)
Assert-Equal @($catalog | Where-Object { $_.Verdict -notin 'YES', 'USE TOOL', 'NO' -or -not $_.What -or -not $_.How }).Count 0 'every entry is complete'
Assert-Equal @($catalog.Path | Group-Object | Where-Object Count -gt 1).Count 0 'no duplicate paths'

$win = $env:SystemRoot
Assert-Equal (Get-Answer "$win\Installer" $catalog).Verdict 'NO' 'exact path'
Assert-Equal (Get-Answer "$($win.ToUpper())\installer\" $catalog).Verdict 'NO' 'case and trailing slash'
Assert-Equal (Get-Answer "$win\Logs\CBS\CBS.log" $catalog).Path "$win\Logs\CBS" 'file inside an entry'
Assert-Equal (Get-Answer "$win\System32\kernel32.dll" $catalog).Verdict 'NO' 'anything else in Windows'
Assert-Equal (Get-Answer "$win\Temp\..\System32" $catalog).Verdict 'NO' 'dots cannot turn a NO into a YES'
Assert-Equal (Get-Answer "$($win)Backup" $catalog).Verdict 'UNKNOWN' 'similar name is not a match'
Assert-Equal (Get-Answer "$env:SystemDrive\" $catalog).Verdict 'UNKNOWN' 'drive root'
Assert-Equal (Get-Answer "$env:USERPROFILE\Documents" $catalog).Verdict 'UNKNOWN' 'personal files'

$dir = Join-Path ([IO.Path]::GetTempPath()) "safe-to-delete-$([guid]::NewGuid())"
try {
    [void](New-Item -ItemType Directory "$dir\a\b", "$dir\outside")
    [IO.File]::WriteAllBytes("$dir\a\1.bin", (New-Object byte[] 1000))
    [IO.File]::WriteAllBytes("$dir\a\b\2.bin", (New-Object byte[] 500))
    [IO.File]::WriteAllBytes("$dir\outside\3.bin", (New-Object byte[] 9000))
    [void](New-Item -ItemType Junction -Path "$dir\a\link" -Value "$dir\outside")
    $sizes = Measure-Paths "$dir\a", "$dir\a\1.bin", "$dir\missing"
    Assert-Equal $sizes[0].Bytes 1500 'folder size without linked data'
    Assert-Equal $sizes[1].Bytes 1000 'file size'
    Assert-Equal ($sizes[2].Skipped -gt 0) $true 'unreadable is marked'
    $fake = @((New-Entry "$dir\a" 'YES' 'x' 'y'), (New-Entry "$dir\none" 'NO' 'x' 'y'))
    Assert-Equal @(Get-SpaceReport $fake 0).Count 1 'only existing paths'
    Assert-Equal @(Get-SpaceReport $fake 1).Count 0 'size filter'
} finally {
    if (Test-Path "$dir\a\link") { [IO.Directory]::Delete("$dir\a\link") }
    Remove-Item -LiteralPath $dir -Recurse -Force
}
"$script:count checks passed"
