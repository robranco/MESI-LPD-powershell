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
