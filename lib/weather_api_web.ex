defmodule WeatherApiWeb do
  @moduledoc """
  Entrypoint for the web layer (controllers, router, etc).

  Used as `use WeatherApiWeb, :controller` or `use WeatherApiWeb, :html`.
  Definitions below run for every controller/view, so keep them focused on
  imports, uses and aliases — don't define functions here directly.
  """

  def static_paths, do: ~w(assets fonts images favicon.ico robots.txt)

  def router do
    quote do
      use Phoenix.Router, helpers: false

      import Plug.Conn
      import Phoenix.Controller
    end
  end

  def controller do
    quote do
      use Phoenix.Controller, formats: [:json, :html]

      import Plug.Conn

      unquote(verified_routes())
    end
  end

  def html do
    quote do
      use Phoenix.Component

      unquote(verified_routes())
    end
  end

  def verified_routes do
    quote do
      use Phoenix.VerifiedRoutes,
        endpoint: WeatherApiWeb.Endpoint,
        router: WeatherApiWeb.Router,
        statics: WeatherApiWeb.static_paths()
    end
  end

  @doc """
  When used, dispatch to the appropriate controller/live_view/etc.
  """
  defmacro __using__(which) when is_atom(which) do
    apply(__MODULE__, which, [])
  end
end
