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
end
