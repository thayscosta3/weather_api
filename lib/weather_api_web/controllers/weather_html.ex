defmodule WeatherApiWeb.WeatherHTML do
  use WeatherApiWeb, :html

  def index(assigns) do
    ~H"""
    <!DOCTYPE html>
    <html lang="pt-br">
      <head>
        <meta charset="utf-8" />
        <title>Previsão do tempo</title>
      </head>
      <body>
        <h1>Temperatura máxima média (próximos 6 dias)</h1>
        <ul>
          <li :for={city <- @forecast}>{city.city}: {status(city)}</li>
        </ul>
      </body>
    </html>
    """
  end

  defp status(%{average_max_temperature: average}), do: "#{average}°C"
  defp status(%{error: error}), do: "erro (#{error})"
end
