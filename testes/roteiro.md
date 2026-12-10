# Roteiro para demonstrar e estudar o NetAdmin

## 1. Entender a sequência do programa

Comece por `netadmin.sh`. As variáveis INFO, PING_ATIVO, LISTA_ATIVA etc. indicam quais módulos foram selecionados. O `getopts` percorre as opções; `OPTARG` contém o argumento de uma opção; `OPTIND` indica a posição do próximo argumento. O `shift` retira as opções que já foram tratadas.

Exemplo: `./netadmin.sh -p 127.0.0.1 -v` deixa PING_ATIVO igual a 1, DESTINO igual a 127.0.0.1 e DETALHADO igual a 1. A função `executar` chama `testar_destino` com esse argumento.

A substituição `$(comando)` guarda o texto produzido. `$?` informa o retorno do último comando. O `trap` remove a pasta temporária quando o programa termina, inclusive após interrupções.

## 2. Rede (-i)

```sh
./netadmin.sh -i
./netadmin.sh -i -v
```

Explique que `ip -o link show` lista as interfaces com uma linha por interface. A expansão de variáveis extrai as flags e `case` procura a flag UP inteira. Os comandos `ip -o -4 address show dev NOME` e `ip route show` permitem verificar os endereços e a rota padrão. O modo detalhado consulta IPv6, MAC, MTU, kernel e tempo ligado.

Se quiser reproduzir falhas, use uma máquina virtual descartável, no console local, não no servidor real ou por SSH. Com autorização, o roteiro do professor sugere desativar uma interface secundária ou criar uma interface dummy. Não altere a rota padrão ou a interface principal sem registrar a configuração e saber restaurá-la. Os testes simulados já verificam esses estados sem qualquer alteração.

## 3. Conectividade (-p e -P)

```sh
./netadmin.sh -p 127.0.0.1 -v
./netadmin.sh -p nome-inexistente.invalid
./netadmin.sh -P exemplos/destinos.txt
```

O `ping -c 4 -W 2` limita o teste. O código de saída e os campos de estatísticas determinam sucesso, perda parcial, ausência de resposta ou erro de execução. A lista de destinos continua mesmo quando um destino falha.

## 4. Portas (-s e -c)

Em outro terminal, se Python 3 estiver instalado, inicie um servidor HTTP de teste somente no loopback, em uma pasta vazia:

```sh
python3 -m http.server 8081 --bind 127.0.0.1
```

No terminal do NetAdmin:

```sh
./netadmin.sh -s -v
./netadmin.sh -c 8081,9999 -v
./netadmin.sh -c 0,abc,70000
```

A porta 9999 só estará ausente se nenhum serviço da máquina estiver usando-a. Encerre o servidor de teste com Ctrl+C e execute novamente a consulta de 8081. Explique que `ss -tuln` consulta TCP, UDP e sockets em escuta com portas numéricas. A expansão `${local##*:}` pega o texto depois do último dois-pontos, inclusive para IPv6.

## 5. Logs (-l)

```sh
./netadmin.sh -l exemplos/acessos_basico.log -v
```

`read` separa os campos da linha e verifica sua estrutura. O status HTTP é o nono campo no formato do exemplo. `cut` extrai colunas, `sort` organiza, `uniq -c` conta as repetições e `wc -l` conta as linhas. O cálculo de porcentagem usa a quantidade de registros válidos.

Faça uma cópia de teste para adicionar uma linha inválida. Confira que a linha não altera os totais dos registros válidos. Teste também um arquivo vazio e um arquivo inexistente.

## 6. Relatório (-o) e histórico

```sh
mkdir -p relatorios
./netadmin.sh -i -s -l exemplos/acessos_basico.log -o relatorios/auditoria.txt
cat relatorios/auditoria.txt
cat historico.log
```

O `>` cria ou sobrescreve o arquivo temporário; `>>` acrescenta informações ao histórico. A saída de erro é capturada separadamente para o relatório. `tee` grava a saída final. Não publique os resultados reais.

## 7. Depuração

```sh
sh -n netadmin.sh
sh -x netadmin.sh -l exemplos/acessos_basico.log
sh testes/testar.sh
```

`sh -n` verifica a sintaxe e não executa o programa. `sh -x` mostra os comandos e valores das variáveis durante a execução. Os testes comparam os resultados esperados do material de apoio com a saída do programa.
