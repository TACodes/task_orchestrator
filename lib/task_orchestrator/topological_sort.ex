defmodule TaskOrchestrator.TopologicalSort do
  @moduledoc """
  Performs topological sorting on a directed acyclic graph (DAG)
  represented as an adjacency map.

  Used to determine the correct execution order for tasks with
  dependencies. Returns the cycle path if the graph is not a DAG.
  """

  @typedoc "A map of node names to their list of dependency names."
  @type adjacency_map :: %{String.t() => [String.t()]}

  @typedoc "The nodes of a cycle, starting and ending with the same node."
  @type cycle :: [String.t(), ...]

  @doc """
  Sorts the nodes so that every node comes after all of its dependencies.

  Nodes are visited in alphabetical order. Use `sort/2` to choose the order.

  ## Examples

      iex> adjacency_map = %{
      ...>   "task1" => ["task2", "task3"],
      ...>   "task2" => ["task4"],
      ...>   "task3" => [],
      ...>   "task4" => []
      ...> }
      iex> TaskOrchestrator.TopologicalSort.sort(adjacency_map)
      {:ok, ["task4", "task2", "task3", "task1"]}

      iex> TaskOrchestrator.TopologicalSort.sort(%{"a" => ["b"], "b" => ["a"]})
      {:error, {:cycle, ["a", "b", "a"]}}

  """
  @spec sort(adjacency_map()) :: {:ok, [String.t()]} | {:error, {:cycle, cycle()}}
  def sort(adjacency_map) do
    sort(adjacency_map, adjacency_map |> Map.keys() |> Enum.sort())
  end

  @doc """
  Sorts the nodes so that every node comes after all of its dependencies,
  visiting them in `node_order`.

  Nodes that don't depend on each other keep their relative order from
  `node_order`, so the result is deterministic. Dependencies are visited
  in the order they are listed.

  ## Parameters

    - `adjacency_map` - A map where keys are node names and values are
      lists of node names that the key depends on.
    - `node_order` - The order in which to visit the nodes.

  ## Returns

    - `{:ok, sorted_nodes}` if the graph is a valid DAG.
    - `{:error, {:cycle, path}}` if a cycle is found, for example
      `["a", "b", "a"]` when `a` depends on `b` and `b` depends on `a`.

  ## Examples

      iex> adjacency_map = %{"build" => [], "lint" => [], "deploy" => ["build"]}
      iex> TaskOrchestrator.TopologicalSort.sort(adjacency_map, ["deploy", "lint", "build"])
      {:ok, ["build", "deploy", "lint"]}

  """
  @spec sort(adjacency_map(), [String.t()]) :: {:ok, [String.t()]} | {:error, {:cycle, cycle()}}
  def sort(adjacency_map, node_order) do
    case visit_all(node_order, adjacency_map, {[], %{}}, []) do
      {:ok, {order, _states}} -> {:ok, Enum.reverse(order)}
      {:error, _} = error -> error
    end
  end

  # `order` holds finished nodes, newest first. `states` marks each node
  # :visiting (on the current path) or :done. `path` is the current
  # path, newest first, used to report a cycle.
  defp visit(node, adjacency_map, {order, states}, path) do
    case Map.get(states, node) do
      :done ->
        {:ok, {order, states}}

      :visiting ->
        {:error, {:cycle, cycle_path(node, path)}}

      nil ->
        states = Map.put(states, node, :visiting)
        deps = Map.get(adjacency_map, node, [])

        with {:ok, {order, states}} <-
               visit_all(deps, adjacency_map, {order, states}, [node | path]) do
          {:ok, {[node | order], Map.put(states, node, :done)}}
        end
    end
  end

  defp visit_all(nodes, adjacency_map, acc, path) do
    Enum.reduce_while(nodes, {:ok, acc}, fn node, {:ok, acc} ->
      case visit(node, adjacency_map, acc, path) do
        {:ok, acc} -> {:cont, {:ok, acc}}
        {:error, _} = error -> {:halt, error}
      end
    end)
  end

  # `path` is newest first, e.g. ["c", "b", "a"] when we reached "a" again
  # from "c": the cycle is a -> b -> c -> a.
  defp cycle_path(node, path) do
    {inside, _rest} = Enum.split_while(path, &(&1 != node))
    [node | Enum.reverse(inside)] ++ [node]
  end
end
