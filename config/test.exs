import Config

config :task_orchestrator, TaskOrchestratorWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "L4n3yp+DyA2oVG7tAVkF5D6QZRfiVNiJCHut6korRibcVl7lvueRXDgz6Xetvs3Y",
  server: false

config :logger, level: :warning

config :phoenix, :plug_init_mode, :runtime
