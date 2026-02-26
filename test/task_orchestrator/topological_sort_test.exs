defmodule TaskOrchestrator.TopologicalSortTest do
  use ExUnit.Case, async: true

  alias TaskOrchestrator.TopologicalSort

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

      assert {:error, "Cycle detected involving task" <> _} = TopologicalSort.sort(adjacency_map)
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
      assert {:error, _reason} = TopologicalSort.sort(adjacency_map)
    end
  end
end
