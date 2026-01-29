<# MESI Linguagens de Programação Dinâmicas [ PowerShell ]
Aluno: 26716-Branco
#>

# Script simples que executa outro script dentro da pasta temp.
Write-Host "Este script garante que o próximo comando rode dentro da pasta temp."

$tempPath = Join-Path -Path (Get-Location) -ChildPath "temp"

if (-not (Test-Path -Path $tempPath)) {
	Write-Host "A pasta temp não existia e foi criada agora."
	New-Item -Path $tempPath -ItemType Directory | Out-Null
}

Push-Location -Path $tempPath
Write-Host "Agora estamos dentro de: $tempPath"

$scriptNome = Read-Host "Qual script (.ps1) deseja executar aqui? (deixe vazio para não executar nada)"

if ($scriptNome -and $scriptNome.Trim().Length -gt 0) {
	$scriptNome = $scriptNome.Trim()
	if (Test-Path -Path $scriptNome) {
		Write-Host "Executando $scriptNome..."
		& "./$scriptNome"
	} else {
		Write-Host "O script $scriptNome não foi encontrado nesta pasta."
	}
} else {
	Write-Host "Nenhum script foi executado."
}

Pop-Location
Write-Host "Voltando para a pasta original."
