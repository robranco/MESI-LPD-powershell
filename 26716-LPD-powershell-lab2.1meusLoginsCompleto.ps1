<# MESI 2025/2026 LPD [ PowerShell ]
Aluno: 26716 
#>

[CmdletBinding()]
param(
    [string]$ArquivoTexto = "26716-LPD-powershell-lab2.1-meusLoginsCompleto.txt",
    [string]$ArquivoCsv = "26716-LPD-powershell-lab2.1-meusLoginsCompleto.csv",
    [string]$ArquivoHtml = "26716-LPD-powershell-lab2.1-meusLoginsCompleto.html",
    [string]$ArquivoErros = "error.log"
)

# Script simples para coletar eventos de login e logout e exportar para varios formatos.
# Execute o PowerShell como administrador para acessar o registro de segurança.

$script:CaminhoScript = (Resolve-Path -Path $MyInvocation.MyCommand.Path).Path
$script:PastaBase = Split-Path -Parent $script:CaminhoScript
if (-not $script:PastaBase) {
    $script:PastaBase = (Get-Location).Path
}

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

$identidadeAtual = [System.Security.Principal.WindowsIdentity]::GetCurrent()
$principalAtual = New-Object System.Security.Principal.WindowsPrincipal($identidadeAtual)
$nomeUsuario = $identidadeAtual.Name
$temPrivilegioAdmin = $principalAtual.IsInRole([System.Security.Principal.WindowsBuiltInRole]::Administrator)
$script:TemPrivilegioAdmin = $temPrivilegioAdmin

if ($temPrivilegioAdmin) {
    Write-Host "Usuario atual: $nomeUsuario (com privilegios de administrador)" -ForegroundColor Green
} else {
    Write-Host "Usuario atual: $nomeUsuario (sem privilegios de administrador)" -ForegroundColor Yellow
}

Write-Host "Bem-vindo! Este script coleta logins e logouts do Windows." -ForegroundColor Cyan
Write-Host "Dica: execute o PowerShell como administrador para evitar erros de permissao." -ForegroundColor Yellow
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
    8  = "Logon de rede com credenciais em claro"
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
        Write-Host "Falha ao gravar no log de erros." -ForegroundColor Red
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
            $logins = ($grupo.Group | Where-Object { $_.Tipo -eq 'Login bem sucedido' }).Count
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
        Write-Host "Nao consegui descobrir quantos eventos estao guardados no log de seguranca." -ForegroundColor Yellow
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
            Write-Host "Nova janela em modo administrador solicitada via UAC. Reexecute o script nela." -ForegroundColor Cyan
        } catch {
            Write-Host "Nao consegui pedir elevacao automaticamente. Execute o PowerShell como administrador." -ForegroundColor Yellow
            Registrar-Erro "Falha ao solicitar elevacao: $($_.Exception.Message)"
        }
    } else {
        Write-Host "Execute o PowerShell como administrador e rode o script novamente." -ForegroundColor Yellow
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

function Obter-EventosLoginLogout {
    $limiteEventos = Obter-TotalEventosDisponiveis
    if ($limiteEventos -le 0) {
        $limiteEventos = 1000
        Write-Host "Nao consegui determinar o tamanho do log. Vou tentar recolher $limiteEventos eventos." -ForegroundColor Yellow
    } else {
        $idsMonitorizados = ($script:EventoIdsMonitorizados -join ', ')
        Write-Host "Vou tentar recolher ate $limiteEventos eventos (IDs: $idsMonitorizados)." -ForegroundColor Cyan
    }

    try {
        $eventos = Get-WinEvent -FilterHashtable @{ LogName = 'Security'; Id = $script:EventoIdsMonitorizados } -MaxEvents $limiteEventos -Oldest -ErrorAction Stop
    } catch {
        $mensagemErro = $_.Exception.Message

        if ($mensagemErro -match 'No events were found') {
            Write-Host "Nao encontrei eventos com os IDs configurados ($($script:EventoIdsMonitorizados -join ', '))." -ForegroundColor Yellow
            if (-not $script:TemPrivilegioAdmin) {
                Write-Host "Pode ser falta de permissao. Vou sugerir elevacao." -ForegroundColor Yellow
                Pedir-Elevacao
            } else {
                Write-Host "Gere um novo evento de login/logoff e tente outra vez." -ForegroundColor Yellow
            }
            return @()
        }

        Write-Host "Nao foi possivel ler o registro de seguranca. Parece falta de permissao." -ForegroundColor Red
        Registrar-Erro "Erro ao obter eventos: $mensagemErro"
        Pedir-Elevacao
        return @()
    }

    if (-not $eventos) {
        Write-Host "Nao encontrei eventos. Verifique as permissoes ou se o registro foi limpo." -ForegroundColor Yellow
        if (-not $script:TemPrivilegioAdmin) {
            Write-Host "Se acredita que existem eventos, tente novamente com privilegios elevados." -ForegroundColor Yellow
            Pedir-Elevacao
        }
        return @()
    }

    return Converter-Eventos -Eventos $eventos
}

function Atualizar-Eventos {
    $script:EventosGuardados = Obter-EventosLoginLogout
    if ($script:EventosGuardados.Count -gt 0) {
        Write-Host "Foram guardados $($script:EventosGuardados.Count) eventos." -ForegroundColor Green
        Mostrar-LimitesEventos -Eventos $script:EventosGuardados
    }
}

function Obter-DadosProntos {
    if (-not $script:EventosGuardados -or $script:EventosGuardados.Count -eq 0) {
        Write-Host "Ainda nao ha eventos carregados. Vou recolher agora." -ForegroundColor Yellow
        Atualizar-Eventos
    }
    return $script:EventosGuardados
}

function Exportar-ParaTexto {
    $dados = Obter-DadosProntos
    if (-not $dados -or $dados.Count -eq 0) {
        Write-Host "Sem dados para exportar." -ForegroundColor Yellow
        return
    }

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
        Write-Host "Exportacao para texto concluida." -ForegroundColor Green
    } catch {
        Write-Host "Falha ao exportar para texto." -ForegroundColor Red
        Registrar-Erro "Erro ao exportar para texto: $($_.Exception.Message)"
    }
}

