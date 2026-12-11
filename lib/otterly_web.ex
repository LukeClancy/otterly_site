defmodule OtterlyWeb do
  @moduledoc """
  The entrypoint for defining your web interface:

      use OtterlyWeb, :controller
      use OtterlyWeb, :html
  """

  def static_paths, do: ~w(assets fonts images favicon.ico robots.txt app.css)

  def router do
    quote do
      use Phoenix.Router, helpers: false

      import Phoenix.Controller
      import Phoenix.LiveView.Router
      import Plug.Conn
    end
  end

  def controller do
    quote do
      use Phoenix.Controller,
        formats: [:html, :json],
        layouts: [html: OtterlyWeb.Layouts]

      use Gettext, backend: OtterlyWeb.Gettext

      import Plug.Conn

      unquote(verified_routes())
    end
  end

  def html do
    quote do
      use Phoenix.Component
      use Temple.Component
      use Gettext, backend: OtterlyWeb.Gettext

      import OtterlyWeb.CoreComponents
      import Phoenix.Controller, only: [get_csrf_token: 0, view_module: 1, view_template: 1]
      import Phoenix.HTML
      import Temple

      unquote(verified_routes())
    end
  end

  def verified_routes do
    quote do
      use Phoenix.VerifiedRoutes,
        endpoint: OtterlyWeb.Endpoint,
        router: OtterlyWeb.Router,
        statics: OtterlyWeb.static_paths()
    end
  end

  defmacro __using__(which) when is_atom(which) do
    apply(__MODULE__, which, [])
  end
end
