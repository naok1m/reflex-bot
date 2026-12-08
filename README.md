# MeuBot

Bot para o Discord escrito em **Elixir** com o framework **Nostrum**, desenvolvido para a AV3 da disciplina T300 – Programação Funcional (Unifor).

O bot tem cinco comandos: quatro consomem APIs REST externas e um guarda anotações de cada usuário em um arquivo JSON local.

## Comandos

| Comando | Tipo | O que faz | API(s) utilizada(s) |
|---|---|---|---|
| `!conselho` | Sem parâmetro | Envia um conselho aleatório (em inglês) | [Advice Slip](https://api.adviceslip.com/) |
| `!clima <cidade>` | Um parâmetro | Mostra temperatura, sensação térmica, condição do tempo e umidade da cidade | [wttr.in](https://wttr.in/) |
| `!conv <valor> <moeda_origem> <moeda_destino>` | Dois ou mais parâmetros | Converte um valor entre duas moedas pela cotação atual | [AwesomeAPI – Economia](https://docs.awesomeapi.com.br/api-de-moedas) |
| `!feriado <cidade>` | Combinando duas APIs | Descobre o país da cidade e lista os próximos 3 feriados nacionais dele | [Open-Meteo Geocoding](https://open-meteo.com/en/docs/geocoding-api) → [Nager.Date](https://date.nager.at/) |
| `!lembrar <texto>` / `!lembretes` | Com persistência | Grava uma anotação do usuário / lista as anotações do usuário | Arquivo local `lembretes.json` |

Nenhuma das APIs exige cadastro ou chave de acesso.

### Exemplos

```
!conselho
> 💡 It always seems impossible, until it's done.

!clima fortaleza
> 🌤️ Clima em fortaleza: 28°C (sensação de 31°C), Chuva fraca nas proximidades, umidade de 75%

!conv 100 USD BRL
> 💱 100,00 USD = 568,69 BRL (cotação: 5,6869)

!feriado lisboa
> 📅 Próximos feriados em Portugal (Lisboa):
> • 08/12/2026 – Imaculada Conceição
> • 25/12/2026 – Natal
> • 26/12/2026 – Primeira Oitava

!lembrar Reunião amanhã às 10h
> 📝 Anotado! Vou me lembrar disso!

!lembretes
> 🗒️ Suas anotações:
> 1. Reunião amanhã às 10h
```

Quando um comando é usado sem os parâmetros necessários (por exemplo, `!clima` sozinho ou `!conv 100`), o bot responde com a forma correta de uso.

## Requisitos

- Elixir 1.20 ou superior (com Erlang/OTP compatível)
- Uma aplicação de bot criada no [Discord Developer Portal](https://discord.com/developers/applications)

## Configuração do bot no Discord

1. No Developer Portal, crie uma aplicação e abra a aba **Bot**.
2. Clique em **Reset Token** e copie o token. **Não o coloque em nenhum arquivo do projeto.**
3. Ainda na aba **Bot**, ative o **Message Content Intent** (sem ele o bot não consegue ler o texto das mensagens).
4. Em **OAuth2 → URL Generator**, marque o escopo `bot` e as permissões *Send Messages* e *Read Message History*. Abra a URL gerada para convidar o bot ao seu servidor.

## Configuração do token

O token **não** fica no código nem nos arquivos de configuração. Ele é lido da variável de ambiente `DISCORD_TOKEN` em `config/runtime.exs`, no momento em que a aplicação inicia:

```elixir
config :nostrum,
  token: System.fetch_env!("DISCORD_TOKEN"),
  ...
```

Se a variável não estiver definida, a aplicação se recusa a iniciar e mostra um erro dizendo que `DISCORD_TOKEN` está faltando.

Defina a variável no terminal antes de rodar o bot (vale apenas para aquela janela do terminal):

**Prompt de Comando (cmd):**

```
set DISCORD_TOKEN=seu_token_aqui
```

**PowerShell:**

```powershell
$env:DISCORD_TOKEN = "seu_token_aqui"
```

**Linux / macOS:**

```bash
export DISCORD_TOKEN=seu_token_aqui
```

## Execução

Dentro da pasta do projeto:

```
mix deps.get
iex -S mix
```

> No PowerShell, `iex` é um apelido de outro comando; use `iex.bat -S mix`.

Quando o bot aparecer **online** no servidor, os comandos já podem ser usados. Para encerrar, pressione `Ctrl+C` duas vezes.

## Persistência

As anotações do `!lembrar` ficam no arquivo `lembretes.json`, criado na pasta do projeto na primeira gravação. Cada usuário tem a sua lista, identificada pelo id do Discord:

```json
{
  "123456789012345678": ["Reunião amanhã às 10h", "Comprar pão"]
}
```

O arquivo é lido quando o bot inicia e reescrito a cada nova anotação, então as anotações continuam disponíveis depois que o bot é reiniciado. Esse arquivo contém dados de usuários e não faz parte da entrega (está no `.gitignore`).

## Estrutura do projeto

```
lib/meu_bot/
├── application.ex   # MeuBot.Application – ponto de entrada e árvore de supervisão
├── consumer.ex      # MeuBot.Consumer    – recebe eventos do Discord e despacha comandos via pattern matching
├── commands.ex      # MeuBot.Commands    – implementação de cada comando (uma função pública por comando)
└── store.ex         # MeuBot.Store       – GenServer que guarda as anotações e lê/grava o JSON
config/
└── runtime.exs      # token (via variável de ambiente) e intents do Nostrum
```

### Fluxo de uma mensagem

1. O Discord envia o evento `MESSAGE_CREATE` ao `MeuBot.Consumer`.
2. Mensagens de bots são ignoradas (evita que o bot responda a si mesmo).
3. O texto é quebrado em palavras com `String.split/1` e passado a `despachar/2`, cujas cláusulas fazem pattern matching na lista (por exemplo, `["!clima" | cidade]` ou `["!conv", valor, de, para]`).
4. A cláusula escolhida chama a função correspondente em `MeuBot.Commands`, que devolve o texto da resposta.
5. `responder/2` envia o texto no mesmo canal, ou não faz nada se a mensagem não for um comando.

### Supervisão

`MeuBot.Application` inicia dois processos com a estratégia `:one_for_one`: primeiro o `MeuBot.Store` (para que as anotações já estejam carregadas) e depois o `MeuBot.Consumer`. Se um deles falhar, só ele é reiniciado.

## Dependências

| Biblioteca | Uso |
|---|---|
| [nostrum](https://hex.pm/packages/nostrum) | Integração com o Discord |
| [httpoison](https://hex.pm/packages/httpoison) | Requisições HTTP às APIs |
| [jason](https://hex.pm/packages/jason) | Leitura e escrita de JSON (respostas das APIs e arquivo de anotações) |
