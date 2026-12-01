defmodule TaskOrchestratorWeb.ErrorJSONTest do
  use TaskOrchestratorWeb.ConnCase, async: true

  alias TaskOrchestratorWeb.ErrorJSON

  test "renders the status message by default" do
    assert ErrorJSON.render("404.json", %{}) == %{error: "Not Found"}
    assert ErrorJSON.render("500.json", %{}) == %{error: "Internal Server Error"}
  end

  test "explains request body errors" do
    assert ErrorJSON.render("400.json", %{reason: %Plug.Parsers.ParseError{exception: nil}}) ==
             %{error: "Request body is not valid JSON"}

    assert ErrorJSON.render("415.json", %{
             reason: %Plug.Parsers.UnsupportedMediaTypeError{media_type: "text/plain"}
           }) == %{error: "Content-Type must be application/json"}

    assert ErrorJSON.render("413.json", %{reason: %Plug.Parsers.RequestTooLargeError{}}) ==
             %{error: "Request body is too large"}
  end
end
