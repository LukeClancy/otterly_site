defmodule OtterlyWeb.HomeController do
  use OtterlyWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
