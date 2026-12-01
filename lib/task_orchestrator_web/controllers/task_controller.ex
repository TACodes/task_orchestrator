defmodule TaskOrchestratorWeb.TaskController do
  use TaskOrchestratorWeb, :controller

  alias TaskOrchestrator.TaskManager

  @doc """
  Sorts the posted tasks and returns them with a bash script.

  By default the response is JSON (`tasks` and `script`). With
  `?format=bash` or `Accept: text/plain` the response is the script
  itself as `text/plain`, ready to pipe into `bash`. Errors are always JSON.
  """
  def process(conn, %{"tasks" => tasks} = params) do
    case TaskManager.process_tasks(tasks) do
      {:ok, ordered_tasks, bash_script} ->
        if params["format"] == "bash" or get_format(conn) == "text" do
          conn
          |> put_resp_content_type("text/plain")
          |> send_resp(200, bash_script)
        else
          json(conn, %{tasks: ordered_tasks, script: bash_script})
        end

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
