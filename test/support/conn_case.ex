defmodule OtterlyWeb.ConnCase do
  @moduledoc "Test case for requests through `OtterlyWeb.Endpoint` using `Phoenix.ConnTest`."

  use ExUnit.CaseTemplate

  using do
    quote do
      use OtterlyWeb, :verified_routes

      import OtterlyWeb.ConnCase
      import Phoenix.ConnTest

      # Import conveniences for testing with connections
      import Plug.Conn

      # The default endpoint for testing
      @endpoint OtterlyWeb.Endpoint
    end
  end

  setup _tags do
    {:ok, conn: Phoenix.ConnTest.build_conn()}
  end
end
