[CmdletBinding()]
param(
    [string]$AddonName = "",
    [string]$DistFolder = "dist",
    [switch]$IncludeTimestamp,
    [switch]$OpenDistFolder,
    [switch]$NoClean
)

$ErrorActionPreference = "Stop"

function Write-Section {
    param([string]$Text)
    Write-Host ""
    Write-Host "==== $Text ===="
}

function Remove-IfExists {
    param([string]$PathToRemove)

    if (Test-Path -LiteralPath $PathToRemove) {
        Remove-Item -LiteralPath $PathToRemove -Recurse -Force
    }
}

function Ensure-Directory {
    param([string]$Path)

    if (-not (Test-Path -LiteralPath $Path)) {
        New-Item -ItemType Directory -Path $Path | Out-Null
    }
}

function Get-ProjectRoot {
    if ($PSScriptRoot) {
        return $PSScriptRoot
    }

    return (Get-Location).Path
}

function Get-TocFiles {
    param([string]$Root)

    return Get-ChildItem -Path $Root -Filter "*.toc" -File -Force
}

function Resolve-AddonName {
    param(
        [string]$Root,
        [string]$RequestedAddonName
    )

    if (-not [string]::IsNullOrWhiteSpace($RequestedAddonName)) {
        $tocPath = Join-Path $Root "$RequestedAddonName.toc"
        if (-not (Test-Path -LiteralPath $tocPath)) {
            throw "Se indicó AddonName='$RequestedAddonName', pero no existe '$RequestedAddonName.toc' en la raíz del proyecto."
        }
        return $RequestedAddonName
    }

    $tocFiles = Get-TocFiles -Root $Root

    if ($tocFiles.Count -eq 0) {
        throw "No se encontró ningún archivo .toc en la raíz del proyecto."
    }

    if ($tocFiles.Count -gt 1) {
        $names = $tocFiles | ForEach-Object { $_.BaseName }
        throw "Se encontraron múltiples archivos .toc en la raíz: $($names -join ', '). Usa -AddonName."
    }

    return $tocFiles[0].BaseName
}

function Get-TocValue {
    param(
        [string]$TocFile,
        [string]$Key
    )

    $pattern = "^\s*##\s*$([regex]::Escape($Key))\s*:\s*(.+?)\s*$"
    $line = Get-Content -LiteralPath $TocFile | Where-Object { $_ -match $pattern } | Select-Object -First 1

    if (-not $line) {
        return $null
    }

    $null = $line -match $pattern
    return $Matches[1].Trim()
}

function Get-AddonVersionFromToc {
    param([string]$TocFile)

    $version = Get-TocValue -TocFile $TocFile -Key "Version"

    if ([string]::IsNullOrWhiteSpace($version)) {
        throw "No se encontró la línea de versión en '$TocFile'. Formato esperado: ## Version: 1.1.1"
    }

    return $version
}

function Test-FileNameSafe {
    param([string]$Text)

    $invalidChars = [System.IO.Path]::GetInvalidFileNameChars()
    foreach ($char in $invalidChars) {
        if ($Text.Contains($char)) {
            return $false
        }
    }

    return $true
}

function Get-ShortGitCommit {
    param([string]$Root)

    try {
        $git = Get-Command git -ErrorAction Stop
        $commit = & $git.Source -C $Root rev-parse --short HEAD 2>$null
        if ($LASTEXITCODE -eq 0 -and -not [string]::IsNullOrWhiteSpace($commit)) {
            return $commit.Trim()
        }
    }
    catch {
    }

    return $null
}

function Get-FileSizeString {
    param([long]$Bytes)

    if ($Bytes -ge 1GB) { return "{0:N2} GB" -f ($Bytes / 1GB) }
    if ($Bytes -ge 1MB) { return "{0:N2} MB" -f ($Bytes / 1MB) }
    if ($Bytes -ge 1KB) { return "{0:N2} KB" -f ($Bytes / 1KB) }
    return "$Bytes B"
}

function Write-ReleaseMetadata {
    param(
        [string]$Path,
        [hashtable]$Data
    )

    $Data | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $Path -Encoding UTF8
}

function Get-TocReferencedPaths {
    param([string]$TocFile)

    $lines = Get-Content -LiteralPath $TocFile
    $paths = New-Object System.Collections.Generic.List[string]

    foreach ($line in $lines) {
        $trimmed = $line.Trim()

        if ([string]::IsNullOrWhiteSpace($trimmed)) {
            continue
        }

        if ($trimmed.StartsWith("##")) {
            continue
        }

        if ($trimmed.StartsWith("#")) {
            continue
        }

        $paths.Add($trimmed)
    }

    return $paths
}

