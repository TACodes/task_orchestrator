defmodule TaskOrchestrator.TaskManagerTest do
  use ExUnit.Case, async: true

  alias TaskOrchestrator.TaskManager

  defp task(name, command, requires \\ nil) do
    base = %{"name" => name, "command" => command}
    if requires, do: Map.put(base, "requires", requires), else: base
  end

  defp names({:ok, tasks, _script}), do: Enum.map(tasks, & &1["name"])

  describe "process_tasks/1 ordering" do
    test "puts dependencies first (README example)" do
      tasks = [
        task("task-1", "touch /tmp/file1"),
        task("task-3", "echo \"Hello World!\" > /tmp/file1", ["task-1"]),
        task("task-2", "cat /tmp/file1", ["task-3"]),
        task("task-4", "rm /tmp/file1", ["task-2", "task-3"])
      ]

      assert names(TaskManager.process_tasks(tasks)) == ["task-1", "task-3", "task-2", "task-4"]
    end

    test "keeps the input order for independent tasks" do
      tasks = for name <- ["zeta", "alpha", "mid"], do: task(name, "echo #{name}")
      assert names(TaskManager.process_tasks(tasks)) == ["zeta", "alpha", "mid"]
    end

    test "returns only name and command" do
      tasks = [
        task("a", "echo a"),
        task("b", "echo b", ["a"]) |> Map.put("extra", "ignored")
      ]

      {:ok, sorted, _script} = TaskManager.process_tasks(tasks)

      assert sorted == [
               %{"name" => "a", "command" => "echo a"},
               %{"name" => "b", "command" => "echo b"}
             ]
    end

    test "accepts \"requires\": null" do
      tasks = [task("a", "echo a"), %{"name" => "b", "command" => "echo b", "requires" => nil}]
      assert names(TaskManager.process_tasks(tasks)) == ["a", "b"]
    end

    test "accepts an empty list" do
      assert {:ok, [], "#!/usr/bin/env bash\nset -e\n"} == TaskManager.process_tasks([])
    end
  end

  describe "process_tasks/1 script" do
    test "has a shebang, set -e, and a comment per command in order" do
      tasks = [task("second", "echo 2", ["first"]), task("first", "echo 1")]
      {:ok, _sorted, script} = TaskManager.process_tasks(tasks)

      assert script == """
             #!/usr/bin/env bash
             set -e
             # first
             echo 1
             # second
             echo 2
             """
    end
  end

  describe "process_tasks/1 errors" do
    test "reports the cycle path" do
      tasks = [task("a", "echo a", ["b"]), task("b", "echo b", ["c"]), task("c", "echo c", ["a"])]

      assert {:error, "Circular dependency detected: a -> b -> c -> a"} ==
               TaskManager.process_tasks(tasks)
    end

    test "reports a task that requires itself" do
      assert {:error, "Circular dependency detected: a -> a"} ==
               TaskManager.process_tasks([task("a", "echo a", ["a"])])
    end

    test "rejects a name with a line break, so it can't inject a command" do
      tasks = [task("ok\nrm -rf ~", "echo hi")]
      assert {:error, message} = TaskManager.process_tasks(tasks)
      assert message =~ "must not contain line breaks"
    end

    test "rejects a non-list" do
      assert {:error, "Tasks must be a list"} == TaskManager.process_tasks(%{"a" => 1})
    end

    test "rejects a task that isn't an object" do
      assert {:error, "Each task must be an object" <> _} = TaskManager.process_tasks(["a"])
    end

    test "rejects a missing name" do
      assert {:error, "Each task must have a \"name\" field"} ==
               TaskManager.process_tasks([%{"command" => "echo"}])
    end

    test "rejects a missing command" do
      assert {:error, "Task \"a\" is missing required field \"command\""} ==
               TaskManager.process_tasks([%{"name" => "a"}])
    end

    test "rejects a name that isn't a string" do
      assert {:error, "Task \"name\" must be a string"} ==
               TaskManager.process_tasks([task(123, "echo")])
    end

    test "rejects a command that isn't a string" do
      assert {:error, "Task \"a\": \"command\" must be a string"} ==
               TaskManager.process_tasks([task("a", ["echo"])])
    end

    test "rejects a blank name or command" do
      assert {:error, "Task \"name\" must not be empty"} ==
               TaskManager.process_tasks([task("  ", "echo")])

      assert {:error, "Task \"a\": \"command\" must not be empty"} ==
               TaskManager.process_tasks([task("a", " ")])
    end

    test "rejects \"requires\" that isn't a list of strings" do
      assert {:error, "Task \"a\": \"requires\" must be a list of strings"} ==
               TaskManager.process_tasks([task("a", "echo", "b")])

      assert {:error, "Task \"a\": all entries in \"requires\" must be strings"} ==
               TaskManager.process_tasks([task("a", "echo", [1])])
    end

    test "rejects duplicate names" do
      tasks = [task("a", "echo 1"), task("a", "echo 2"), task("b", "echo 3")]
      assert {:error, "Duplicate task names: a"} == TaskManager.process_tasks(tasks)
    end

    test "lists each duplicate name once, in input order" do
      tasks = for name <- ["b", "a", "b", "a", "b"], do: task(name, "echo")
      assert {:error, "Duplicate task names: b, a"} == TaskManager.process_tasks(tasks)
    end

    test "rejects a dependency that isn't defined" do
      tasks = [task("a", "echo a", ["missing"])]

      assert {:error, "Task \"a\" requires \"missing\", which is not defined"} ==
               TaskManager.process_tasks(tasks)
    end
  end

  describe "generate_bash_script/1" do
    test "never lets a name break out of its comment" do
      script = TaskManager.generate_bash_script([%{"name" => "x\nrm -rf ~", "command" => "true"}])
      refute script =~ "\nrm -rf ~"
    end
  end
end
