<# MESI Linguagens de Programação Dinâmicas [ PowerShell ]
Aluno: 26716-Branco
#>

# Script simples para criar arquivos de texto vazios.
Write-Host "Este script cria arquivos vazios com nomes sequenciais."

# Usa o parâmetro informado ou pergunta o nome base.
$nomeBase = $null
if ($args.Length -gt 0 -and $args[0].Trim().Length -gt 0) {
	$nomeBase = $args[0].Trim()
} else {
	$nomeBase = Read-Host "Qual será o nome base dos arquivos?"
}

$nomesArquivos = @()
for ($i = 0; $i -le 10; $i++) {
	$nomesArquivos += "$nomeBase$i.txt"
}

$existentes = @()
foreach ($nome in $nomesArquivos) {
	if (Test-Path -Path "./$nome") {
		$existentes += $nome
	}
}

$modoSobrescrita = "A"
if ($existentes.Count -gt 0) {
	Write-Host "Os seguintes arquivos já existem:" -ForegroundColor Yellow
	foreach ($arquivoExistente in $existentes) {
		Write-Host " - $arquivoExistente"
	}
	$textoOpcao = "Digite T para sobrescrever todos ou A para analisar arquivo por arquivo:"
	$modoSobrescrita = Read-Host $textoOpcao
} else {
	$modoSobrescrita = "T"
}

foreach ($nomeArquivo in $nomesArquivos) {
	$caminho = "./$nomeArquivo"
	$deveSobrescrever = $true

	if (Test-Path -Path $caminho) {
		if ($modoSobrescrita -ne "T" -and $modoSobrescrita -ne "t") {
			$resposta = Read-Host "O arquivo $nomeArquivo já existe. Deseja sobrescrever? (S/N)"
			if ($resposta -ne "S" -and $resposta -ne "s") {
				$deveSobrescrever = $false
			}
		}
	}

	if ($deveSobrescrever) {
		Set-Content -Path $caminho -Value ""
		Write-Host "Arquivo $nomeArquivo criado ou atualizado."
	} else {
		Write-Host "O arquivo $nomeArquivo foi mantido."
	}
}
