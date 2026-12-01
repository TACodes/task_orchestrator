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

      assert response["tasks"] == [
               %{"name" => "task-1", "command" => "touch /tmp/file1"},
               %{"name" => "task-2", "command" => "cat /tmp/file1"}
             ]

      assert response["script"] ==
               "#!/usr/bin/env bash\nset -e\n# task-1\ntouch /tmp/file1\n# task-2\ncat /tmp/file1\n"
    end

    test "returns the plain script with ?format=bash", %{conn: conn} do
      tasks = [
        %{"name" => "second", "command" => "echo 2", "requires" => ["first"]},
        %{"name" => "first", "command" => "echo 1"}
      ]

      conn = post(conn, ~p"/api/process?format=bash", %{"tasks" => tasks})

      assert response_content_type(conn, :text) =~ "text/plain"

      assert response(conn, 200) ==
               "#!/usr/bin/env bash\nset -e\n# first\necho 1\n# second\necho 2\n"
    end

    test "returns JSON errors even with ?format=bash", %{conn: conn} do
      tasks = [%{"name" => "a", "command" => "echo a", "requires" => ["a"]}]

      conn = post(conn, ~p"/api/process?format=bash", %{"tasks" => tasks})

      assert json_response(conn, 422) == %{"error" => "Circular dependency detected: a -> a"}
    end

    test "returns 422 for circular dependencies", %{conn: conn} do
      tasks = [
        %{"name" => "a", "command" => "echo a", "requires" => ["b"]},
        %{"name" => "b", "command" => "echo b", "requires" => ["a"]}
      ]

      conn = post(conn, ~p"/api/process", %{"tasks" => tasks})
      response = json_response(conn, 422)

      assert response["error"] == "Circular dependency detected: a -> b -> a"
    end

    test "returns 422 for invalid task format", %{conn: conn} do
      tasks = [%{"invalid" => "data"}]

      conn = post(conn, ~p"/api/process", %{"tasks" => tasks})
      assert json_response(conn, 422)["error"] =~ "must be an object"
    end

    test "returns 422 when tasks isn't a list", %{conn: conn} do
      conn = post(conn, ~p"/api/process", %{"tasks" => "nope"})
      assert json_response(conn, 422) == %{"error" => "Tasks must be a list"}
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
