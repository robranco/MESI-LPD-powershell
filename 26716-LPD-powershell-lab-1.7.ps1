<# MESI Linguagens de Programação Dinâmicas [ PowerShell ]
Aluno: 26716-Branco
#>

# Script básico para verificar e renomear um arquivo específico.
Write-Host "Vou verificar se o arquivo ficheiro5.txt existe."

$origem = "./ficheiro5.txt"
$destino = "./new5.log"

if (Test-Path -Path $origem) {
	Write-Host "O arquivo foi encontrado. Renomeando agora..."
	Rename-Item -Path $origem -NewName $destino -Force
	Write-Host "Arquivo renomeado para new5.log."
} else {
	Write-Host "O arquivo ficheiro5.txt não existe neste diretório."
}
