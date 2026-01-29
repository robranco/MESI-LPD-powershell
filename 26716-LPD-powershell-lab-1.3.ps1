<# MESI Linguagens de Programação Dinâmicas [ PowerShell ]
Aluno: 26716-Branco
#>

# Script simples para criar o ficheiro pedido.
Write-Host "Este script cria o ficheiro LPD-PowerShell_FicheiroDeTexto.txt."
$resposta = Read-Host "Deseja criar o ficheiro agora? (S/N)"

if ($resposta -eq "S" -or $resposta -eq "s") {
	New-Item -Path "./LPD-PowerShell_FicheiroDeTexto.txt" -ItemType File -Force | Out-Null
	Write-Host "Ficheiro criado (ou já existia)."
} else {
	Write-Host "Nenhum ficheiro foi criado."
}