function Normalize-RelativePath {
    param([string]$Path)

    $normalized = $Path -replace '/', '\'
    $normalized = $normalized.Trim()

    while ($normalized.StartsWith(".\")) {
        $normalized = $normalized.Substring(2)
    }

    return $normalized
}

function Assert-SafeRelativePath {
    param([string]$RelativePath)

    if ([string]::IsNullOrWhiteSpace($RelativePath)) {
        throw "Se detectó una ruta vacía en el TOC."
    }

    if ([System.IO.Path]::IsPathRooted($RelativePath)) {
        throw "Ruta absoluta no permitida en el TOC: $RelativePath"
    }

    $parts = $RelativePath -split '[\\/]'
    foreach ($part in $parts) {
        if ($part -eq "..") {
            throw "Ruta con '..' no permitida en el TOC: $RelativePath"
        }
    }
}

function Copy-ReferencedItemToStage {
    param(
        [string]$Root,
        [string]$StageDir,
        [string]$RelativePath
    )

    $normalized = Normalize-RelativePath -Path $RelativePath
    Assert-SafeRelativePath -RelativePath $normalized

    $sourcePath = Join-Path $Root $normalized
    if (-not (Test-Path -LiteralPath $sourcePath)) {
        throw "El archivo o carpeta referenciado en el TOC no existe: $normalized"
    }

    $destinationPath = Join-Path $StageDir $normalized
    $destinationParent = Split-Path -Parent $destinationPath

    if (-not [string]::IsNullOrWhiteSpace($destinationParent)) {
        Ensure-Directory -Path $destinationParent
    }

    $item = Get-Item -LiteralPath $sourcePath

    if ($item.PSIsContainer) {
        Copy-Item -LiteralPath $sourcePath -Destination $destinationPath -Recurse -Force
    }
    else {
        Copy-Item -LiteralPath $sourcePath -Destination $destinationPath -Force
    }
}

function Get-DefaultExcludedNames {
    return @(
        "Images",
        "README.md"
    )
}

function Test-IsExcludedByName {
    param(
        [string]$RelativePath,
        [string[]]$ExcludedNames
    )

    $normalized = Normalize-RelativePath -Path $RelativePath
    $firstPart = ($normalized -split '[\\/]')[0]

    foreach ($excluded in $ExcludedNames) {
        if ($firstPart -ieq $excluded) {
            return $true
        }

        if ($normalized -ieq $excluded) {
            return $true
        }
    }

    return $false
}

try {
    $Root = Get-ProjectRoot
    Set-Location $Root

    Write-Section "Resolviendo addon"

    $ResolvedAddonName = Resolve-AddonName -Root $Root -RequestedAddonName $AddonName
    $TocPath = Join-Path $Root "$ResolvedAddonName.toc"

    Write-Host "Addon: $ResolvedAddonName"
    Write-Host "TOC:   $TocPath"

    Write-Section "Leyendo metadata"

    $Version   = Get-AddonVersionFromToc -TocFile $TocPath
    $Interface = Get-TocValue -TocFile $TocPath -Key "Interface"
    $Title     = Get-TocValue -TocFile $TocPath -Key "Title"
    $Notes     = Get-TocValue -TocFile $TocPath -Key "Notes"
    $Author    = Get-TocValue -TocFile $TocPath -Key "Author"
    $GitCommit = Get-ShortGitCommit -Root $Root

    if (-not (Test-FileNameSafe -Text $Version)) {
        throw "La versión '$Version' contiene caracteres inválidos para un nombre de archivo."
    }

    $TimestampSuffix = ""
    if ($IncludeTimestamp) {
        $TimestampSuffix = "-" + (Get-Date -Format "yyyyMMdd-HHmmss")
    }

    $BuildRoot = Join-Path $Root "__build"
    $StageDir  = Join-Path $BuildRoot $ResolvedAddonName
    $DistPath  = Join-Path $Root $DistFolder
    $ZipName   = "$ResolvedAddonName-$Version$TimestampSuffix.zip"
    $ZipPath   = Join-Path $DistPath $ZipName
    $HashPath  = "$ZipPath.sha256"
    $MetaPath  = [System.IO.Path]::ChangeExtension($ZipPath, "json")

    Write-Host "Versión:   $Version"
    if ($Interface) { Write-Host "Interface: $Interface" }
    if ($Author)    { Write-Host "Autor:     $Author" }
    if ($GitCommit) { Write-Host "Commit:    $GitCommit" }

    Write-Section "Preparando carpetas"

    Remove-IfExists -PathToRemove $BuildRoot
    Ensure-Directory -Path $DistPath
    Remove-IfExists -PathToRemove $ZipPath
    Remove-IfExists -PathToRemove $HashPath
    Remove-IfExists -PathToRemove $MetaPath
    Ensure-Directory -Path $StageDir

    Write-Section "Procesando TOC"

    $TocEntries = Get-TocReferencedPaths -TocFile $TocPath
    $ExcludedNames = Get-DefaultExcludedNames

    if ($TocEntries.Count -eq 0) {
        Write-Warning "El TOC no contiene archivos referenciados."
    }

    $Seen = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::OrdinalIgnoreCase)

    foreach ($entry in $TocEntries) {
        $normalized = Normalize-RelativePath -Path $entry

        if (Test-IsExcludedByName -RelativePath $normalized -ExcludedNames $ExcludedNames) {
            Write-Host "Excluido por regla: $normalized"
            continue
        }

        if (-not $Seen.Add($normalized)) {
            Write-Host "Duplicado ignorado: $normalized"
            continue
        }

        Write-Host "Incluyendo desde TOC: $normalized"
        Copy-ReferencedItemToStage -Root $Root -StageDir $StageDir -RelativePath $normalized
    }

    Write-Section "Copiando TOC"

    Copy-Item -LiteralPath $TocPath -Destination (Join-Path $StageDir "$ResolvedAddonName.toc") -Force

    Write-Section "Validando paquete"

    $StagedToc = Join-Path $StageDir "$ResolvedAddonName.toc"
    if (-not (Test-Path -LiteralPath $StagedToc)) {
        throw "No se encontró '$ResolvedAddonName.toc' dentro del staging."
    }

    $LuaFiles = Get-ChildItem -Path $StageDir -Filter "*.lua" -Recurse -File
    if ($LuaFiles.Count -eq 0) {
        Write-Warning "No se encontraron archivos .lua dentro del paquete."
    }

    Write-Section "Generando ZIP"

    Compress-Archive -Path $StageDir -DestinationPath $ZipPath -Force

    if (-not (Test-Path -LiteralPath $ZipPath)) {
        throw "No se pudo generar el archivo ZIP."
    }

    $ZipFile = Get-Item -LiteralPath $ZipPath
    $ZipHash = Get-FileHash -LiteralPath $ZipPath -Algorithm SHA256

    $HashLine = "{0} *{1}" -f $ZipHash.Hash.ToLowerInvariant(), $ZipFile.Name
    Set-Content -LiteralPath $HashPath -Value $HashLine -Encoding ASCII

    $Metadata = @{
        addonName      = $ResolvedAddonName
        version        = $Version
        title          = $Title
        notes          = $Notes
        author         = $Author
        interface      = $Interface
        zipFileName    = $ZipFile.Name
        zipFullPath    = $ZipFile.FullName
        zipSizeBytes   = $ZipFile.Length
        zipSizeHuman   = (Get-FileSizeString -Bytes $ZipFile.Length)
        sha256         = $ZipHash.Hash.ToLowerInvariant()
        gitCommitShort = $GitCommit
        builtAt        = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
        tocEntries     = $TocEntries
    }

    Write-ReleaseMetadata -Path $MetaPath -Data $Metadata

    Write-Section "Resultado"

    Write-Host "ZIP:       $($ZipFile.FullName)"
    Write-Host "Tamaño:    $(Get-FileSizeString -Bytes $ZipFile.Length)"
    Write-Host "SHA256:    $($ZipHash.Hash.ToLowerInvariant())"
    Write-Host "HASH FILE: $HashPath"
    Write-Host "META FILE: $MetaPath"

    Write-Host ""
    Write-Host "Build completado correctamente."

    if ($OpenDistFolder) {
        Start-Process explorer.exe $DistPath
    }
}
catch {
    Write-Error "Error durante el build: $($_.Exception.Message)"
    exit 1
}
finally {
    if (-not $NoClean) {
        Remove-IfExists -PathToRemove (Join-Path (Get-ProjectRoot) "__build")
    }
}