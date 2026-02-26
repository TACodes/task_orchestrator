defmodule TaskOrchestrator do
  @moduledoc """
  A JSON API service that accepts task definitions with dependency
  relationships, sorts them in topological order, and generates
  an executable bash script.

  ## Core Modules

    - `TaskOrchestrator.TopologicalSort` - DAG-based dependency resolution
    - `TaskOrchestrator.TaskManager` - validation, orchestration, and script generation
  """
end
