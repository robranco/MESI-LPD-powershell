<# MESI 2025/2026 LPD [ PowerShell ]
Aluno: 26716 
#>

[CmdletBinding()]
param(
    [string]$ArquivoTexto = "meusLoginsEntreDatas.txt",
    [string]$ArquivoCsv = "meusLoginsEntreDatas.csv",
    [string]$ArquivoHtml = "meusLoginsEntreDatas.html",
    [string]$ArquivoErros = "error.log"
)

# Script simples para recolher logins e logouts entre duas datas fornecidas.

$script:CaminhoScript = (Resolve-Path -Path $MyInvocation.MyCommand.Path).Path
$script:PastaBase = Split-Path -Parent $script:CaminhoScript
if (-not $script:PastaBase) { $script:PastaBase = (Get-Location).Path }

$script:MomentoExecucao = Get-Date
$nomePastaIso = $script:MomentoExecucao.ToString("yyyy-MM-ddTHH_mm_ssK")
$caracteresInvalidos = [System.IO.Path]::GetInvalidFileNameChars()
foreach ($ch in $caracteresInvalidos) {
    $nomePastaIso = $nomePastaIso.Replace($ch, '_')
}
$nomePastaIso = $nomePastaIso.Replace('+', '_')
$script:PastaExecucao = Join-Path $script:PastaBase $nomePastaIso

try {
    if (-not (Test-Path -Path $script:PastaExecucao)) {
        New-Item -Path $script:PastaExecucao -ItemType Directory | Out-Null
    }
} catch {
    Write-Host "Nao consegui criar a pasta de saida $script:PastaExecucao." -ForegroundColor Red
    throw
}

$script:ArquivoTextoCompleto = Join-Path $script:PastaExecucao $ArquivoTexto
$script:ArquivoCsvCompleto = Join-Path $script:PastaExecucao $ArquivoCsv
$script:ArquivoHtmlCompleto = Join-Path $script:PastaExecucao $ArquivoHtml
$script:ArquivoErrosCompleto = Join-Path $script:PastaExecucao $ArquivoErros
$script:EventosGuardados = @()
$script:DataInicio = $null
$script:DataFim = $null
$script:LimiteLogAntigo = $null
$script:LimiteLogRecente = $null

$identidadeAtual = [System.Security.Principal.WindowsIdentity]::GetCurrent()
$principalAtual = New-Object System.Security.Principal.WindowsPrincipal($identidadeAtual)
$nomeUsuario = $identidadeAtual.Name
$temPrivilegioAdmin = $principalAtual.IsInRole([System.Security.Principal.WindowsBuiltInRole]::Administrator)
$script:TemPrivilegioAdmin = $temPrivilegioAdmin

if ($temPrivilegioAdmin) {
    Write-Host "Usuario atual: $nomeUsuario (com privilegios de administrador)" -ForegroundColor Green
} else {
    Write-Host "Usuario atual: $nomeUsuario (sem privilegios de administrador)" -ForegroundColor Yellow
    Write-Host "Pode ser necessario abrir o PowerShell como administrador para aceder ao registro de seguranca." -ForegroundColor Yellow
}

Write-Host "Bem-vindo! Este script recolhe logins e logouts entre datas." -ForegroundColor Cyan
Write-Host "Pasta desta execucao (ISO 8601): $script:PastaExecucao" -ForegroundColor Cyan

Write-Host "Ficheiros de saida:" -ForegroundColor Cyan
Write-Host "- Texto: $script:ArquivoTextoCompleto"
Write-Host "- CSV:   $script:ArquivoCsvCompleto"
Write-Host "- HTML:  $script:ArquivoHtmlCompleto"
Write-Host "- Erros: $script:ArquivoErrosCompleto"

