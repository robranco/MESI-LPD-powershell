<# MESI Linguagens de Programação Dinâmicas [ PowerShell ]
Aluno: 26716-Branco
#>

$pastaScript = Split-Path -Parent $MyInvocation.MyCommand.Path
$caminhoLog = Join-Path -Path $pastaScript -ChildPath "executedComLets.log"

if (Test-Path -Path $caminhoLog) {
	Remove-Item -Path $caminhoLog -Force
}

"Relatório iniciado em $(Get-Date)" | Out-File -FilePath $caminhoLog -Encoding utf8

function Write-SaidaLog {
	param(
		[string]$passo,
		[object]$dados
	)

	Add-Content -Path $script:caminhoLog -Value "----- $passo -----"
	if ($null -ne $dados) {
		Add-Content -Path $script:caminhoLog -Value ($dados | Out-String)
	}
	Add-Content -Path $script:caminhoLog -Value ""
}

Write-SaidaLog -passo "Passo a - PSVersionTable" -dados $PSVersionTable

$ajudaAtualizacao = Get-Help update
Write-SaidaLog -passo "Passo b - Get-Help update" -dados $ajudaAtualizacao

Set-Location -Path "C:\"
Write-SaidaLog -passo "Passo c - Set-Location C:\" -dados (Get-Location)

$pastaLPD = New-Item -ItemType Directory -Path "C:\" -Name "LPD" -Force
Write-SaidaLog -passo "Passo d - New-Item -ItemType Directory LPD" -dados $pastaLPD

Set-Location -Path "C:\LPD"
Write-SaidaLog -passo "Passo e - Set-Location LPD" -dados (Get-Location)

Set-Location -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\"
Write-SaidaLog -passo "Passo f - Set-Location HKCU" -dados (Get-Location)

$itensRegistro = Get-ChildItem
Write-SaidaLog -passo "Passo g - Get-ChildItem em HKCU" -dados $itensRegistro

Set-Location -Path "C:\LPD"
Write-SaidaLog -passo "Passo h - Set-Location C:\LPD" -dados (Get-Location)

$caminhoAntigoLog = $caminhoLog
$caminhoNovoLog = Join-Path -Path (Get-Location).Path -ChildPath "executedComLets.log"
Copy-Item -Path $caminhoAntigoLog -Destination $caminhoNovoLog -Force
$caminhoLog = $caminhoNovoLog
Remove-Item -Path $caminhoAntigoLog -Force
Write-SaidaLog -passo "Passo h - Log movido para C:\LPD" -dados "O ficheiro executedComLets.log agora está em C:\LPD"

$conteudoWindows = Get-ChildItem -Path "C:\Windows\"
Write-SaidaLog -passo "Passo i - Get-ChildItem C:\Windows" -dados $conteudoWindows

$arquivosLogWindows = Get-ChildItem -Path "C:\Windows\" -Filter *.log
Write-SaidaLog -passo "Passo j - Get-ChildItem *.log" -dados $arquivosLogWindows

$arquivosMaiores = Get-ChildItem -Path "C:\Windows\" | Where-Object { $_.Length -gt 1MB }
Write-SaidaLog -passo "Passo k - Arquivos maiores que 1MB" -dados $arquivosMaiores

$anoBissexto = [datetime]::IsLeapYear(2031)
Write-SaidaLog -passo "Passo l - Ano bissexto" -dados $anoBissexto

$diferencaDatas = [DateTime]"12/31/2025" - [DateTime]::Now
Write-SaidaLog -passo "Passo m - Diferença entre 31/12/2025 e agora" -dados $diferencaDatas

Write-SaidaLog -passo "Passo n - Mostrar diferença calculada" -dados $diferencaDatas

$novoArquivoSimples = New-Item -Path "comLets.log" -ItemType File -Force
Write-SaidaLog -passo "Passo o - ni comLets.log" -dados $novoArquivoSimples

$propriedadesLog = Get-ItemProperty "executedComLets.log"
Write-SaidaLog -passo "Passo p - Get-ItemProperty executedComLets.log" -dados $propriedadesLog

$tempoPesquisa = Measure-Command { Get-ChildItem -Path c:\ -Filter "img0.jpg" -Recurse -Force -ErrorAction SilentlyContinue }
Write-SaidaLog -passo "Passo q - Measure-Command para img0.jpg" -dados $tempoPesquisa

Write-Host "Comandos executados. Consulte o ficheiro executedComLets.log em C:\LPD."