defmodule TaskOrchestratorWeb.ErrorJSON do
  @moduledoc """
  Renders errors raised outside the controller (bad JSON, unsupported
  content type, body too large, unknown route) in the same
  `{"error": "..."}` shape the API uses everywhere else.

  See config/config.exs.
  """

  def render(template, assigns) do
    %{
      error:
        message(assigns[:reason]) || Phoenix.Controller.status_message_from_template(template)
    }
  end

  defp message(%Plug.Parsers.ParseError{}), do: "Request body is not valid JSON"

  defp message(%Plug.Parsers.UnsupportedMediaTypeError{}),
    do: "Content-Type must be application/json"

  defp message(%Plug.Parsers.RequestTooLargeError{}), do: "Request body is too large"
  defp message(_reason), do: nil
end