$script:EventoIdsMonitorizados = @(4624, 4625, 4634, 4647, 4648, 4672, 4720)
$script:EventosComTipoLogon = @(4624, 4625, 4648, 4672)
$script:EventoDescricao = @{
    4624 = "Login bem sucedido"
    4625 = "Login falhou"
    4634 = "Logoff concluido"
    4647 = "Logoff iniciado pelo utilizador"
    4648 = "Credenciais explicitas (RunAs)"
    4672 = "Login com privilegios especiais"
    4720 = "Conta de utilizador criada"
}
$script:LogonTypeDescricao = @{
    2  = "Console local"
    3  = "Logon de rede"
    4  = "Logon em lote (tarefas)"
    5  = "Servico do Windows"
    7  = "Desbloqueio de estacao"
    8  = "Rede com credenciais em claro"
    9  = "Credenciais diferentes (RunAs)"
    10 = "Logon remoto interactivo (RDP)"
    11 = "Credenciais em cache"
    12 = "Logon remoto com cache"
    13 = "Desbloqueio com cache"
}

function Registrar-Erro {
    param([string]$Mensagem)

    $linha = "{0:yyyy-MM-ddTHH:mm:ssK} - {1}" -f (Get-Date), $Mensagem
    try {
        Add-Content -Path $script:ArquivoErrosCompleto -Value $linha -Encoding UTF8
    } catch {
        Write-Host "Falha ao escrever no error.log" -ForegroundColor Red
    }
}

function Mostrar-LimitesEventos {
    param([System.Collections.IEnumerable]$Eventos)

    if (-not $Eventos -or $Eventos.Count -eq 0) {
        return
    }

    $ordenado = $Eventos | Sort-Object Momento
    $maisAntigo = $ordenado[0].Momento.ToString("yyyy-MM-ddTHH:mm:ssK")
    $maisRecente = $ordenado[-1].Momento.ToString("yyyy-MM-ddTHH:mm:ssK")

    Write-Host "Evento mais antigo: $maisAntigo" -ForegroundColor Cyan
    Write-Host "Evento mais recente: $maisRecente" -ForegroundColor Cyan
}

function Obter-DescricaoEvento {
    param([int]$Id)

    if ($script:EventoDescricao.ContainsKey($Id)) {
        return $script:EventoDescricao[$Id]
    }
    return "Evento $Id"
}

function Obter-DescricaoLogonType {
    param([Nullable[int]]$Codigo)

    if ($null -eq $Codigo) {
        return "Nao aplicavel"
    }

    if ($script:LogonTypeDescricao.ContainsKey($Codigo)) {
        return $script:LogonTypeDescricao[$Codigo]
    }

    return "Tipo de logon $Codigo"
}

function Obter-ResumoPorUtilizador {
    param([System.Collections.IEnumerable]$Dados)

    if (-not $Dados -or $Dados.Count -eq 0) {
        return @()
    }

    return $Dados |
        Group-Object {
            if ([string]::IsNullOrWhiteSpace($_.Utilizador)) {
                'Nao identificado'
            } else {
                $_.Utilizador
            }
        } |
        ForEach-Object {
            $grupo = $_
            $logins = ($grupo.Group | Where-Object { $_.EventoId -eq 4624 }).Count
            $logouts = ($grupo.Group | Where-Object { $_.EventoId -eq 4634 -or $_.EventoId -eq 4647 }).Count
            $ordenado = $grupo.Group | Sort-Object Momento
            $maisAntigo = $ordenado[0].MomentoIso
            $maisRecente = $ordenado[-1].MomentoIso
            [PSCustomObject]@{
                Utilizador = $grupo.Name
                Total      = $grupo.Count
                Logins     = $logins
                Logouts    = $logouts
                MaisAntigo = $maisAntigo
                MaisRecente = $maisRecente
            }
        } |
        Sort-Object Total -Descending
}

function Obter-ResumoPorEvento {
    param([System.Collections.IEnumerable]$Dados)

    if (-not $Dados -or $Dados.Count -eq 0) {
        return @()
    }

    return $Dados |
        Group-Object EventoId |
        ForEach-Object {
            $grupoEvento = $_
            $eventoId = 0
            if (-not [int]::TryParse($grupoEvento.Name, [ref]$eventoId)) {
                $eventoId = 0
            }
            [PSCustomObject]@{
                EventoId  = $eventoId
                Descricao = Obter-DescricaoEvento -Id $eventoId
                Total     = $grupoEvento.Count
            }
        } |
        Sort-Object Total -Descending
}

