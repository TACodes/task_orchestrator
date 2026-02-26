defmodule TaskOrchestratorWeb.Endpoint do
  use Phoenix.Endpoint, otp_app: :task_orchestrator

  plug Plug.Static,
    at: "/",
    from: :task_orchestrator,
    gzip: false,
    only: TaskOrchestratorWeb.static_paths()

  if code_reloading? do
    socket "/phoenix/live_reload/socket", Phoenix.LiveReloader.Socket
    plug Phoenix.LiveReloader
    plug Phoenix.CodeReloader
  end

  plug Plug.RequestId
  plug Plug.Telemetry, event_prefix: [:phoenix, :endpoint]

  plug Plug.Parsers,
    parsers: [:json],
    pass: ["application/json"],
    json_decoder: Phoenix.json_library()

  plug TaskOrchestratorWeb.Router
end