function Exportar-ParaCsv {
    $dados = Obter-DadosProntos
    if (-not $dados -or $dados.Count -eq 0) {
        Write-Host "Sem dados para exportar." -ForegroundColor Yellow
        return
    }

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
        Write-Host "Exportacao para CSV concluida." -ForegroundColor Green
    } catch {
        Write-Host "Falha ao exportar para CSV." -ForegroundColor Red
        Registrar-Erro "Erro ao exportar para CSV: $($_.Exception.Message)"
    }
}

function Exportar-ParaHtml {
    $dados = Obter-DadosProntos
    if (-not $dados -or $dados.Count -eq 0) {
        Write-Host "Sem dados para exportar." -ForegroundColor Yellow
        return
    }

    try {
        $dadosOrdenados = $dados | Sort-Object Momento -Descending | Select-Object EventoId, Tipo, LogonType, DescricaoLogon, MomentoIso, Utilizador, Origem, Maquina
        $agoraIso = (Get-Date).ToString("yyyy-MM-ddTHH:mm:ssK")
        $idsMonitorizados = ($script:EventoIdsMonitorizados -join ', ')
        $cabecalho = "<h1>Relatorio de eventos de conta</h1><p>Gerado em $agoraIso</p><p>IDs monitorizados: $idsMonitorizados (Log Security)</p>"
        $resumoUsuarios = Obter-ResumoPorUtilizador -Dados $dados
        $resumoEventos = Obter-ResumoPorEvento -Dados $dados
        $blocosResumo = @()
        if ($resumoUsuarios.Count -gt 0) {
            $blocosResumo += "<div class='summary'><h2>Resumo por utilizador</h2>" + (
                $resumoUsuarios | ConvertTo-Html -Fragment -Property Utilizador, Total, Logins, Logouts, MaisAntigo, MaisRecente
            ) + "</div>"
        }
        if ($resumoEventos.Count -gt 0) {
            $blocosResumo += "<div class='summary'><h2>Resumo por evento</h2>" + (
                $resumoEventos | ConvertTo-Html -Fragment -Property EventoId, Descricao, Total
            ) + "</div>"
        }
        $resumoHtml = [string]::Join('', $blocosResumo)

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
        $conteudoHtml = $dadosOrdenados | ConvertTo-Html -Property EventoId, Tipo, LogonType, DescricaoLogon, MomentoIso, Utilizador, Origem, Maquina -Title "Relatorio de Logins" -PreContent $cabecalho -PostContent $resumoHtml -Head $estilosHtml
        $conteudoHtml | Out-File -FilePath $script:ArquivoHtmlCompleto -Encoding UTF8
        Write-Host "Exportacao para HTML concluida." -ForegroundColor Green
    } catch {
        Write-Host "Falha ao exportar para HTML." -ForegroundColor Red
        Registrar-Erro "Erro ao exportar para HTML: $($_.Exception.Message)"
    }
}