function Obter-TotalEventosDisponiveis {
    try {
        $info = Get-WinEvent -ListLog Security -ErrorAction Stop
        if ($null -eq $info -or -not $info.RecordCount) {
            return 0
        }
        return [int]$info.RecordCount
    } catch {
        Write-Host "Nao consegui descobrir o tamanho do log de seguranca." -ForegroundColor Yellow
        Registrar-Erro "Erro ao obter tamanho do log: $($_.Exception.Message)"
        return 0
    }
}

function Pedir-Elevacao {
    $resposta = Read-Host "Deseja abrir o PowerShell com privilegios elevados agora? (s/n)"
    if ($resposta -match '^[sS]$') {
        try {
            $argumentos = @("-NoExit", "-File", $script:CaminhoScript)
            Start-Process -FilePath "powershell.exe" -Verb RunAs -ArgumentList $argumentos -WorkingDirectory $script:PastaBase
            Write-Host "Nova janela em modo administrador solicitada. Execute o script la." -ForegroundColor Cyan
        } catch {
            Write-Host "Nao consegui pedir elevacao via UAC." -ForegroundColor Red
            Registrar-Erro "Falha ao pedir elevacao: $($_.Exception.Message)"
        }
    } else {
        Write-Host "Execute manualmente como administrador e volte a correr o script." -ForegroundColor Yellow
    }
}

function Atualizar-LimitesLogSeguranca {
    if ($script:LimiteLogAntigo -and $script:LimiteLogRecente) {
        return
    }

    try {
        $maisAntigo = Get-WinEvent -FilterHashtable @{ LogName = 'Security' } -MaxEvents 1 -Oldest -ErrorAction Stop
        if ($maisAntigo) {
            $script:LimiteLogAntigo = $maisAntigo.TimeCreated
        }

        $maisRecente = Get-WinEvent -FilterHashtable @{ LogName = 'Security' } -MaxEvents 1 -ErrorAction Stop
        if ($maisRecente) {
            $script:LimiteLogRecente = $maisRecente.TimeCreated
        }
    } catch {
        Registrar-Erro "Erro ao determinar limites do log: $($_.Exception.Message)"
    }
}

function Obter-IntervaloEfetivo {
    param(
        [datetime]$DesejadoInicio,
        [datetime]$DesejadoFim
    )

    Atualizar-LimitesLogSeguranca

    $inicioEfetivo = $DesejadoInicio
    $fimEfetivo = $DesejadoFim
    $hoje = Get-Date

    if ($script:LimiteLogAntigo -and $inicioEfetivo -lt $script:LimiteLogAntigo) {
        $inicioEfetivo = $script:LimiteLogAntigo
    }

    if ($script:LimiteLogRecente -and $fimEfetivo -gt $script:LimiteLogRecente) {
        $fimEfetivo = $script:LimiteLogRecente
    }

    if ($fimEfetivo -gt $hoje) {
        $fimEfetivo = $hoje
    }

    if ($inicioEfetivo -gt $fimEfetivo) {
        if ($script:LimiteLogAntigo -and $DesejadoFim -lt $script:LimiteLogAntigo) {
            $inicioEfetivo = $script:LimiteLogAntigo
            if ($script:LimiteLogRecente) {
                $fimEfetivo = $script:LimiteLogRecente
            } else {
                $fimEfetivo = $script:LimiteLogAntigo
            }
        } elseif ($script:LimiteLogRecente -and $DesejadoInicio -gt $script:LimiteLogRecente) {
            if ($script:LimiteLogAntigo) {
                $inicioEfetivo = $script:LimiteLogAntigo
            } else {
                $inicioEfetivo = $script:LimiteLogRecente
            }
            $fimEfetivo = $script:LimiteLogRecente
        } else {
            $inicioEfetivo = $fimEfetivo
        }
    }

    return [PSCustomObject]@{
        Inicio = $inicioEfetivo
        Fim    = $fimEfetivo
    }
}

function Pedir-Data {
    param([string]$Mensagem)

    while ($true) {
        $entrada = Read-Host $Mensagem
        [datetime]$resultado = [datetime]::MinValue
        if ([datetime]::TryParse($entrada, [ref]$resultado)) {
            return $resultado
        }
        Write-Host "Formato invalido. Use ISO 8601, por exemplo 2024-05-01" -ForegroundColor Yellow
    }
}

