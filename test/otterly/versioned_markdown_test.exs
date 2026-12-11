defmodule Otterly.VersionedMarkdownTest do
  use ExUnit.Case, async: true

  alias Otterly.VersionedMarkdown

  @moduletag :tmp_dir

  setup %{tmp_dir: dir} do
    File.write!(Path.join(dir, "1.2.0.md"), "# New Title\n\n## Sub Part\n\n- item")
    File.write!(Path.join(dir, "1.10.0.md"), "# Newest")
    File.write!(Path.join(dir, "change-log.md"), "# Changes")
    :ok
  end

  test "defaults to the highest version, non-versions last", %{tmp_dir: dir} do
    doc = VersionedMarkdown.load(dir, nil)

    assert doc.version.v == "1.10.0"
    assert Enum.map(doc.versions, & &1.v) == ["1.10.0", "1.2.0", "change-log"]
    assert [%{selected: true} | _] = doc.versions
  end

  test "selects the requested version and ids its headers", %{tmp_dir: dir} do
    doc = VersionedMarkdown.load(dir, "1.2.0")

    assert doc.version.v == "1.2.0"
    assert doc.html =~ ~s(id="sub_part")
    assert [{"h1", _, _}, {"h2", [{"id", "sub_part"} | _], _}] = doc.menu
  end

  test "unknown version falls back to the highest", %{tmp_dir: dir} do
    assert VersionedMarkdown.load(dir, "9.9.9").version.v == "1.10.0"
  end

  test "decorates lists and code blocks for otterly units", %{tmp_dir: dir} do
    File.write!(Path.join(dir, "1.2.0.md"), "- item\n\n```js\nlet x = 1\n```")
    html = dir |> VersionedMarkdown.load("1.2.0") |> Map.fetch!(:html) |> Floki.parse_fragment!()

    assert [_] = Floki.find(html, "ul.list-discer")
    assert [code] = Floki.find(html, ~s(code[data-unit="Syntax"]))
    assert Floki.attribute(code, "data-language") == Floki.attribute(code, "class")
  end

  test "header_id/1 downcases and underscores the first text node" do
    assert VersionedMarkdown.header_id([" Sub Part "]) == "sub_part"
    assert VersionedMarkdown.header_id([{"code", [], ["Units"]}]) == "units"
    assert VersionedMarkdown.header_id([]) == ""
  end
end
