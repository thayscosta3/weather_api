defmodule WeatherApiWeb.WeatherJSON do
  @doc """
  Renders the average maximum temperature forecast for each city.
  """
  def index(%{forecast: forecast}) do
    %{data: Enum.map(forecast, &city_json/1)}
  end

  defp city_json(%{city: city, average_max_temperature: average}) do
    %{city: city, average_max_temperature_celsius: average}
  end

  defp city_json(%{city: city, error: error}) do
    %{city: city, error: error}
  end
end