function Definir-Datas {
    Write-Host "Vamos definir o intervalo de datas (ISO 8601 - AAAA-MM-DD)." -ForegroundColor Cyan
    $inicio = Pedir-Data -Mensagem "Introduza a data inicial"
    $fim = Pedir-Data -Mensagem "Introduza a data final"

    Atualizar-LimitesLogSeguranca

    $hoje = Get-Date
    $inicioIso = $inicio.ToString("yyyy-MM-ddTHH:mm:ssK")
    $fimIso = $fim.ToString("yyyy-MM-ddTHH:mm:ssK")

    if ($script:LimiteLogAntigo -and $inicio -lt $script:LimiteLogAntigo) {
        $limiteIso = $script:LimiteLogAntigo.ToString("yyyy-MM-ddTHH:mm:ssK")
        Write-Host "Aviso: a data inicial $inicioIso e anterior ao primeiro evento ($limiteIso). Tratarei apenas os eventos disponiveis." -ForegroundColor Yellow
    }

    if ($script:LimiteLogRecente -and $fim -gt $script:LimiteLogRecente) {
        $recenteIso = $script:LimiteLogRecente.ToString("yyyy-MM-ddTHH:mm:ssK")
        Write-Host "Aviso: a data final $fimIso e posterior ao evento mais recente ($recenteIso). Tratarei apenas os eventos disponiveis." -ForegroundColor Yellow
    }

    if ($inicio -gt $hoje) {
        Write-Host "Aviso: a data inicial $inicioIso esta no futuro de hoje ($($hoje.ToString("yyyy-MM-dd")))." -ForegroundColor Yellow
    }

    if ($fim -gt $hoje) {
        Write-Host "Aviso: a data final $fimIso esta no futuro de hoje ($($hoje.ToString("yyyy-MM-dd")))." -ForegroundColor Yellow
    }

    if ($fim -lt $inicio) {
        Write-Host "Erro: a data final $fimIso e anterior a data inicial $inicioIso. Volte ao menu e tente novamente." -ForegroundColor Red
        return
    }

    $intervaloEfetivo = Obter-IntervaloEfetivo -DesejadoInicio $inicio -DesejadoFim $fim
    $script:DataInicio = $intervaloEfetivo.Inicio
    $script:DataFim = $intervaloEfetivo.Fim

    $inicioIsoFinal = $script:DataInicio.ToString("yyyy-MM-ddTHH:mm:ssK")
    $fimIsoFinal = $script:DataFim.ToString("yyyy-MM-ddTHH:mm:ssK")

    if ($script:DataInicio -ne $inicio -or $script:DataFim -ne $fim) {
        Write-Host "Intervalo ajustado para: $inicioIsoFinal ate $fimIsoFinal (limitado aos eventos existentes)" -ForegroundColor Yellow
    } else {
        Write-Host "Intervalo definido: $inicioIsoFinal ate $fimIsoFinal" -ForegroundColor Green
    }
}

function Garantir-Datas {
    if (-not $script:DataInicio -or -not $script:DataFim) {
        Write-Host "Ainda nao definiu datas. Vou pedir agora." -ForegroundColor Yellow
        Definir-Datas
    }
}

