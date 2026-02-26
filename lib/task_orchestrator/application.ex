defmodule TaskOrchestrator.Application do
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      TaskOrchestratorWeb.Telemetry,
      {DNSCluster, query: Application.get_env(:task_orchestrator, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: TaskOrchestrator.PubSub},
      TaskOrchestratorWeb.Endpoint
    ]

    opts = [strategy: :one_for_one, name: TaskOrchestrator.Supervisor]
    Supervisor.start_link(children, opts)
  end

  @impl true
  def config_change(changed, _new, removed) do
    TaskOrchestratorWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
