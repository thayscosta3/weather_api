defmodule WeatherApi.Weather do
  @moduledoc """
  Fetches weather forecasts from the Open-Meteo API and calculates the
  average maximum temperature for a set of cities.
  """

  @base_url "https://api.open-meteo.com/v1/forecast"
  @forecast_days 6
  @request_timeout :timer.seconds(10)

  @cities [
    %{name: "São Paulo", latitude: -23.55, longitude: -46.63},
    %{name: "Belo Horizonte", latitude: -19.92, longitude: -43.94},
    %{name: "Curitiba", latitude: -25.43, longitude: -49.27}
  ]

  @doc """
  Returns the configured list of cities with their coordinates.
  """
  def cities, do: @cities

  @doc """
  Fetches the forecast for every city concurrently and returns the average
  max temperature for the next #{@forecast_days} days.

  Returns one map per city, in the same order as `cities/0`, with either
  `:average_max_temperature` or an `:error` reason.

  `req_opts` overrides the configured `Req` options — used in tests to
  bypass the `Req.Test` stub for a single call.
  """
  def average_max_temperatures(req_opts \\ req_options()) do
    @cities
    |> Task.async_stream(&fetch_average_max_temperature(&1, req_opts),
      timeout: @request_timeout,
      on_timeout: :kill_task
    )
    |> Enum.zip(@cities)
    |> Enum.map(fn
      {{:ok, {:ok, average}}, city} ->
        %{city: city.name, average_max_temperature: average}

      {{:ok, {:error, reason}}, city} ->
        %{city: city.name, error: inspect(reason)}

      {{:exit, reason}, city} ->
        %{city: city.name, error: inspect(reason)}
    end)
  end

  defp fetch_average_max_temperature(%{latitude: latitude, longitude: longitude}, req_opts) do
    request_opts =
      Keyword.merge(
        [params: params(latitude, longitude), receive_timeout: @request_timeout],
        req_opts
      )

    with {:ok, %Req.Response{status: 200, body: body}} <- Req.get(@base_url, request_opts),
         {:ok, temperatures} <- extract_temperatures(body) do
      {:ok, average(temperatures)}
    else
      {:ok, %Req.Response{status: status}} -> {:error, {:unexpected_status, status}}
      {:error, reason} -> {:error, reason}
    end
  end

  # Overridable per environment (see config/test.exs), so tests can replace
  # the real HTTP call with a `Req.Test` stub instead of hitting the network.
  defp req_options do
    Application.get_env(:weather_api, :weather_req_options, finch: WeatherApi.Finch)
  end

  defp params(latitude, longitude) do
    [
      latitude: latitude,
      longitude: longitude,
      daily: "temperature_2m_max",
      timezone: "America/Sao_Paulo"
    ]
  end

  defp extract_temperatures(%{"daily" => %{"temperature_2m_max" => temperatures}})
       when is_list(temperatures) and temperatures != [] do
    {:ok, Enum.take(temperatures, @forecast_days)}
  end

  defp extract_temperatures(_body), do: {:error, :invalid_response}

  defp average(temperatures) do
    sum = Enum.sum(temperatures)
    Float.round(sum / length(temperatures), 1)
  end
end
