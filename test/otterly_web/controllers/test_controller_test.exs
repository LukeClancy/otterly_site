defmodule OtterlyWeb.TestControllerTest do
  use OtterlyWeb.ConnCase, async: true

  test "GET /test renders the otterly unit playground", %{conn: conn} do
    html = conn |> get(~p"/test") |> html_response(200) |> Floki.parse_document!()

    assert Floki.find(html, ~s([data-unit="Test"])) != []
  end
end
