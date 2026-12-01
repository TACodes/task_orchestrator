defmodule TaskOrchestratorWeb.Router do
  use TaskOrchestratorWeb, :router

  pipeline :api do
    plug :accepts, ["json", "text"]
  end

  scope "/api", TaskOrchestratorWeb do
    pipe_through :api

    post "/process", TaskController, :process
  end
end
