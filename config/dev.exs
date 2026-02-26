import Config

config :task_orchestrator, TaskOrchestratorWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4000],
  check_origin: false,
  code_reloader: true,
  debug_errors: true,
  secret_key_base: "xztbSWkHXMD9YKejI22tahDl7sGiec+u1ZXs4x0gm+G2JMxTnGM2zE8DgFrlDUKq",
  watchers: []

config :task_orchestrator, TaskOrchestratorWeb.Endpoint,
  live_reload: [
    patterns: [
      ~r"lib/task_orchestrator_web/controllers/.*(ex)$"
    ]
  ]

config :logger, :console, format: "[$level] $message\n"

config :phoenix, :stacktrace_depth, 20
config :phoenix, :plug_init_mode, :runtime
