# NetAdmin

Projeto final da disciplina de Sistemas Operacionais Abertos do curso de Tecnologia em Sistemas para Internet (TSI) do IFRN  Campus Canguaretama.

O projeto consiste em uma ferramenta desenvolvida em Shell Script para realizar diagnósticos de rede, verificar conexões, consultar portas locais, analisar arquivos de log e gerar relatórios em sistemas Linux.

## Requisitos

- Linux
- Shell Script (sh)
- iproute2
- iputils-ping

Instalação das dependências no Ubuntu/Debian:

```sh
sudo apt install iproute2 iputils-ping
```

## Como executar

```sh
chmod +x netadmin.sh
./netadmin.sh -h
```

## Opções

| Opção | Função                                |
| ----- | ------------------------------------- |
| -i    | Informações do servidor e da rede     |
| -p    | Testar a conectividade com um destino |
| -P    | Testar uma lista de destinos          |
| -s    | Listar portas e serviços locais       |
| -c    | Verificar portas específicas          |
| -l    | Analisar um arquivo de log            |
| -o    | Salvar um relatório                   |
| -v    | Modo detalhado                        |
| -h    | Ajuda                                 |

## Exemplos

```sh
./netadmin.sh -i
./netadmin.sh -p 127.0.0.1
./netadmin.sh -P exemplos/destinos.txt
./netadmin.sh -s
./netadmin.sh -c 22,80,443
./netadmin.sh -l exemplos/acessos_basico.log
./netadmin.sh -i -s -v -o auditoria.txt
```

## Organização do projeto

- `netadmin.sh`: arquivo principal.
- `modulos/`: funções de cada módulo.
- `exemplos/`: arquivos utilizados nos testes.
- `testes/`: testes e roteiro de execução.

## Implementação

O programa utiliza os comandos e estruturas estudados durante a disciplina, como getopts, case, if, while, for, funções, pipes e redirecionamentos.

Cada interface desativada, interface sem IPv4 e ausência de rota padrão é contabilizada separadamente no diagnóstico.

Os testes de conectividade enviam quatro pacotes. As portas IPv4 e IPv6 são contabilizadas separadamente, e os registros inválidos dos arquivos de log são descartados da análise.

O histórico das execuções é armazenado no arquivo `historico.log`.

## Testes

```sh
sh -n netadmin.sh
sh -x netadmin.sh -i
sh testes/testar.sh
```

Os testes automatizados utilizam saídas simuladas dos comandos de rede para verificar diferentes situações de sucesso e falha.
