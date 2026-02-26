import Config

config :task_orchestrator, TaskOrchestratorWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [json: TaskOrchestratorWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: TaskOrchestrator.PubSub

config :logger, :console,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

config :phoenix, :json_library, Jason

import_config "#{config_env()}.exs"
