defmodule OtterlyWeb.EndpointTest do
  use OtterlyWeb.ConnCase, async: true

  test "no LiveView socket outside dev routes", %{conn: conn} do
    assert conn |> get("/live/websocket") |> response(404)
  end
end