function Mostrar-Resumo {
    $dados = Obter-DadosProntos
    if (-not $dados -or $dados.Count -eq 0) {
        Write-Host "Sem dados para mostrar." -ForegroundColor Yellow
        return
    }

    $sucessos = ($dados | Where-Object { $_.EventoId -eq 4624 }).Count
    $falhas = ($dados | Where-Object { $_.EventoId -eq 4625 }).Count
    $logoffSistema = ($dados | Where-Object { $_.EventoId -eq 4634 }).Count
    $logoffManual = ($dados | Where-Object { $_.EventoId -eq 4647 }).Count
    $runAs = ($dados | Where-Object { $_.EventoId -eq 4648 }).Count
    $privilegios = ($dados | Where-Object { $_.EventoId -eq 4672 }).Count
    $contasCriadas = ($dados | Where-Object { $_.EventoId -eq 4720 }).Count

    Write-Host "Total de eventos: $($dados.Count)" -ForegroundColor Cyan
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
        $tabelaResumo = $resumoUsuarios | Format-Table Utilizador, Total, Logins, Logouts, MaisAntigo, MaisRecente -AutoSize | Out-String
        Write-Host $tabelaResumo
    }

    $resumoEventos = Obter-ResumoPorEvento -Dados $dados
    if ($resumoEventos.Count -gt 0) {
        Write-Host "Resumo por evento (ID):" -ForegroundColor Cyan
        $tabelaEventos = $resumoEventos | Format-Table EventoId, Descricao, Total -AutoSize | Out-String
        Write-Host $tabelaEventos
    }
}

function Mostrar-Menu {
    Write-Host "" # linha em branco
    Write-Host "===== Menu de Gestao =====" -ForegroundColor Cyan
    Write-Host "(A monitorizar IDs: $($script:EventoIdsMonitorizados -join ', ') no log 'Security')" -ForegroundColor Magenta
    Write-Host "1 - Mostrar resumo rapido" -ForegroundColor White
    Write-Host "2 - Recolher eventos agora" -ForegroundColor Green
    Write-Host "3 - Exportar para TXT" -ForegroundColor Yellow
    Write-Host "4 - Exportar para CSV" -ForegroundColor DarkCyan
    Write-Host "5 - Exportar para HTML" -ForegroundColor Cyan
    Write-Host "q - Sair" -ForegroundColor Red
}

do {
    Mostrar-Menu
    $opcao = Read-Host "Escolha uma opcao"

    switch ($opcao.ToLower()) {
        '1' { Mostrar-Resumo }
        '2' { Atualizar-Eventos }
        '3' { Exportar-ParaTexto }
        '4' { Exportar-ParaCsv }
        '5' { Exportar-ParaHtml }
        'q' {
            Write-Host "A sair do script. Ate breve!" -ForegroundColor Green
            break
        }
        default { Write-Host "Opcao invalida. Tente novamente." -ForegroundColor Yellow }
    }
} while ($opcao.ToLower() -ne 'q')
