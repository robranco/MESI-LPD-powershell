# MESI-LPD-powershell

Repositório com os exercícios do laboratório MESI LPD resolvidos em PowerShell, sempre priorizando clareza, interação em PT-BR e passos simples para estudo.

## Visão Geral dos Scripts

### 26716-LPD-powershell-lab-1.2.ps1
- **Objetivo:** Executar os comandos (a)–(q) solicitados no enunciado, registrando tudo em `executedComLets.log`.
- **Abordagem:** Centraliza o logging via `Write-SaidaLog`, garante que o log final fique em `C:\LPD` e executa cada cmdlet exatamente na ordem pedida, incluindo as medições de tempo e cálculos com `DateTime`.

### 26716-LPD-powershell-lab-1.3.ps1
- **Objetivo:** Criar `LPD-PowerShell_FicheiroDeTexto.txt` de forma interativa.
- **Abordagem:** Explica a ação, pergunta em pt-BR se o usuário quer criar o arquivo e chama `New-Item -Force` apenas quando autorizado.

### 26716-LPD-powershell-lab-1.4.ps1
- **Objetivo:** Garantir a existência da pasta `temp` no diretório atual.
- **Abordagem:** Usa `Test-Path` para evitar recriações desnecessárias e `New-Item -ItemType Directory` para criar a pasta quando ela não existe.

### 26716-LPD-powershell-lab-1.5.ps1
- **Objetivo:** Gerar 11 arquivos vazios sequenciais (`nomeBase0.txt` até `nomeBase10.txt`).
- **Abordagem:** Aceita parâmetro ou pergunta o nome base, detecta arquivos já existentes, lista conflitos, permite escolher entre sobrescrever todos ou confirmar caso a caso e usa `Set-Content ""` para manter os arquivos vazios.

### 26716-LPD-powershell-lab-1.6.ps1
- **Objetivo:** Executar um script dentro da pasta `temp`.
- **Abordagem:** Cria `temp` se necessário, faz `Push-Location` para a pasta, pergunta o `.ps1` a rodar e volta com `Pop-Location`, mantendo o usuário informado do caminho atual.

### 26716-LPD-powershell-lab-1.7.ps1
- **Objetivo:** Renomear `ficheiro5.txt` para `new5.log` quando o arquivo existir.
- **Abordagem:** Usa `Test-Path` antes de chamar `Rename-Item -Force`, informando o usuário caso o arquivo não seja encontrado.

### 26716-LPD-powershell-lab-1.8.ps1
- **Objetivo:** Remover `temp` e todo o conteúdo em um único comando.
- **Abordagem:** Solicita confirmação em PT-BR e, se aprovado, executa `Remove-Item ./temp -Recurse -Force`, tratando o caso em que a pasta não existe.

### 26716-LPD-powershell-lab-1.9.ps1
- **Objetivo:** Reservado para a parte de automação avançada do laboratório (vide `spoolerOnOff.ps1`).
- **Abordagem:** Mantém apenas o cabeçalho para referência; o script real de serviço está no arquivo dedicado abaixo.

### spoolerOnOff.ps1
- **Objetivo:** Alternar o estado do serviço Print Spooler (inicia se estiver parado e vice-versa).
- **Abordagem:** Define funções simples para obter/alternar o serviço, valida privilégios administrativos, tenta relançar o script elevado via UAC quando necessário e mantém a janela aberta com `Read-Host` ao final para que o usuário veja o histórico.

### 26716-LPD-powershell-lab2.1meusLoginsCompleto.ps1
- **Objetivo:** Monitorizar continuamente os eventos de conta (`Security`) para IDs 4624, 4625, 4634, 4647, 4648, 4672 e 4720, mantendo um histórico completo com exportação em TXT/CSV/HTML.
- **Abordagem:** Cria automaticamente uma pasta ISO por execução, recolhe os eventos com metadados (tipo, logon type, descrição, origem, máquina) e inclui resumos enriquecidos por utilizador e por ID. As tabelas de resumo por utilizador agora exibem duas colunas extra (`MaisAntigo`, `MaisRecente`) destacando o primeiro e o último evento daquele utilizador, simplificando auditorias.

### 26716-LPD-powershell-lab2.2-meusLoginsEntreDatas.ps1
- **Objetivo:** Recolher os mesmos eventos de conta, porém limitados a um intervalo de datas definido pelo utilizador, com o mesmo conjunto de exportações.
- **Abordagem:** Valida o intervalo escolhido contra os limites reais do log de segurança, reaproveita os conversores e exportadores do script completo e gera relatórios com os mesmos resumos enriquecidos (incluindo as colunas `MaisAntigo`/`MaisRecente` por utilizador), garantindo consistência entre os dois relatórios.

### 26716-LPD-powershell-lab-1.2-a-9.ps1
- **Objetivo:** Reunir todas as instruções do laboratório 1.2–1.9 em um único fluxo automatizado.
- **Abordagem:** Inclui `-StepByStep` para pausar cada fase, reutiliza helpers (`Executar-Comando`, `Registrar-Resultado`, `Mostrar-Passo`), recria `criarTXTs.ps1` e `spoolerOnOff.ps1` quando necessário, executa a lógica de arquivos/pastas em `C:\LPD`, remove `temp` ao final e direciona o usuário ao log consolidado.

## Como usar
- Execute qualquer script com `pwsh.exe -File .\nomeDoArquivo.ps1`.
- Para o script consolidado, utilize `.\26716-LPD-powershell-lab-1.2-a-9.ps1 -StepByStep` se quiser acompanhar cada etapa com pausas.
- Sempre mantenha o PowerShell em português com codificação UTF-8 para que as mensagens apareçam corretamente.