function Converter-Eventos {
    param([System.Diagnostics.Eventing.Reader.EventRecord[]]$Eventos)

    foreach ($evento in $Eventos) {
        $descricaoEvento = Obter-DescricaoEvento -Id $evento.Id
        $momento = $evento.TimeCreated
        $momentoIso = $momento.ToString("yyyy-MM-ddTHH:mm:ssK")

        $utilizador = "Nao identificado"
        if ($evento.Properties.Count -gt 5 -and -not [string]::IsNullOrWhiteSpace($evento.Properties[5].Value)) {
            $utilizador = $evento.Properties[5].Value
        }

        $origem = "Sem dados"
        if ($evento.Properties.Count -gt 11 -and -not [string]::IsNullOrWhiteSpace($evento.Properties[11].Value)) {
            $origem = $evento.Properties[11].Value
        }

        $logonTypeNumero = $null
        if ($script:EventosComTipoLogon -contains $evento.Id -and $evento.Properties.Count -gt 8) {
            $valorBruto = $evento.Properties[8].Value
            if ($valorBruto) {
                [int]$logonTemp = 0
                if ([int]::TryParse($valorBruto.ToString(), [ref]$logonTemp)) {
                    $logonTypeNumero = $logonTemp
                }
            }
        }
        $descricaoLogon = Obter-DescricaoLogonType -Codigo $logonTypeNumero

        [PSCustomObject]@{
            EventoId        = $evento.Id
            Tipo            = $descricaoEvento
            LogonType       = $logonTypeNumero
            DescricaoLogon  = $descricaoLogon
            Momento         = $momento
            MomentoIso      = $momentoIso
            Utilizador      = $utilizador
            Origem          = $origem
            Maquina         = $evento.MachineName
        }
    }
}

function Recolher-Eventos {
    Garantir-Datas
    Write-Host "A recolher eventos entre as datas escolhidas..." -ForegroundColor Cyan

    $intervaloEfetivo = Obter-IntervaloEfetivo -DesejadoInicio $script:DataInicio -DesejadoFim $script:DataFim
    $inicioEf = $intervaloEfetivo.Inicio
    $fimEf = $intervaloEfetivo.Fim

    $inicioEfIso = $inicioEf.ToString("yyyy-MM-ddTHH:mm:ssK")
    $fimEfIso = $fimEf.ToString("yyyy-MM-ddTHH:mm:ssK")
    Write-Host "Intervalo efetivo usado: $inicioEfIso ate $fimEfIso" -ForegroundColor Cyan

    $filtro = @{ LogName = 'Security'; Id = $script:EventoIdsMonitorizados }
    $filtro.StartTime = $inicioEf
    $filtro.EndTime = $fimEf

    $limiteEventos = Obter-TotalEventosDisponiveis
    if ($limiteEventos -le 0) {
        $limiteEventos = 1000
        Write-Host "Nao consegui determinar o tamanho do log. Vou tentar recolher ate $limiteEventos eventos." -ForegroundColor Yellow
    } else {
        Write-Host "Vou tentar recolher ate $limiteEventos eventos disponiveis." -ForegroundColor Cyan
    }

    try {
        $eventos = Get-WinEvent -FilterHashtable $filtro -MaxEvents $limiteEventos -Oldest -ErrorAction Stop
    } catch {
        $mensagemErro = $_.Exception.Message

        if ($mensagemErro -match 'No events were found') {
            Write-Host "Nao encontrei eventos no intervalo indicado." -ForegroundColor Yellow
            if (-not $script:TemPrivilegioAdmin) {
                Write-Host "Pode ser falta de permissao. Vou sugerir elevacao." -ForegroundColor Yellow
                Pedir-Elevacao
            }
            return
        }

        Write-Host "Nao consegui ler o registro de seguranca. possivel falta de permissao ou filtro muito pesado." -ForegroundColor Red
        Registrar-Erro "Erro ao recolher eventos: $mensagemErro"
        if (-not $script:TemPrivilegioAdmin) {
            Pedir-Elevacao
        } else {
            Write-Host "Como ja esta em modo administrador, tente reduzir o intervalo ou verificar o log." -ForegroundColor Yellow
        }
        return
    }

    if (-not $eventos) {
        Write-Host "Nao encontrei eventos para guardar." -ForegroundColor Yellow
        if (-not $script:TemPrivilegioAdmin) {
            Write-Host "Se acha que existem eventos nesse intervalo, tente com privilegios elevados." -ForegroundColor Yellow
            Pedir-Elevacao
        }
        return
    }

    $script:EventosGuardados = Converter-Eventos -Eventos $eventos
    Write-Host "Foram guardados $($script:EventosGuardados.Count) eventos." -ForegroundColor Green
    Mostrar-LimitesEventos -Eventos $script:EventosGuardados
}

