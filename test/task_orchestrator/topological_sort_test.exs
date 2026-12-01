defmodule TaskOrchestrator.TopologicalSortTest do
  use ExUnit.Case, async: true

  alias TaskOrchestrator.TopologicalSort

  doctest TaskOrchestrator.TopologicalSort

  describe "sort/1" do
    test "sorts tasks respecting dependencies" do
      adjacency_map = %{
        "task1" => ["task2", "task3"],
        "task2" => ["task4"],
        "task3" => [],
        "task4" => []
      }

      assert {:ok, ["task4", "task2", "task3", "task1"]} == TopologicalSort.sort(adjacency_map)
    end

    test "returns error when cycle is detected" do
      adjacency_map = %{
        "task1" => ["task2", "task3"],
        "task2" => ["task4"],
        "task3" => [],
        "task4" => ["task1"]
      }

      assert {:error, {:cycle, ["task1", "task2", "task4", "task1"]}} =
               TopologicalSort.sort(adjacency_map)
    end

    test "sorts single task with no dependencies" do
      assert {:ok, ["only"]} == TopologicalSort.sort(%{"only" => []})
    end

    test "sorts independent tasks" do
      adjacency_map = %{"a" => [], "b" => [], "c" => []}
      {:ok, result} = TopologicalSort.sort(adjacency_map)
      assert Enum.sort(result) == ["a", "b", "c"]
    end

    test "handles empty map" do
      assert {:ok, []} == TopologicalSort.sort(%{})
    end

    test "handles linear chain of dependencies" do
      adjacency_map = %{
        "a" => ["b"],
        "b" => ["c"],
        "c" => []
      }

      assert {:ok, ["c", "b", "a"]} == TopologicalSort.sort(adjacency_map)
    end

    test "detects self-referencing cycle" do
      adjacency_map = %{"a" => ["a"]}
      assert {:error, {:cycle, ["a", "a"]}} = TopologicalSort.sort(adjacency_map)
    end

    test "reports only the nodes that form the cycle" do
      adjacency_map = %{"start" => ["a"], "a" => ["b"], "b" => ["c"], "c" => ["a"]}
      assert {:error, {:cycle, ["a", "b", "c", "a"]}} = TopologicalSort.sort(adjacency_map)
    end
  end

  describe "sort/2" do
    test "keeps the given order for nodes that don't depend on each other" do
      adjacency_map = %{"c" => [], "a" => [], "b" => []}
      assert {:ok, ["c", "a", "b"]} == TopologicalSort.sort(adjacency_map, ["c", "a", "b"])
    end

    test "moves dependencies before the nodes that need them" do
      adjacency_map = %{"deploy" => ["test", "build"], "test" => ["build"], "build" => []}

      assert {:ok, ["build", "test", "deploy"]} ==
               TopologicalSort.sort(adjacency_map, ["deploy", "test", "build"])
    end

    test "is deterministic for more than 32 nodes" do
      names = for i <- 1..100, do: "task-#{i}"
      adjacency_map = Map.new(names, &{&1, []})
      assert {:ok, ^names} = TopologicalSort.sort(adjacency_map, names)
    end
  end
end
