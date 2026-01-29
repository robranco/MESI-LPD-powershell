<# MESI Linguagens de Programação Dinâmicas [ PowerShell ]
Aluno: 26716-Branco
#>

param(
	[switch]$StepByStep
)

$pastaInicial = Get-Location
$logPath = Join-Path -Path $pastaInicial -ChildPath "executedComLets.log"
Set-Content -Path $logPath -Value ("Relatório iniciado em {0}" -f (Get-Date))

function Mostrar-Passo {
	param([string]$Texto)
	Write-Host $Texto
	if ($StepByStep) {
		Read-Host "Pressione Enter para continuar"
	}
}

function Registrar-Resultado {
	param(
		[string]$Titulo,
		$Conteudo
	)
	Add-Content -Path $logPath -Value "----- $Titulo -----"
	if ($null -ne $Conteudo) {
		$Conteudo | Out-String | Add-Content -Path $logPath
	} else {
		Add-Content -Path $logPath -Value "(sem saída visível)"
	}
	Add-Content -Path $logPath -Value ""
}

function Executar-Comando {
	param(
		[string]$Descricao,
		[scriptblock]$Bloco
	)
	Mostrar-Passo $Descricao
	$resultado = & $Bloco
	Registrar-Resultado $Descricao $resultado
	return $resultado
}

$lpddir = "C:\LPD"
$tempPath = Join-Path -Path $lpddir -ChildPath "temp"
$resultadoData = $null

