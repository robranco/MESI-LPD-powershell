<# MESI Linguagens de Programação Dinâmicas [ PowerShell ]
Aluno: 26716-Branco
#>

# Script simples para criar a pasta temp.
Write-Host "Este script cria a pasta temp no diretório atual."

if (Test-Path -Path "./temp") {
	Write-Host "A pasta temp já existe."
} else {
	New-Item -Path "./temp" -ItemType Directory | Out-Null
	Write-Host "Pasta temp criada."
}
