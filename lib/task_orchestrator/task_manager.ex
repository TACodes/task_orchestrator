defmodule TaskOrchestrator.TaskManager do
  @moduledoc """
  Orchestrates the processing of task definitions: validates input,
  resolves dependency order via topological sorting, and generates
  an executable bash script from the ordered tasks.
  """

  alias TaskOrchestrator.TopologicalSort

  @type task :: %{String.t() => term()}

  # ASCII control characters: line breaks, tabs, NUL, DEL. Checked with a
  # hand-written scan: String.contains?/2 with a list, and regexes, are
  # rebuilt on every call, which made 100k tasks ~25x slower.
  defguardp control_byte?(byte) when byte < 32 or byte == 127

  @doc """
  Processes a list of task definitions by validating them, sorting
  them in dependency order, and generating a bash script.

  Each task must be a map with:

    - `"name"` (string, required) - unique task identifier, a single line
    - `"command"` (string, required) - the shell command to execute
    - `"requires"` (list of strings, optional) - names of tasks this depends on

  Tasks that don't depend on each other keep the order they were given in.
  The returned tasks contain only `"name"` and `"command"`.

  Returns `{:ok, sorted_tasks, bash_script}` on success or
  `{:error, reason}` if validation fails or a cycle is detected.
  """
  @spec process_tasks(term()) :: {:ok, [task()], String.t()} | {:error, String.t()}
  def process_tasks(tasks) do
    with :ok <- validate_tasks(tasks),
         {:ok, sorted_tasks} <- sort_tasks(tasks) do
      {:ok, sorted_tasks, generate_bash_script(sorted_tasks)}
    end
  end

  @doc """
  Generates a bash script string from an ordered list of tasks.

  The script starts with a shebang and `set -e`, so it stops at the first
  failing command. Each command is preceded by a `# name` comment.
  """
  @spec generate_bash_script([task()]) :: String.t()
  def generate_bash_script(tasks) do
    lines = Enum.flat_map(tasks, fn task -> ["# " <> comment(task["name"]), task["command"]] end)

    Enum.join(["#!/usr/bin/env bash", "set -e" | lines], "\n") <> "\n"
  end

  # A name is validated to be a single line, but generate_bash_script/1 is
  # public: never let a line break end the comment and start a command.
  defp comment(name) do
    name = to_string(name)

    if control_char?(name) do
      for <<byte <- name>>, into: "", do: if(control_byte?(byte), do: " ", else: <<byte>>)
    else
      name
    end
  end

  defp control_char?(<<byte, _rest::binary>>) when control_byte?(byte), do: true
  defp control_char?(<<_byte, rest::binary>>), do: control_char?(rest)
  defp control_char?(<<>>), do: false

  # --- Validation ---

  defp validate_tasks(tasks) when is_list(tasks) do
    with :ok <- validate_each_task(tasks),
         :ok <- validate_unique_names(tasks) do
      validate_dependencies_exist(tasks)
    end
  end

  defp validate_tasks(_), do: {:error, "Tasks must be a list"}

  defp validate_each_task(tasks) do
    Enum.find_value(tasks, :ok, fn task ->
      case validate_task(task) do
        :ok -> nil
        error -> error
      end
    end)
  end

  defp validate_task(%{"name" => name, "command" => command} = task) do
    with :ok <- validate_name(name),
         :ok <- validate_command(name, command) do
      validate_requires(name, Map.get(task, "requires"))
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

  defp validate_name(name) when not is_binary(name) do
    {:error, "Task \"name\" must be a string"}
  end

  defp validate_name(name) do
    cond do
      String.trim(name) == "" ->
        {:error, "Task \"name\" must not be empty"}

      control_char?(name) ->
        {:error, "Task name #{inspect(name)} must not contain line breaks or control characters"}

      true ->
        :ok
    end
  end

  defp validate_command(name, command) when not is_binary(command) do
    {:error, "Task \"#{name}\": \"command\" must be a string"}
  end

  defp validate_command(name, command) do
    if String.trim(command) == "" do
      {:error, "Task \"#{name}\": \"command\" must not be empty"}
    else
      :ok
    end
  end

  defp validate_requires(_name, nil), do: :ok

  defp validate_requires(name, requires) when is_list(requires) do
    if Enum.all?(requires, &is_binary/1) do
      :ok
    else
      {:error, "Task \"#{name}\": all entries in \"requires\" must be strings"}
    end
  end

  defp validate_requires(name, _requires) do
    {:error, "Task \"#{name}\": \"requires\" must be a list of strings"}
  end

  defp validate_unique_names(tasks) do
    {_seen, duplicates} =
      Enum.reduce(tasks, {MapSet.new(), []}, fn %{"name" => name}, {seen, duplicates} ->
        if MapSet.member?(seen, name),
          do: {seen, [name | duplicates]},
          else: {MapSet.put(seen, name), duplicates}
      end)

    case duplicates do
      [] ->
        :ok

      _ ->
        {:error,
         "Duplicate task names: #{duplicates |> Enum.reverse() |> Enum.uniq() |> Enum.join(", ")}"}
    end
  end

  defp validate_dependencies_exist(tasks) do
    known_names = MapSet.new(tasks, & &1["name"])

    Enum.find_value(tasks, :ok, fn task ->
      case Enum.find(requires(task), &(not MapSet.member?(known_names, &1))) do
        nil ->
          nil

        missing ->
          {:error, "Task \"#{task["name"]}\" requires \"#{missing}\", which is not defined"}
      end
    end)
  end

  # "requires" may be missing or null.
  defp requires(task), do: Map.get(task, "requires") || []

  # --- Sorting ---

  defp sort_tasks(tasks) do
    names = Enum.map(tasks, & &1["name"])
    adjacency_map = Map.new(tasks, &{&1["name"], requires(&1)})
    output_by_name = Map.new(tasks, &{&1["name"], Map.take(&1, ["name", "command"])})

    case TopologicalSort.sort(adjacency_map, names) do
      {:ok, ordered_names} ->
        {:ok, Enum.map(ordered_names, &Map.fetch!(output_by_name, &1))}

      {:error, {:cycle, path}} ->
        {:error, "Circular dependency detected: " <> Enum.join(path, " -> ")}
    end
  end
end
