defmodule OtterlyWeb.HomeControllerTest do
  use OtterlyWeb.ConnCase, async: true

  test "GET / renders the landing page and links to the docs", %{conn: conn} do
    html = conn |> get(~p"/") |> html_response(200) |> Floki.parse_document!()

    assert Floki.text(html) =~ "Its otterly"
    assert [_, _] = Floki.find(html, ~s(a[href="/docs"]))
    assert [_] = Floki.find(html, ~s(a.btn[href="/docs"]))
    assert Floki.find(html, ~s([data-unit="MoreOtters"] [data-on="click->makeOtter"])) != []
  end

  test "unknown routes 404", %{conn: conn} do
    assert conn |> get("/no-such-page") |> response(404) == "Not Found"
  end
end
