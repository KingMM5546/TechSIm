# Read-only baseline check for a fresh Build 4 clone. PowerShell 5.1 or newer.
# No Godot, Git, Python, network access, or installed save required.
[CmdletBinding()]
param(
    [string]$WindowsZip,
    [string]$PlayerFolder
)
$ErrorActionPreference = 'Stop'
$project = (Get-Item -LiteralPath (Join-Path $PSScriptRoot '..')).FullName
$meta = Join-Path $project 'docs\verification'
$sha = [System.Security.Cryptography.SHA256]::Create()

function Get-TechSimFileDigest([string]$PathName) {
    $inputStream = [System.IO.File]::OpenRead($PathName)
    try { return [BitConverter]::ToString($sha.ComputeHash($inputStream)).Replace('-', '').ToLowerInvariant() }
    finally { $inputStream.Dispose() }
}
function Test-TechSimInventory([string]$BaseFolder, [string]$Manifest, [int]$Count, [string]$Label) {
    $prefix = [System.IO.Path]::GetFullPath($BaseFolder).TrimEnd('\','/') + [System.IO.Path]::DirectorySeparatorChar
    $data = Get-Content -LiteralPath (Join-Path $meta $Manifest) -Raw -Encoding UTF8 | ConvertFrom-Json
    $checked = 0
    $problems = [System.Collections.Generic.List[string]]::new()
    foreach ($record in $data.PSObject.Properties) {
        $name = $record.Name
        $file = [System.IO.Path]::GetFullPath([System.IO.Path]::Combine($prefix,$name))
        if (!$file.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) {throw "Unexpected path $name"}
        if (![System.IO.File]::Exists($file)) { $problems.Add("Missing $name") }
        elseif ((Get-TechSimFileDigest $file) -ne $record.Value) { $problems.Add("Changed $name") }
        $checked++
    }
    if ($Count -ne $checked) { throw "Unexpected inventory length for $Label. Expected $Count files, read $checked." }
    if ($problems.Count) {
        $problems | Select-Object -First 16 | Write-Output
        throw "$Label differs from Build 4 in $($problems.Count) paths. This is expected for an edited checkout. No files were changed."
    }
    Write-Output "$Label verified. $checked matching files."
}
try {
    Test-TechSimInventory $project 'Build-4-project.json' 3810 'Project baseline'
    if ($WindowsZip) {
        $file = (Get-Item -LiteralPath $WindowsZip -ErrorAction Stop)
        if ($file.Length -ne 1104808955 -or (Get-TechSimFileDigest $file.FullName) -ne 'b741e362b0f59a3f9a50cd5b0c1a5f6eefa610a681f5080ba1817428beb041d4') {
            throw 'ZIP differs from the reviewed TechSim Build 4 Windows download.'
        }
        Write-Output 'Windows ZIP verified.'
    }
    if ($PlayerFolder) {
        $target = (Get-Item -LiteralPath $PlayerFolder -ErrorAction Stop).FullName
        Test-TechSimInventory $target 'Build-4-Windows.json' 171 'Extracted Windows package'
    }
}
finally { $sha.Dispose() }
