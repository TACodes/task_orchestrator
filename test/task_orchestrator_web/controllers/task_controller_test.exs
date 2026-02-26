defmodule TaskOrchestratorWeb.TaskControllerTest do
  use TaskOrchestratorWeb.ConnCase, async: true

  describe "POST /api/process" do
    test "returns sorted tasks and script for valid input", %{conn: conn} do
      tasks = [
        %{"name" => "task-1", "command" => "touch /tmp/file1"},
        %{"name" => "task-2", "command" => "cat /tmp/file1", "requires" => ["task-1"]}
      ]

      conn = post(conn, ~p"/api/process", %{"tasks" => tasks})
      response = json_response(conn, 200)

      assert is_list(response["tasks"])
      assert length(response["tasks"]) == 2
      assert String.starts_with?(response["script"], "#!/usr/bin/env bash\n")
    end

    test "returns 422 for circular dependencies", %{conn: conn} do
      tasks = [
        %{"name" => "a", "command" => "echo a", "requires" => ["b"]},
        %{"name" => "b", "command" => "echo b", "requires" => ["a"]}
      ]

      conn = post(conn, ~p"/api/process", %{"tasks" => tasks})
      response = json_response(conn, 422)

      assert response["error"] =~ "Circular dependency"
    end

    test "returns 422 for invalid task format", %{conn: conn} do
      tasks = [%{"invalid" => "data"}]

      conn = post(conn, ~p"/api/process", %{"tasks" => tasks})
      assert json_response(conn, 422)
    end

    test "returns 400 when tasks key is missing", %{conn: conn} do
      conn = post(conn, ~p"/api/process", %{"not_tasks" => []})
      response = json_response(conn, 400)

      assert response["error"] =~ "Missing required"
    end

    test "returns 200 for empty task list", %{conn: conn} do
      conn = post(conn, ~p"/api/process", %{"tasks" => []})
      response = json_response(conn, 200)

      assert response["tasks"] == []
    end
  end
end
