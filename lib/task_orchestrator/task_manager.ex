defmodule TaskOrchestrator.TaskManager do
  @moduledoc """
  Orchestrates the processing of task definitions: validates input,
  resolves dependency order via topological sorting, and generates
  an executable bash script from the ordered tasks.
  """

  @type task :: %{String.t() => term()}

  @doc """
  Processes a list of task definitions by validating them, sorting
  them in dependency order, and generating a bash script.

  Each task must be a map with:

    - `"name"` (string, required) - unique task identifier
    - `"command"` (string, required) - the shell command to execute
    - `"requires"` (list of strings, optional) - names of tasks this depends on

  Returns `{:ok, sorted_tasks, bash_script}` on success or
  `{:error, reason}` if validation fails or a cycle is detected.
  """
  @spec process_tasks(term()) :: {:ok, [task()], String.t()} | {:error, String.t()}
  def process_tasks(tasks) do
    with :ok <- validate_tasks(tasks),
         {:ok, sorted_tasks} <- sort_tasks(tasks) do
      bash_script = generate_bash_script(sorted_tasks)
      {:ok, sorted_tasks, bash_script}
    end
  end

  @doc """
  Generates a bash script string from an ordered list of tasks.

  Each task's `"command"` is included in execution order, preceded
  by a shebang line.
  """
  @spec generate_bash_script([task()]) :: String.t()
  def generate_bash_script(tasks) do
    script_body =
      tasks
      |> Enum.map_join("\n", fn task -> "# #{task["name"]}\n#{task["command"]}" end)

    "#!/usr/bin/env bash\nset -e\n" <> script_body <> "\n"
  end

  # --- Validation ---

  defp validate_tasks(tasks) when is_list(tasks) do
    with :ok <- validate_each_task(tasks),
         :ok <- validate_unique_names(tasks),
         :ok <- validate_dependencies_exist(tasks) do
      :ok
    end
  end

  defp validate_tasks(_), do: {:error, "Tasks must be a list"}

  defp validate_each_task([]), do: :ok

  defp validate_each_task([task | rest]) do
    with :ok <- validate_task(task) do
      validate_each_task(rest)
    end
  end

  defp validate_task(%{"name" => "", "command" => _}) do
    {:error, "Task \"name\" must not be empty"}
  end

  defp validate_task(%{"name" => _, "command" => ""}) do
    {:error, "Task \"command\" must not be empty"}
  end

  defp validate_task(%{"name" => name, "command" => command} = task)
       when is_binary(name) and is_binary(command) do
    case Map.get(task, "requires") do
      nil ->
        :ok

      requires when is_list(requires) ->
        if Enum.all?(requires, &is_binary/1) do
          :ok
        else
          {:error, "Task \"#{name}\": all entries in \"requires\" must be strings"}
        end

      _ ->
        {:error, "Task \"#{name}\": \"requires\" must be a list of strings"}
    end
  end

  defp validate_task(%{"name" => name}) when is_binary(name) do
    {:error, "Task \"#{name}\" is missing required field \"command\""}
  end

  defp validate_task(%{"command" => _}) do
    {:error, "Each task must have a \"name\" field"}
  end

  defp validate_task(_) do
    {:error, "Each task must be an object with \"name\" and \"command\" fields"}
  end

  defp validate_unique_names(tasks) do
    names = Enum.map(tasks, & &1["name"])
    unique_names = Enum.uniq(names)

    if length(names) == length(unique_names) do
      :ok
    else
      duplicates = names -- unique_names
      {:error, "Duplicate task names: #{Enum.join(Enum.uniq(duplicates), ", ")}"}
    end
  end

  defp validate_dependencies_exist(tasks) do
    known_names = MapSet.new(tasks, & &1["name"])

    tasks
    |> Enum.flat_map(fn task -> Map.get(task, "requires", []) end)
    |> Enum.find(fn dep -> not MapSet.member?(known_names, dep) end)
    |> case do
      nil -> :ok
      missing -> {:error, "Task \"#{missing}\" referenced as a dependency but is not defined"}
    end
  end

  # --- Sorting ---

  defp sort_tasks(tasks) do
    {task_map, adjacency_map} =
      Enum.reduce(tasks, {%{}, %{}}, fn task, {tm, am} ->
        name = task["name"]
        {Map.put(tm, name, task), Map.put(am, name, task["requires"] || [])}
      end)

    case TaskOrchestrator.TopologicalSort.sort(adjacency_map) do
      {:ok, ordered_names} ->
        sorted_tasks = Enum.map(ordered_names, &task_map[&1])
        {:ok, sorted_tasks}

      {:error, _cycle} ->
        {:error, "Circular dependency detected"}
    end
  end
end
