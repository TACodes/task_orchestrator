defmodule TaskOrchestratorWeb do
  @moduledoc """
  The entrypoint for defining the web interface of the
  TaskOrchestrator JSON API.

  This can be used in your application as:

      use TaskOrchestratorWeb, :controller
      use TaskOrchestratorWeb, :router
  """

  def static_paths, do: ~w(robots.txt)

  def router do
    quote do
      use Phoenix.Router, helpers: false

      import Plug.Conn
      import Phoenix.Controller
    end
  end

  def controller do
    quote do
      use Phoenix.Controller, formats: [:json]

      import Plug.Conn

      unquote(verified_routes())
    end
  end

  def verified_routes do
    quote do
      use Phoenix.VerifiedRoutes,
        endpoint: TaskOrchestratorWeb.Endpoint,
        router: TaskOrchestratorWeb.Router,
        statics: TaskOrchestratorWeb.static_paths()
    end
  end

  @doc """
  When used, dispatch to the appropriate controller/router/etc.
  """
  defmacro __using__(which) when is_atom(which) do
    apply(__MODULE__, which, [])
  end
end
