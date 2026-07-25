defmodule WeatherApiWeb.WeatherController do
  use WeatherApiWeb, :controller

  alias WeatherApi.Weather

  def index(conn, _params) do
    render(conn, :index, forecast: Weather.average_max_temperatures())
  end
end
