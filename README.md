# TaskOrchestrator

A Phoenix JSON API that accepts task definitions with dependency relationships, sorts them in topological order, and generates an executable bash script.

## Requirements

- Elixir ~> 1.14
- Erlang/OTP 25+

## Setup

```bash
mix deps.get
```

## Running

```bash
mix phx.server
```

The API will be available at `http://localhost:4000`.

## API

### `POST /api/process`

Accepts a list of tasks, resolves their dependency order using topological sorting, and returns the sorted tasks along with a generated bash script.

#### Request

Each task requires a `name` and `command`. The optional `requires` field lists task names that must execute first.

```json
{
  "tasks": [
    {
      "name": "task-1",
      "command": "touch /tmp/file1"
    },
    {
      "name": "task-3",
      "command": "echo \"Hello World!\" > /tmp/file1",
      "requires": ["task-1"]
    },
    {
      "name": "task-2",
      "command": "cat /tmp/file1",
      "requires": ["task-3"]
    },
    {
      "name": "task-4",
      "command": "rm /tmp/file1",
      "requires": ["task-2", "task-3"]
    }
  ]
}
```

#### Success Response (200)

```json
{
  "tasks": [
    {"name": "task-1", "command": "touch /tmp/file1"},
    {"name": "task-3", "command": "echo \"Hello World!\" > /tmp/file1"},
    {"name": "task-2", "command": "cat /tmp/file1"},
    {"name": "task-4", "command": "rm /tmp/file1"}
  ],
  "script": "#!/usr/bin/env bash\ntouch /tmp/file1\necho \"Hello World!\" > /tmp/file1\ncat /tmp/file1\nrm /tmp/file1\n"
}
```

#### Error Response (422)

Returned when tasks contain circular dependencies or fail validation.

```json
{
  "error": "Circular dependency detected"
}
```

### Example

```bash
curl -X POST http://localhost:4000/api/process \
  -H "Content-Type: application/json" \
  -d '{
    "tasks": [
      {"name": "task-1", "command": "touch /tmp/file1"},
      {"name": "task-2", "command": "cat /tmp/file1", "requires": ["task-1"]},
      {"name": "task-3", "command": "rm /tmp/file1", "requires": ["task-2"]}
    ]
  }'
```

## Tests

```bash
mix test
```
