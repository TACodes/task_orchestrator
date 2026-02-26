defmodule TaskOrchestratorWeb.TaskController do
  use TaskOrchestratorWeb, :controller

  alias TaskOrchestrator.TaskManager

  def process(conn, %{"tasks" => tasks}) do
    case TaskManager.process_tasks(tasks) do
      {:ok, ordered_tasks, bash_script} ->
        json(conn, %{tasks: ordered_tasks, script: bash_script})

      {:error, reason} ->
        conn
        |> put_status(:unprocessable_entity)
        |> json(%{error: reason})
    end
  end

  def process(conn, _params) do
    conn
    |> put_status(:bad_request)
    |> json(%{error: "Missing required \"tasks\" key in request body"})
  end
end
