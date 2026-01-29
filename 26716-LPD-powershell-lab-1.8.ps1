<# MESI Linguagens de Programação Dinâmicas [ PowerShell ]
Aluno: 26716-Branco
#>

# Script básico para remover a pasta temp e tudo dentro dela.
Write-Host "Este script remove a pasta temp e o seu conteúdo usando um único comando."

$confirmacao = Read-Host "Deseja mesmo apagar a pasta temp? (S/N)"

if ($confirmacao -eq "S" -or $confirmacao -eq "s") {
	if (Test-Path -Path "./temp") {
		Remove-Item -Path "./temp" -Recurse -Force
		Write-Host "A pasta temp e o conteúdo foram removidos."
	} else {
		Write-Host "A pasta temp não existe neste diretório."
	}
} else {
	Write-Host "Operação cancelada. Nada foi removido."
}
