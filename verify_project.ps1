# Validates WhiskerHaven.rbxlx and all Luau source files
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$rbxlxPath = Join-Path $root 'WhiskerHaven.rbxlx'

$errors = New-Object System.Collections.Generic.List[string]

function Add-Err([string]$msg) {
    $errors.Add($msg)
}

# 1. Check .rbxlx exists and parses as valid XML
if (-not (Test-Path $rbxlxPath)) {
    Add-Err "Missing WhiskerHaven.rbxlx"
} else {
    $size = (Get-Item $rbxlxPath).Length
    Write-Host "Found WhiskerHaven.rbxlx ($size bytes)"
    if ($size -lt 50000) {
        Add-Err "WhiskerHaven.rbxlx seems unexpectedly small ($size bytes)"
    }
    try {
        [xml]$doc = Get-Content -Path $rbxlxPath -Raw -Encoding UTF8
        # Check unique referents
        $refs = @{}
        $items = $doc.SelectNodes('//Item')
        foreach ($item in $items) {
            $r = $item.GetAttribute('referent')
            if ([string]::IsNullOrWhiteSpace($r)) {
                Add-Err "Item missing referent attribute: $($item.GetAttribute('class'))"
            } elseif ($refs.ContainsKey($r)) {
                Add-Err "Duplicate referent: $r"
            } else {
                $refs[$r] = $true
            }
        }
        # Verify all 5 expected scripts are embedded
        $expectedScripts = @('GameData', 'ShelterBuilder', 'GameManager', 'DatingClient', 'FeedbackEffects')
        foreach ($sName in $expectedScripts) {
            $node = $doc.SelectSingleNode("//Item[Properties/string[@name='Name' and text()='$sName']]")
            if (-not $node) {
                Add-Err "Missing embedded script '$sName' in WhiskerHaven.rbxlx"
            } else {
                $srcNode = $node.SelectSingleNode("Properties/ProtectedString[@name='Source']")
                if (-not $srcNode -or [string]::IsNullOrWhiteSpace($srcNode.InnerText)) {
                    Add-Err "Empty source for embedded script '$sName'"
                } else {
                    Write-Host "  [OK] Embedded script '$sName' ($($srcNode.InnerText.Length) chars)"
                }
            }
        }
        # Verify lowercase 'size' on Parts
        $badSizeNodes = $doc.SelectNodes("//Item[@class='Part' or @class='SpawnLocation']/Properties/Vector3[@name='Size']")
        if ($badSizeNodes.Count -gt 0) {
            Add-Err "Found capitalized Vector3 name='Size' instead of lowercase 'size' on Part/SpawnLocation"
        }
    } catch {
        Add-Err "XML parse error in WhiskerHaven.rbxlx: $_"
    }
}

# 2. Luau syntax sanity checks (brackets/parens/braces balance & deprecated APIs)
$luauFiles = @(
    'src\ReplicatedStorage\Shared\GameData.luau',
    'src\ServerScriptService\ShelterBuilder.server.luau',
    'src\ServerScriptService\GameManager.server.luau',
    'src\StarterPlayer\StarterPlayerScripts\DatingClient.client.luau',
    'src\StarterPlayer\StarterPlayerScripts\FeedbackEffects.client.luau'
)

foreach ($rel in $luauFiles) {
    $full = Join-Path $root $rel
    if (-not (Test-Path $full)) {
        Add-Err "Missing Luau file: $rel"
        continue
    }
    $text = [System.IO.File]::ReadAllText($full, [System.Text.Encoding]::UTF8)

    # Strip comments and string literals roughly for delimiter counting
    $cleaned = [regex]::Replace($text, '--\[\[[\s\S]*?\]\]', '')
    $cleaned = [regex]::Replace($cleaned, '--[^\r\n]*', '')
    $cleaned = [regex]::Replace($cleaned, '"([^"\\]|\\.)*"', '""')
    $cleaned = [regex]::Replace($cleaned, "'([^'\\]|\\.)*'", "''")

    $parens = ([regex]::Matches($cleaned, '\(').Count) - ([regex]::Matches($cleaned, '\)').Count)
    $braces = ([regex]::Matches($cleaned, '\{').Count) - ([regex]::Matches($cleaned, '\}').Count)
    $brackets = ([regex]::Matches($cleaned, '\[').Count) - ([regex]::Matches($cleaned, '\]').Count)

    if ($parens -ne 0) { Add-Err "${rel}: unbalanced parentheses (delta=$parens)" }
    if ($braces -ne 0) { Add-Err "${rel}: unbalanced curly braces (delta=$braces)" }
    if ($brackets -ne 0) { Add-Err "${rel}: unbalanced square brackets (delta=$brackets)" }

    # Check for deprecated wait( / spawn( / delay(
    if ($cleaned -match '(?<![\.\w])(wait|spawn|delay)\s*\(') {
        Add-Err "${rel}: found deprecated global wait/spawn/delay call; use task.* instead"
    }

    # Check no raw rbxassetid:// references that could fail
    if ($text -match 'rbxassetid://') {
        Add-Err "${rel}: found external rbxassetid:// reference"
    }

    # Check for lines starting with '(' which can trigger Luau ambiguous syntax errors
    if ($cleaned -match '(?m)^\s*\(') {
        Add-Err "${rel}: found statement line starting with '(' (ambiguous Luau syntax risk)"
    }

    Write-Host "  [OK] Static check passed: $rel"
}

# 3. Verify RemoteEvent names match between GameManager and client scripts
$gmText = [System.IO.File]::ReadAllText((Join-Path $root 'src\ServerScriptService\GameManager.server.luau'), [System.Text.Encoding]::UTF8)
$dcText = [System.IO.File]::ReadAllText((Join-Path $root 'src\StarterPlayer\StarterPlayerScripts\DatingClient.client.luau'), [System.Text.Encoding]::UTF8)
$feText = [System.IO.File]::ReadAllText((Join-Path $root 'src\StarterPlayer\StarterPlayerScripts\FeedbackEffects.client.luau'), [System.Text.Encoding]::UTF8)

$clientMatches = [regex]::Matches(($dcText + "`n" + $feText), 'Remotes:WaitForChild\("([^"]+)"\)')
foreach ($m in $clientMatches) {
    $rName = $m.Groups[1].Value
    if ($gmText -notmatch ('"' + [regex]::Escape($rName) + '"')) {
        Add-Err "Client waits for RemoteEvent '$rName' not declared in GameManager"
    }
}
Write-Host "  [OK] RemoteEvent contracts verified"

if ($errors.Count -gt 0) {
    Write-Host "`nVERIFICATION FAILED with $($errors.Count) error(s):" -ForegroundColor Red
    foreach ($e in $errors) {
        Write-Host "  - $e" -ForegroundColor Red
    }
    exit 1
} else {
    Write-Host "`nALL CHECKS PASSED! WhiskerHaven.rbxlx is ready for Roblox Studio." -ForegroundColor Green
    exit 0
}
