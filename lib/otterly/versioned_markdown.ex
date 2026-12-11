defmodule Otterly.VersionedMarkdown do
  @moduledoc """
  Loads a directory of versioned markdown files (`1.2.0.md`, `change-log.md`, ...)
  and renders the selected one to html, along with a header menu.

  Files without a numeric version sort last. With no (or an unknown) version
  requested, the highest version is selected.
  """

  @type version :: %{v: String.t(), vstr_ints: [integer()], path: String.t(), selected: boolean()}
  @type t :: %{versions: [version()], html: String.t(), menu: list(), version: version()}

  @spec load(Path.t(), String.t() | nil) :: t()
  def load(dir, requested) do
    versions =
      dir
      |> Path.join("*.md")
      |> Path.wildcard()
      |> Enum.map(&to_version(&1, requested))
      |> Enum.sort_by(& &1.vstr_ints, :desc)

    {version, versions} = select(versions)

    flok =
      version.path
      |> File.read!()
      |> MDEx.to_html!(parse: [smart: true])
      |> Floki.parse_fragment!()
      |> Floki.traverse_and_update(&decorate/1)

    %{
      versions: versions,
      html: Floki.raw_html(flok),
      menu: Floki.find(flok, "h1, h2, h3, h4, h5, h6"),
      version: version
    }
  end

  def get_text(x) when is_binary(x), do: x
  def get_text({_, _, [y | _]}), do: get_text(y)
  def get_text([y | _]), do: get_text(y)
  def get_text(_), do: ""

  def header_id(children) do
    children |> get_text() |> String.downcase() |> String.trim() |> String.replace(" ", "_")
  end

  defp to_version(path, requested) do
    vstr = Path.basename(path, ".md")

    ints =
      vstr
      |> String.split(".")
      |> Enum.flat_map(fn part ->
        case Integer.parse(part) do
          {i, ""} -> [i]
          _ -> []
        end
      end)

    %{v: vstr, vstr_ints: if(ints == [], do: [-1], else: ints), path: path, selected: vstr == requested}
  end

  defp select(versions) do
    case Enum.find(versions, & &1.selected) do
      nil ->
        [first | rest] = versions
        first = %{first | selected: true}
        {first, [first | rest]}

      selected ->
        {selected, versions}
    end
  end

  defp decorate({name, attrs, children}) when name in ~w(h1 h2 h3 h4 h5 h6) do
    {name, [{"id", header_id(children)} | attrs], children}
  end

  defp decorate({"ul", attrs, children}), do: {"ul", [{"class", "list-discer"} | attrs], children}

  defp decorate({"code", [{"class", x} | attrs], children}) do
    {"code", [{"class", x}, {"data-language", x}, {"data-unit", "Syntax"} | attrs], children}
  end

  defp decorate(node), do: node
end
