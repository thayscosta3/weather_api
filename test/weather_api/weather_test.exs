defmodule WeatherApi.WeatherTest do
  use ExUnit.Case, async: true

  alias WeatherApi.Weather

  # Cities are matched by the `latitude` query param the plug stub receives,
  # so each test controls exactly what the (fake) Open-Meteo API returns per
  # city.
  defp stub_by_city(responses) do
    Req.Test.stub(Weather, fn conn ->
      conn = Plug.Conn.fetch_query_params(conn)
      responses.(conn, conn.query_params["latitude"])
    end)
  end

  defp json_daily(conn, temperatures) do
    Req.Test.json(conn, %{"daily" => %{"temperature_2m_max" => temperatures}})
  end

  test "cities/0 returns the three configured cities with coordinates" do
    assert Weather.cities() == [
             %{name: "São Paulo", latitude: -23.55, longitude: -46.63},
             %{name: "Belo Horizonte", latitude: -19.92, longitude: -43.94},
             %{name: "Curitiba", latitude: -25.43, longitude: -49.27}
           ]
  end

  test "averages only the first 6 temperature_2m_max values (today + 5) per city" do
    stub_by_city(fn conn, latitude ->
      case latitude do
        "-23.55" -> json_daily(conn, [28.5, 29.3, 27.9, 30.1, 26.9, 28.3, 999.0])
        "-19.92" -> json_daily(conn, [27.8, 27.8, 27.8, 27.8, 27.8, 27.8])
        "-25.43" -> json_daily(conn, [22.1, 22.1, 22.1, 22.1, 22.1, 22.1])
      end
    end)

    assert Weather.average_max_temperatures() == [
             %{city: "São Paulo", average_max_temperature: 28.5},
             %{city: "Belo Horizonte", average_max_temperature: 27.8},
             %{city: "Curitiba", average_max_temperature: 22.1}
           ]
  end

  test "reports an error for a city whose request fails, without affecting the others" do
    stub_by_city(fn conn, latitude ->
      case latitude do
        "-23.55" -> Plug.Conn.send_resp(conn, 500, "internal error")
        "-19.92" -> json_daily(conn, [27.8, 27.8, 27.8, 27.8, 27.8, 27.8])
        "-25.43" -> json_daily(conn, [22.1, 22.1, 22.1, 22.1, 22.1, 22.1])
      end
    end)

    result = Weather.average_max_temperatures()

    assert %{city: "São Paulo", error: _} = Enum.at(result, 0)
    refute Map.has_key?(Enum.at(result, 0), :average_max_temperature)

    assert %{city: "Belo Horizonte", average_max_temperature: 27.8} = Enum.at(result, 1)
    assert %{city: "Curitiba", average_max_temperature: 22.1} = Enum.at(result, 2)
  end

  test "reports an error for a city when the response body has an unexpected shape" do
    stub_by_city(fn conn, _latitude -> Req.Test.json(conn, %{"unexpected" => "shape"}) end)

    result = Weather.average_max_temperatures()

    assert Enum.all?(result, &match?(%{error: _}, &1))
  end

  test "fetches every city concurrently instead of sequentially" do
    delay_ms = 200

    stub_by_city(fn conn, _latitude ->
      Process.sleep(delay_ms)
      json_daily(conn, [20.0, 20.0, 20.0, 20.0, 20.0, 20.0])
    end)

    {elapsed_us, result} = :timer.tc(&Weather.average_max_temperatures/0)
    elapsed_ms = elapsed_us / 1_000

    assert length(result) == length(Weather.cities())
    assert elapsed_ms < delay_ms * 2
  end

  @tag :integration
  test "against the real Open-Meteo API, returns a numeric average for every city" do
    # Bypasses the Req.Test stub configured for :test to hit the real API.
    result = Weather.average_max_temperatures(finch: WeatherApi.Finch)

    assert length(result) == length(Weather.cities())

    Enum.each(result, fn city ->
      assert is_number(city.average_max_temperature)
    end)
  end
end
