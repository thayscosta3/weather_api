defmodule WeatherApiWeb.ConnCase do
  @moduledoc """
  Test case for controller tests that need to build and send connections.
  """

  use ExUnit.CaseTemplate

  using do
    quote do
      @endpoint WeatherApiWeb.Endpoint

      use WeatherApiWeb, :verified_routes

      import Plug.Conn
      import Phoenix.ConnTest
      import WeatherApiWeb.ConnCase
    end
  end

  setup _tags do
    {:ok, conn: Phoenix.ConnTest.build_conn()}
  end
end
