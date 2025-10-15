# auto_build_polling.ps1
param(
    [string]$ProjectPath = (Get-Location).Path,
    [string]$ImageName = "my_arithmetic_api",
    [string]$ContainerName = "my_arithmetic_api_container",
    [int]$PollIntervalSec = 5
)

function Get-FolderHash($path) {
    $files = Get-ChildItem -Path $path -Recurse -File | Where-Object { $_.FullName -notmatch "\\.git\\" }
    $sha = [System.Security.Cryptography.SHA256]::Create()
    $concat = New-Object System.Text.StringBuilder
    foreach ($f in $files | Sort-Object FullName) {
        $concat.Append($f.FullName) | Out-Null
        $bytes = [System.IO.File]::ReadAllBytes($f.FullName)
        $hash = $sha.ComputeHash($bytes)
        $concat.Append([System.BitConverter]::ToString($hash)) | Out-Null
    }
    $utf = [System.Text.Encoding]::UTF8.GetBytes($concat.ToString())
    $final = $sha.ComputeHash($utf)
    return [System.BitConverter]::ToString($final)
}

Write-Host "Watching path: $ProjectPath"
$lastHash = Get-FolderHash $ProjectPath
Write-Host "Initial hash: $lastHash"

while ($true) {
    Start-Sleep -Seconds $PollIntervalSec
    $newHash = Get-FolderHash $ProjectPath
    if ($newHash -ne $lastHash) {
        Write-Host "Change detected: $((Get-Date).ToString())"
        $lastHash = $newHash

        try {
            Write-Host "Building Docker image $ImageName ..."
            docker build -t $ImageName $ProjectPath
            if ($LASTEXITCODE -ne 0) {
                Write-Host "Docker build failed. See output above."
                continue
            }

            Write-Host "Stopping and removing existing container (if exists)..."
            docker stop $ContainerName -t 5 2>$null
            docker rm $ContainerName 2>$null

            Write-Host "Starting new container..."
            docker run -d --name $ContainerName -p 5000:5000 $ImageName

            if ($LASTEXITCODE -eq 0) {
                Write-Host "Deployment succeeded at $((Get-Date).ToString())"
            } else {
                Write-Host "Failed to run container. Check Docker logs."
            }
        } catch {
            Write-Host "Erreur: $_"
        }
    }
}