function Obter-EventosParaResumo {
    $ids = $script:EventoIdsMonitorizados -join ', '
    Write-Host "A recolher eventos ($ids) para o resumo." -ForegroundColor Cyan

    $limiteEventos = Obter-TotalEventosDisponiveis
    if ($limiteEventos -le 0) {
        $limiteEventos = 1000
        Write-Host "Nao consegui determinar o tamanho do log. Vou tentar recolher ate $limiteEventos eventos." -ForegroundColor Yellow
    } else {
        Write-Host "Vou tentar recolher ate $limiteEventos eventos disponiveis." -ForegroundColor Cyan
    }

    try {
        $eventos = Get-WinEvent -FilterHashtable @{ LogName = 'Security'; Id = $script:EventoIdsMonitorizados } -MaxEvents $limiteEventos -Oldest -ErrorAction Stop
    } catch {
        $mensagemErro = $_.Exception.Message

        if ($mensagemErro -match 'No events were found') {
            Write-Host "Nao encontrei eventos no log de seguranca." -ForegroundColor Yellow
            if (-not $script:TemPrivilegioAdmin) {
                Pedir-Elevacao
            }
            return @()
        }

        Write-Host "Nao consegui ler o registro de seguranca. possivel falta de permissao ou filtro pesado." -ForegroundColor Red
        Registrar-Erro "Erro no resumo: $mensagemErro"
        if (-not $script:TemPrivilegioAdmin) {
            Pedir-Elevacao
        } else {
            Write-Host "Como ja esta em modo administrador, tente novamente mais tarde." -ForegroundColor Yellow
        }
        return @()
    }

    if (-not $eventos) {
        Write-Host "Nao encontrei eventos para o resumo." -ForegroundColor Yellow
        return @()
    }

    return Converter-Eventos -Eventos $eventos
}

function Obter-DadosProntos {
    if (-not $script:EventosGuardados -or $script:EventosGuardados.Count -eq 0) {
        Write-Host "Nao ha dados. Vou recolher primeiro." -ForegroundColor Yellow
        Recolher-Eventos
    }
    return $script:EventosGuardados
}

function Exportar-ParaTxt {
    $dados = Obter-DadosProntos
    if (-not $dados -or $dados.Count -eq 0) { return }

    $dadosOrdenados = $dados | Sort-Object Momento -Descending | Select-Object EventoId, Tipo, LogonType, DescricaoLogon, MomentoIso, Utilizador, Origem, Maquina
    $texto = $dadosOrdenados | Format-Table -AutoSize | Out-String
    $resumoUsuarios = Obter-ResumoPorUtilizador -Dados $dados
    if ($resumoUsuarios.Count -gt 0) {
        $texto += "`nResumo por utilizador:`n"
        $texto += ($resumoUsuarios | Format-Table Utilizador, Total, Logins, Logouts, MaisAntigo, MaisRecente -AutoSize | Out-String)
    }
    $resumoEventos = Obter-ResumoPorEvento -Dados $dados
    if ($resumoEventos.Count -gt 0) {
        $texto += "`nResumo por evento (ID):`n"
        $texto += ($resumoEventos | Format-Table EventoId, Descricao, Total -AutoSize | Out-String)
    }
    try {
        $texto | Out-File -FilePath $script:ArquivoTextoCompleto -Encoding UTF8
        Write-Host "Exportado para TXT." -ForegroundColor Green
    } catch {
        Write-Host "Falha ao exportar TXT." -ForegroundColor Red
        Registrar-Erro "Erro TXT: $($_.Exception.Message)"
    }
}

