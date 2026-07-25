defmodule WeatherApiWeb.WeatherControllerTest do
  use WeatherApiWeb.ConnCase, async: true

  test "GET /api/weather returns the average max temperature for every city", %{conn: conn} do
    Req.Test.stub(WeatherApi.Weather, fn conn ->
      conn = Plug.Conn.fetch_query_params(conn)

      temperatures =
        case conn.query_params["latitude"] do
          "-23.55" -> [28.5, 29.3, 27.9, 30.1, 26.9, 28.3]
          "-19.92" -> [27.8, 27.8, 27.8, 27.8, 27.8, 27.8]
          "-25.43" -> [22.1, 22.1, 22.1, 22.1, 22.1, 22.1]
        end

      Req.Test.json(conn, %{"daily" => %{"temperature_2m_max" => temperatures}})
    end)

    conn = get(conn, ~p"/api/weather")

    assert json_response(conn, 200) == %{
             "data" => [
               %{"city" => "São Paulo", "average_max_temperature_celsius" => 28.5},
               %{"city" => "Belo Horizonte", "average_max_temperature_celsius" => 27.8},
               %{"city" => "Curitiba", "average_max_temperature_celsius" => 22.1}
             ]
           }
  end

  test "GET /api/weather still reports the other cities when one request fails", %{conn: conn} do
    Req.Test.stub(WeatherApi.Weather, fn conn ->
      conn = Plug.Conn.fetch_query_params(conn)

      case conn.query_params["latitude"] do
        "-23.55" ->
          Plug.Conn.send_resp(conn, 503, "service unavailable")

        "-19.92" ->
          Req.Test.json(conn, %{
            "daily" => %{"temperature_2m_max" => [27.8, 27.8, 27.8, 27.8, 27.8, 27.8]}
          })

        "-25.43" ->
          Req.Test.json(conn, %{
            "daily" => %{"temperature_2m_max" => [22.1, 22.1, 22.1, 22.1, 22.1, 22.1]}
          })
      end
    end)

    conn = get(conn, ~p"/api/weather")

    assert %{"data" => [sao_paulo, belo_horizonte, curitiba]} = json_response(conn, 200)
    assert %{"city" => "São Paulo", "error" => _} = sao_paulo

    assert %{"city" => "Belo Horizonte", "average_max_temperature_celsius" => 27.8} =
             belo_horizonte

    assert %{"city" => "Curitiba", "average_max_temperature_celsius" => 22.1} = curitiba
  end

  test "GET /api/weather renders HTML when the client requests it", %{conn: conn} do
    Req.Test.stub(WeatherApi.Weather, fn conn ->
      conn = Plug.Conn.fetch_query_params(conn)

      temperatures =
        case conn.query_params["latitude"] do
          "-23.55" -> [28.5, 29.3, 27.9, 30.1, 26.9, 28.3]
          "-19.92" -> [27.8, 27.8, 27.8, 27.8, 27.8, 27.8]
          "-25.43" -> [22.1, 22.1, 22.1, 22.1, 22.1, 22.1]
        end

      Req.Test.json(conn, %{"daily" => %{"temperature_2m_max" => temperatures}})
    end)

    conn =
      conn
      |> put_req_header("accept", "text/html")
      |> get(~p"/api/weather")

    assert html_response(conn, 200) =~ "São Paulo: 28.5°C"
  end

  test "GET /api/weather renders an error message in HTML for a failed city", %{conn: conn} do
    Req.Test.stub(WeatherApi.Weather, fn conn ->
      conn = Plug.Conn.fetch_query_params(conn)

      case conn.query_params["latitude"] do
        "-23.55" -> Plug.Conn.send_resp(conn, 503, "service unavailable")
        _ -> Req.Test.json(conn, %{"daily" => %{"temperature_2m_max" => [27.8]}})
      end
    end)

    conn =
      conn
      |> put_req_header("accept", "text/html")
      |> get(~p"/api/weather")

    assert html_response(conn, 200) =~ "São Paulo: erro ("
  end
end
