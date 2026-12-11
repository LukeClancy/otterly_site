defmodule OtterlyWeb.DocsControllerTest do
  use OtterlyWeb.ConnCase, async: true

  @docs_dir "assets/otterly/docs"

  defp get_doc(conn, path), do: conn |> get(path) |> html_response(200) |> Floki.parse_document!()

  defp selected_version(html) do
    html |> Floki.find("#menu_contents a.underline") |> Floki.text() |> String.trim()
  end

  defp newest_version do
    Otterly.VersionedMarkdown.load(@docs_dir, nil).version.v
  end

  test "GET /docs selects the newest version", %{conn: conn} do
    assert selected_version(get_doc(conn, ~p"/docs")) == newest_version()
  end

  test "GET /docs/:v selects the requested version", %{conn: conn} do
    assert selected_version(get_doc(conn, ~p"/docs/change-log")) == "change-log"
  end

  test "an unknown version falls back to the newest", %{conn: conn} do
    assert selected_version(get_doc(conn, ~p"/docs/9.9.9")) == newest_version()
  end

  test "every menu link targets a header on the page", %{conn: conn} do
    html = get_doc(conn, ~p"/docs")
    links = html |> Floki.find("#menu_contents li a") |> Floki.attribute("href")

    assert links != []

    for "#" <> id <- links do
      assert Floki.find(html, ~s(#content_area [id="#{id}"])) != [], "no header for ##{id}"
    end
  end

  for file <- Path.wildcard("assets/otterly/docs/*.md") do
    v = Path.basename(file, ".md")

    test "renders #{v}", %{conn: conn} do
      html = get_doc(conn, ~p"/docs/#{unquote(v)}")
      assert Floki.find(html, "#content_area h1") != []
    end
  end
end