function Exportar-ParaCsv {
    $dados = Obter-DadosProntos
    if (-not $dados -or $dados.Count -eq 0) { return }

    try {
        $dadosOrdenadosCsv = $dados | Sort-Object Momento -Descending | Select-Object EventoId, Tipo, LogonType, DescricaoLogon, MomentoIso, Utilizador, Origem, Maquina
        $dadosOrdenadosCsv | Export-Csv -Path $script:ArquivoCsvCompleto -NoTypeInformation -Encoding UTF8

        $resumoUsuarios = Obter-ResumoPorUtilizador -Dados $dados
        if ($resumoUsuarios.Count -gt 0) {
            "" | Out-File -FilePath $script:ArquivoCsvCompleto -Encoding UTF8 -Append
            "# Resumo por utilizador" | Out-File -FilePath $script:ArquivoCsvCompleto -Encoding UTF8 -Append
            $resumoUsuarios |
                Select-Object Utilizador, Total, Logins, Logouts, MaisAntigo, MaisRecente |
                ConvertTo-Csv -NoTypeInformation |
                Out-File -FilePath $script:ArquivoCsvCompleto -Encoding UTF8 -Append
        }
        $resumoEventos = Obter-ResumoPorEvento -Dados $dados
        if ($resumoEventos.Count -gt 0) {
            "" | Out-File -FilePath $script:ArquivoCsvCompleto -Encoding UTF8 -Append
            "# Resumo por evento" | Out-File -FilePath $script:ArquivoCsvCompleto -Encoding UTF8 -Append
            $resumoEventos | ConvertTo-Csv -NoTypeInformation | Out-File -FilePath $script:ArquivoCsvCompleto -Encoding UTF8 -Append
        }
        Write-Host "Exportado para CSV." -ForegroundColor Green
    } catch {
        Write-Host "Falha ao exportar CSV." -ForegroundColor Red
        Registrar-Erro "Erro CSV: $($_.Exception.Message)"
    }
}

