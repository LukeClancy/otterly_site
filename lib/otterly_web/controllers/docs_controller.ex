defmodule OtterlyWeb.DocsController do
  use OtterlyWeb, :controller

  def docs(conn, _params) do
    render(conn, :docs)
  end
end
