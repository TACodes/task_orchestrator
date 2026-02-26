defmodule TaskOrchestrator.TopologicalSort do
  @moduledoc """
  Performs topological sorting on a directed acyclic graph (DAG)
  represented as an adjacency map.

  Used to determine the correct execution order for tasks with
  dependencies. Returns an error if a cycle is detected.
  """

  @typedoc "A map of node names to their list of dependency names."
  @type adjacency_map :: %{String.t() => [String.t()]}

  @doc """
  Sorts the tasks in topological order based on their dependencies.

  ## Parameters

    - `adjacency_map` - A map where keys are task names and values are
      lists of task names that the key depends on.

  ## Returns

    - `{:ok, sorted_tasks}` if the graph is a valid DAG.
    - `{:error, reason}` if a cycle is detected.

  ## Examples

      iex> adjacency_map = %{
      ...>   "task1" => ["task2", "task3"],
      ...>   "task2" => ["task4"],
      ...>   "task3" => [],
      ...>   "task4" => []
      ...> }
      iex> TaskOrchestrator.TopologicalSort.sort(adjacency_map)
      {:ok, ["task4", "task2", "task3", "task1"]}

  """
  @spec sort(adjacency_map()) :: {:ok, [String.t()]} | {:error, String.t()}
  def sort(adjacency_map) do
    adjacency_map
    |> Map.keys()
    |> Enum.reduce_while({[], %{}}, fn node, {order, visited} ->
      case visit(node, adjacency_map, visited, order) do
        {:ok, acc} -> {:cont, acc}
        {:error, _} = error -> {:halt, error}
      end
    end)
    |> case do
      {:error, _} = error -> error
      {order, _visited} -> {:ok, Enum.reverse(order)}
    end
  end

  defp visit(node, adjacency_map, visited, order) do
    case Map.get(visited, node, :unvisited) do
      :visited ->
        {:ok, {order, visited}}

      :visiting ->
        {:error, "Cycle detected involving task #{node}"}

      :unvisited ->
        visited = Map.put(visited, node, :visiting)
        deps = Map.get(adjacency_map, node, [])

        case visit_all(deps, adjacency_map, visited, order) do
          {:ok, {order, visited}} ->
            {:ok, {[node | order], Map.put(visited, node, :visited)}}

          error ->
            error
        end
    end
  end

  defp visit_all([], _adjacency_map, visited, order), do: {:ok, {order, visited}}

  defp visit_all([dep | rest], adjacency_map, visited, order) do
    case visit(dep, adjacency_map, visited, order) do
      {:ok, {order, visited}} -> visit_all(rest, adjacency_map, visited, order)
      error -> error
    end
  end
end