function Exportar-ParaHtml {
    $dados = Obter-DadosProntos
    if (-not $dados -or $dados.Count -eq 0) { return }

    try {
        $dadosOrdenados = $dados | Sort-Object Momento -Descending | Select-Object EventoId, Tipo, LogonType, DescricaoLogon, MomentoIso, Utilizador, Origem, Maquina
        $inicioIso = $script:DataInicio.ToString("yyyy-MM-ddTHH:mm:ssK")
        $fimIso = $script:DataFim.ToString("yyyy-MM-ddTHH:mm:ssK")
        $idsMonitorizados = ($script:EventoIdsMonitorizados -join ', ')
        $cabecalho = "<h1>Eventos de conta entre datas</h1><p>Intervalo: $inicioIso ate $fimIso</p><p>IDs monitorizados: $idsMonitorizados (log Security)</p>"
        $resumoUsuarios = Obter-ResumoPorUtilizador -Dados $dados
        $resumoEventos = Obter-ResumoPorEvento -Dados $dados
        $resumoHtml = ""
        if ($resumoUsuarios.Count -gt 0) {
            $resumoHtml = "<div class='summary'><h2>Resumo por utilizador</h2>" + (
                $resumoUsuarios | ConvertTo-Html -Fragment -Property Utilizador, Total, Logins, Logouts, MaisAntigo, MaisRecente
            ) + "</div>"
        }
        if ($resumoEventos.Count -gt 0) {
            $resumoHtml += "<div class='summary'><h2>Resumo por evento</h2>" + (
                $resumoEventos | ConvertTo-Html -Fragment -Property EventoId, Descricao, Total
            ) + "</div>"
        }

        $estilosHtml = @"
<style>
body { font-family: 'Consolas','Courier New',monospace; background-color:#0d1b2a; color:#e0f2ff; margin:20px; }
h1, h2 { color:#ffc857; }
p { color:#f4faff; }
table { border-collapse: collapse; width: 100%; margin-top:15px; }
th { background-color:#1b263b; color:#ffc857; padding:8px; text-transform:uppercase; letter-spacing:1px; }
td { border:1px solid #415a77; padding:6px; }
tr:nth-child(even) { background-color:#14213d; }
tr:nth-child(odd) { background-color:#0d1b2a; }
.summary table { margin-top:10px; }
.summary th { background-color:#233554; }
</style>
"@
        $dadosOrdenados | ConvertTo-Html -Property EventoId, Tipo, LogonType, DescricaoLogon, MomentoIso, Utilizador, Origem, Maquina -Title "Relatorio" -PreContent $cabecalho -PostContent $resumoHtml -Head $estilosHtml | Out-File -FilePath $script:ArquivoHtmlCompleto -Encoding UTF8
        Write-Host "Exportado para HTML." -ForegroundColor Green
    } catch {
        Write-Host "Falha ao exportar HTML." -ForegroundColor Red
        Registrar-Erro "Erro HTML: $($_.Exception.Message)"
    }
}

function Mostrar-Resumo {
    $dados = $script:EventosGuardados
    if (-not $dados -or $dados.Count -eq 0) {
        Write-Host "Resumo rapido vai recolher todos os eventos disponiveis." -ForegroundColor Cyan
        $dados = Obter-EventosParaResumo
        if (-not $dados -or $dados.Count -eq 0) {
            Write-Host "Nao consegui obter eventos para o resumo." -ForegroundColor Yellow
            return
        }
    }

    $sucessos = ($dados | Where-Object { $_.EventoId -eq 4624 }).Count
    $falhas = ($dados | Where-Object { $_.EventoId -eq 4625 }).Count
    $logoffSistema = ($dados | Where-Object { $_.EventoId -eq 4634 }).Count
    $logoffManual = ($dados | Where-Object { $_.EventoId -eq 4647 }).Count
    $runAs = ($dados | Where-Object { $_.EventoId -eq 4648 }).Count
    $privilegios = ($dados | Where-Object { $_.EventoId -eq 4672 }).Count
    $contasCriadas = ($dados | Where-Object { $_.EventoId -eq 4720 }).Count

    Write-Host "Total de eventos no intervalo: $($dados.Count)" -ForegroundColor Cyan
    Write-Host "- Logins bem sucedidos (4624): $sucessos" -ForegroundColor Green
    Write-Host "- Logins falhados (4625): $falhas" -ForegroundColor Red
    Write-Host "- Logoff automatico (4634): $logoffSistema" -ForegroundColor Magenta
    Write-Host "- Logoff manual (4647): $logoffManual"
    Write-Host "- Credenciais explicitas (4648): $runAs"
    Write-Host "- Login com privilegios (4672): $privilegios"
    Write-Host "- Contas criadas (4720): $contasCriadas" -ForegroundColor Yellow
    $resumoUsuarios = Obter-ResumoPorUtilizador -Dados $dados
    if ($resumoUsuarios.Count -gt 0) {
        Write-Host "Resumo por utilizador:" -ForegroundColor Cyan
        $resumoUsuarios | Format-Table Utilizador, Total, Logins, Logouts, MaisAntigo, MaisRecente -AutoSize
    }
    $resumoEventos = Obter-ResumoPorEvento -Dados $dados
    if ($resumoEventos.Count -gt 0) {
        Write-Host "Resumo por evento (ID):" -ForegroundColor Cyan
        $resumoEventos | Format-Table EventoId, Descricao, Total -AutoSize
    }
    Mostrar-LimitesEventos -Eventos $dados
}

function Mostrar-Menu {
    Write-Host "" # linha em branco
    Write-Host "===== Menu =====" -ForegroundColor Cyan
    Write-Host "(A pesquisar LogName 'Security' com IDs: $($script:EventoIdsMonitorizados -join ', '))" -ForegroundColor Magenta
    Write-Host "1 - Mostrar resumo" -ForegroundColor White
    Write-Host "2 - Definir datas" -ForegroundColor Green
    Write-Host "3 - Recolher eventos" -ForegroundColor DarkGreen
    Write-Host "4 - Exportar TXT" -ForegroundColor Yellow
    Write-Host "5 - Exportar CSV" -ForegroundColor DarkCyan
    Write-Host "6 - Exportar HTML" -ForegroundColor Cyan
    Write-Host "q - Sair" -ForegroundColor Red
}

"" | Out-File -FilePath $script:ArquivoTextoCompleto -Encoding UTF8 -Force

$opcao = ""
do {
    Mostrar-Menu
    $opcao = Read-Host "Escolha uma opcao"

    switch ($opcao.ToLower()) {
        '1' { Mostrar-Resumo }
        '2' { Definir-Datas }
        '3' { Recolher-Eventos }
        '4' { Exportar-ParaTxt }
        '5' { Exportar-ParaCsv }
        '6' { Exportar-ParaHtml }
        'q' { Write-Host "A sair. Obrigado!" -ForegroundColor Green }
        default { Write-Host "Opcao invalida." -ForegroundColor Yellow }
    }
} while ($opcao.ToLower() -ne 'q')
