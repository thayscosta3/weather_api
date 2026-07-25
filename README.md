# Weather API

API em Elixir/Phoenix com uma única rota `GET /api/weather` que consulta a [Open-Meteo](https://open-meteo.com/) para São Paulo, Belo Horizonte e Curitiba, e calcula a temperatura máxima média dos próximos 6 dias (hoje + 5) de cada cidade, buscando os dados das três cidades **concorrentemente**. A mesma rota responde em **JSON** (padrão) ou **HTML**, conforme o header `Accept` da requisição.

## Tecnologias

- **Elixir 1.20** / **Erlang/OTP 29** — linguagem e VM (BEAM), escolhida pelo modelo de concorrência leve (processos) usado para paralelizar as
  chamadas HTTP.
- **Phoenix 1.8** (sem Ecto/banco de dados) — framework web usado para roteamento HTTP e para renderizar a resposta em JSON ou HTML, via
  negociação de conteúdo por `Accept`.
- **Bandit** — servidor HTTP usado pelo Phoenix (padrão em projetos novos).
- **Req** + **Finch** — cliente HTTP usado para consumir a API da Open-Meteo.
- **ExUnit** — suíte de testes padrão do Elixir.

## Arquitetura

O projeto segue a estrutura padrão gerada pelo `mix phx.new` ([docs](https://phoenix.hexdocs.pm/directory_structure.html)), com o domínio de negócio separado da camada web:

```md
lib/
├── weather_api/                     # camada de domínio (context)
│   ├── application.ex                # árvore de supervisão (inclui o pool do Finch)
│   └── weather.ex                    # busca concorrente + cálculo da média
└── weather_api_web/                 # camada web (Phoenix)
    ├── controllers/
    │   ├── weather_controller.ex     # GET /api/weather
    │   ├── weather_json.ex           # serialização da resposta em JSON
    │   └── weather_html.ex           # renderização da resposta em HTML (~H embutido)
    ├── router.ex                     # única rota da API
    └── endpoint.ex
```

### Fluxo da requisição

1. `WeatherApiWeb.Router` recebe `GET /api/weather` e chama `WeatherApiWeb.WeatherController.index/2`.
2. O controller delega para `WeatherApi.Weather.average_max_temperatures/0`.
3. Essa função usa `Task.async_stream/3` para disparar uma requisição HTTP por cidade **em paralelo** (uma tarefa/processo por cidade), com timeout de 10s por chamada.
4. Para cada cidade, os 6 primeiros valores de `temperature_2m_max` retornados pela Open-Meteo (hoje + 5 dias) são somados e divididos pela   quantidade de dias, arredondando para 1 casa decimal.
5. O controller chama `render(conn, :index, forecast: ...)`, e o Phoenix escolhe automaticamente `WeatherApiWeb.WeatherJSON` ou `WeatherApiWeb.WeatherHTML` para montar a resposta final, de acordo com o formato negociado pelo pipeline `:api` (`plug :accepts, ["json", "html"]` em `router.ex`).

### Concorrência

As três chamadas à Open-Meteo não são feitas em sequência: cada cidade é processada em uma `Task` própria via `Task.async_stream/3`, então o tempo total de resposta da API é aproximadamente o tempo da chamada mais lenta, não a soma das três. Se alguma cidade falhar (timeout, erro HTTP, resposta inesperada), as demais continuam normalmente e o erro é reportado apenas para aquela cidade.

## Exemplo de resposta

`GET /api/weather` (JSON é o formato padrão, usado quando não há um `Accept: text/html` explícito):

```json
{
  "data": [
    { "city": "São Paulo", "average_max_temperature_celsius": 28.5 },
    { "city": "Belo Horizonte", "average_max_temperature_celsius": 27.8 },
    { "city": "Curitiba", "average_max_temperature_celsius": 22.1 }
  ]
}
```

`GET /api/weather` com `Accept: text/html` (é o que um navegador manda por padrão ao acessar a URL diretamente):

```html
<!DOCTYPE html>
<html lang="pt-br">
  <head>
    <meta charset="utf-8" />
    <title>Previsão do tempo</title>
  </head>
  <body>
    <h1>Temperatura máxima média (próximos 6 dias)</h1>
    <ul>
      <li>São Paulo: 28.5°C</li>
      <li>Belo Horizonte: 27.8°C</li>
      <li>Curitiba: 22.1°C</li>
    </ul>
  </body>
</html>
```

(Os valores variam conforme a previsão do tempo no momento da chamada. Se alguma cidade falhar, ela aparece com `"error"` no JSON ou `"erro (...)"` no HTML, sem afetar as demais.)

## Como executar

Pré-requisitos: Elixir 1.17+ e Erlang/OTP (o projeto foi desenvolvido com Elixir 1.20 / OTP 29 instalados via Homebrew: `brew install elixir`).

> Se você usa `asdf` e tem uma versão de Elixir/Erlang mais antiga como shim padrão, garanta que o binário do Homebrew tenha prioridade no `PATH` antes de rodar os comandos abaixo, por exemplo:
  `export PATH="/opt/homebrew/opt/elixir/bin:/opt/homebrew/opt/erlang/bin:$PATH"`

```bash
cd weather_api
mix setup        # busca as dependências
mix phx.server    # sobe o servidor em http://localhost:4000
```

Em outro terminal:

```bash
curl http://localhost:4000/api/weather                              # JSON
curl -H "Accept: text/html" http://localhost:4000/api/weather       # HTML
```

Ou abra `http://localhost:4000/api/weather` direto no navegador para ver a versão em HTML.

## Testes

```bash
mix test                    # suíte padrão (rápida, sem rede)
mix test --include integration  # inclui o teste que chama a Open-Meteo de verdade
```

Por padrão, os testes **não** dependem da rede: as chamadas à Open-Meteo são substituídas por um stub HTTP (`Req.Test`, incluso no próprio Req), configurado em `config/test.exs`. Isso torna a suíte rápida e determinística e permite testar cenários difíceis de reproduzir com a API real.

- `test/weather_api/weather_test.exs` — testes unitários de `WeatherApi.Weather`:
  - calcula a média corretamente e usa apenas os 6 primeiros valores retornados (ignora o 7º dia, se houver);
  - quando a chamada de uma cidade falha (erro HTTP), reporta o erro só para aquela cidade e mantém as demais funcionando normalmente;
  - reporta erro quando o corpo da resposta vem em um formato inesperado;
  - comprova que as chamadas são **concorrentes**: com um atraso artificial de 200ms por cidade no stub, o tempo total fica bem abaixo do que seria necessário para 3 chamadas sequenciais;
  - um teste marcado com `@tag :integration` chama a API real da Open-Meteo (excluído por padrão via `test/test_helper.exs`, rodado sob demanda com `--include integration`).
- `test/weather_api_web/controllers/weather_controller_test.exs` — testa a rota `GET /api/weather` de ponta a ponta (router → controller → JSON/HTML), usando o mesmo stub:
  - caminho de sucesso e de falha parcial em JSON (formato padrão);
  - caminho de sucesso e de falha parcial em HTML, enviando `Accept: text/html`, cobrindo as duas variações de `WeatherApiWeb.WeatherHTML`.

## Cidades configuradas

| Cidade          | Latitude | Longitude |
|-----------------|---------:|----------:|
| São Paulo       |   -23.55 |   -46.63  |
| Belo Horizonte  |   -19.92 |   -43.94  |
| Curitiba        |   -25.43 |   -49.27  |

Configuradas em `WeatherApi.Weather.cities/0`.
