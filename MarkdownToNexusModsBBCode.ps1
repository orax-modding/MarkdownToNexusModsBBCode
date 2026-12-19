param(
    [Parameter()]
    [string]$InputFile,
    [Parameter()]
    [string]$OutputFile,
    [Parameter()]
    [string]$ConfigFile,
    [Parameter()]
    [string]$PublishDir
)

if ($PublishDir) {
    # Publish mode: the script runs from the mod's PUBLISH folder.
    $publishPath = (Resolve-Path -LiteralPath $PublishDir).Path
    $modFolder = Split-Path -Path $publishPath -Parent
    $modName = Split-Path -Path $modFolder -Leaf
    $outputMd = Join-Path $publishPath "OUTPUT.md"
    if (-not $InputFile) { $InputFile = Join-Path $modFolder "$modName\README.md" }
    if (-not $OutputFile) { $OutputFile = Join-Path $publishPath "description_NexusMods.txt" }
    if (-not $ConfigFile) { $ConfigFile = Join-Path $PSScriptRoot "config\default.lua" }
} else {
    if (-not $InputFile) {
        Write-Error "InputFile is required"
        exit 1
    }
    if (-not $OutputFile) {
        $OutputFile = [System.IO.Path]::ChangeExtension($InputFile, ".txt")
    }
    $outputMd = Join-Path (Get-Location).ProviderPath "OUTPUT.md"
}

if (-not (Test-Path $InputFile)) {
    Write-Error "Input file not found: $InputFile"
    exit 1
}

$content = Get-Content -Raw -LiteralPath $InputFile
# Remove exclude blocks, with their line breaks when the block is alone on its line(s).
$nl = '(?:\r\n|\r|\n)'
$pre = '(?<=\r\n|(?<!\r)\n|\r(?!\n))'
$block = '<!-- begin-exclude -->.*?<!-- end-exclude -->'
$excludePattern = "(?s)(?:\A${block}${nl}*|(?:${pre}${nl})?(?<sol>${pre})?${block}(?(sol)${nl}?))"
$content = [regex]::Replace($content, $excludePattern, '')
[System.IO.File]::WriteAllText($outputMd, $content, (New-Object System.Text.UTF8Encoding($false)))

$writerPath = Join-Path $PSScriptRoot "writers\bbcode-nexusmods.lua"

$pandocArgs = @()

if ($ConfigFile) {
    $pandocArgs += "-V"
    $pandocArgs += "config=$ConfigFile"
}

pandoc -f gfm -t $writerPath --eol=lf $outputMd -o $OutputFile @pandocArgs