Executar-Comando "a) Coletando dados de versão" { $PSVersionTable }
Executar-Comando "b) Mostrando ajuda do comando update" { Get-Help update }
Executar-Comando "c) Mudando para C:\" { Set-Location -Path "C:\"; Get-Location }
Executar-Comando "d) Criando a pasta LPD" {
	if (-not (Test-Path -Path $lpddir)) {
		New-Item -ItemType Directory -Path $lpddir
	} else {
		"A pasta $lpddir já existia."
	}
}
Executar-Comando "e) Entrando na pasta LPD" { Set-Location -Path $lpddir; Get-Location }
Executar-Comando "f) Abrindo a chave HKCU" { Set-Location -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\"; Get-Location }
Executar-Comando "g) Listando itens da chave" { Get-ChildItem }
Executar-Comando "h) Voltando para C:\LPD" { Set-Location -Path $lpddir; Get-Location }
Executar-Comando "i) Listando C:\\Windows" { Get-ChildItem -Path "C:\Windows\" }
Executar-Comando "j) Listando logs em C:\\Windows" { Get-ChildItem -Path "C:\Windows\" -Filter "*.log" }
Executar-Comando "k) Arquivos maiores que 1MB" { Get-ChildItem -Path "C:\Windows\" | Where-Object { $_.Length -gt 1MB } }
$resultadoData = Executar-Comando "l) Ano bissexto 2031?" { [datetime]::IsLeapYear(2031) }
$resultadoData = Executar-Comando "m) Diferença até 31/12/2025" { [DateTime]"12/31/2025" - [DateTime]::Now }
Executar-Comando "n) Mostrando diferença calculada" { $resultadoData }
Executar-Comando "o) Criando comLets.log" { New-Item -Path (Join-Path $lpddir "comLets.log") -ItemType File -Force }
Executar-Comando "p) Propriedades do executedComLets.log" { Get-ItemProperty -Path $logPath }
Executar-Comando "q) Medindo pesquisa por img0.jpg" {
	Measure-Command { Get-ChildItem -Path "C:\" -Filter "img0.jpg" -Recurse -Force -ErrorAction SilentlyContinue }
}

Set-Location -Path $lpddir

Mostrar-Passo "3) Criando LPD-PowerShell_FicheiroDeTexto.txt"
New-Item -Path (Join-Path $lpddir "LPD-PowerShell_FicheiroDeTexto.txt") -ItemType File -Force | Out-Null

Mostrar-Passo "4) Criando a pasta temp"
if (-not (Test-Path -Path $tempPath)) {
	New-Item -Path $tempPath -ItemType Directory | Out-Null
} else {
	Write-Host "A pasta temp já existia." -ForegroundColor Yellow
}

Mostrar-Passo "5) Gerando o script criarTXTs.ps1"
$criarScriptPath = Join-Path -Path $lpddir -ChildPath "criarTXTs.ps1"
$criarConteudo = @'
<# Script simples para criar arquivos sequenciais. #>

param(
	[string]$NomeBase
)

Write-Host "Este script cria arquivos vazios com nomes sequenciais."
if (-not $NomeBase -or $NomeBase.Trim().Length -eq 0) {
	$NomeBase = Read-Host "Qual será o nome base dos arquivos?"
}

$nomesArquivos = @()
for ($i = 0; $i -le 10; $i++) {
	$nomesArquivos += "$NomeBase$i.txt"
}

$existentes = @()
foreach ($nome in $nomesArquivos) {
	if (Test-Path -Path "./$nome") {
		$existentes += $nome
	}
}

$modo = "T"
if ($existentes.Count -gt 0) {
	Write-Host "Os seguintes arquivos já existem:" -ForegroundColor Yellow
	foreach ($item in $existentes) { Write-Host " - $item" }
	$modo = Read-Host "Digite T para sobrescrever todos ou A para analisar cada arquivo"
} else {
	$modo = "T"
}

foreach ($arquivo in $nomesArquivos) {
	$caminho = "./$arquivo"
	$deveCriar = $true

	if (Test-Path -Path $caminho) {
		if ($modo -ne "T" -and $modo -ne "t") {
			$resposta = Read-Host "O arquivo $arquivo já existe. Deseja sobrescrever? (S/N)"
			if ($resposta -ne "S" -and $resposta -ne "s") {
				$deveCriar = $false
			}
		}
	}

	if ($deveCriar) {
		Set-Content -Path $caminho -Value ""
		Write-Host "Arquivo $arquivo criado ou atualizado."
	} else {
		Write-Host "O arquivo $arquivo foi mantido."
	}
}
'@
Set-Content -Path $criarScriptPath -Value $criarConteudo

Mostrar-Passo "6) Executando criarTXTs.ps1 dentro de temp"
Push-Location -Path $tempPath
try {
	& $criarScriptPath
} finally {
	Pop-Location
}

Mostrar-Passo "7) Renomeando ficheiro5.txt para new5.log"
$origem = Join-Path -Path $tempPath -ChildPath "ficheiro5.txt"
$destino = Join-Path -Path $tempPath -ChildPath "new5.log"
if (Test-Path -Path $origem) {
	Rename-Item -Path $origem -NewName $destino -Force
	Write-Host "Arquivo renomeado."
} else {
	Write-Host "ficheiro5.txt não foi encontrado." -ForegroundColor Yellow
}

Mostrar-Passo "8) Eliminando a pasta temp"
if (Test-Path -Path $tempPath) {
	Remove-Item -Path $tempPath -Recurse -Force
	Write-Host "Pasta temp removida."
} else {
	Write-Host "Nada para remover." -ForegroundColor Yellow
}

Mostrar-Passo "9) Garantindo o spoolerOnOff.ps1 e executando-o"
$spoolerScriptPath = Join-Path -Path $pastaInicial -ChildPath "spoolerOnOff.ps1"
$spoolerConteudo = @'
<# MESI Linguagens de Programação Dinâmicas [ PowerShell ]
Script: spoolerOnOff.ps1
#>

function Obter-StatusSpooler {
	return Get-Service -Name Spooler -ErrorAction Stop
}

function Alternar-Spooler {
	param(
		[System.ServiceProcess.ServiceController] $ServicoAtual
	)

	if ($ServicoAtual.Status -eq 'Running') {
		Write-Host "O serviço de spooler está ativo. Tentando parar..."
		Stop-Service -Name Spooler -Force
		Write-Host "Serviço Spooler parado."
	} else {
		Write-Host "O serviço de spooler está parado. Tentando iniciar..."
		Start-Service -Name Spooler
		Write-Host "Serviço Spooler iniciado."
	}
}

$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
$isAdmin = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $isAdmin) {
	Write-Host "Este script precisa de privilégios de administrador." -ForegroundColor Yellow
	if ($PSCommandPath) {
		Write-Host "Será pedido que autorize a execução elevada (UAC)." -ForegroundColor Yellow
		try {
			Start-Process -FilePath "powershell.exe" -ArgumentList "-ExecutionPolicy Bypass -File `"$PSCommandPath`"" -Verb RunAs
			Write-Host "Uma nova janela elevada deve ter sido aberta."
		} catch {
			Write-Host "Não foi possível abrir a janela elevada automaticamente: $($_.Exception.Message)"
		}
	} else {
		Write-Host "Não consegui descobrir o caminho do script. Execute manualmente como administrador."
	}
	Read-Host "Pressione Enter para fechar esta janela"
	exit 1
}

try {
	Write-Host "Verificando o estado atual do serviço Spooler..."
	$estadoAtual = Obter-StatusSpooler
	Write-Host "Estado atual: $($estadoAtual.Status)"

	Alternar-Spooler -ServicoAtual $estadoAtual

	$estadoNovo = Obter-StatusSpooler
	Write-Host "Novo estado: $($estadoNovo.Status)"
} catch {
	Write-Host "Não foi possível verificar ou alterar o serviço Spooler: $($_.Exception.Message)"
}

Read-Host "Execução concluída. Pressione Enter para sair"
'@
Set-Content -Path $spoolerScriptPath -Value $spoolerConteudo
& $spoolerScriptPath

Set-Location -Path $pastaInicial
Mostrar-Passo "Processo finalizado. Consulte o ficheiro executedComLets.log para detalhes."
