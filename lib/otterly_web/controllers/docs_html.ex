defmodule OtterlyWeb.DocsHTML do
  use OtterlyWeb, :html

  import Otterly.VersionedMarkdown, only: [get_text: 1]

  def get_docs_info(assigns) do
    Otterly.VersionedMarkdown.load("assets/otterly/docs", assigns.conn.path_params["v"])
  end

  def menu(assigns) do
    temple do
      ul do
        for m <- @assigns.docs_info.menu do
          {name, attrs, child} = m

          claz =
            case name do
              "h1" -> "ml-0"
              "h2" -> "ml-2"
              "h3" -> "ml-4"
              "h4" -> "ml-6"
              "h5" -> "ml-8"
              "h6" -> "ml-10"
            end

          [{"id", headerId} | _] = attrs

          li(class: claz) do
            a(href: "##{headerId}") do
              get_text(child)
            end
          end
        end
      end
    end
  end

  def docs(assigns) do
    assigns = Map.put(assigns, :docs_info, get_docs_info(assigns))

    temple do
      div(class: "max-w-screen-xl mx-auto px-3 grid grid-cols-4 gap-4", data_unit: "Expand") do
        div(class: "col-span-4") do
          flash_group(assigns)
        end

        # , data_unit: "Menu"
        div(id: "menu_contents", class: "bg-slate-300 rounded sticky top-5 max_h90vh") do
          div(class: "p-2") do
            span(class: "flex flex-wrap") do
              for v <- @docs_info.versions do
                c_def = "pr-2"
                classy = if(v.selected, do: c_def <> " underline", else: c_def)

                a(href: ~p"/docs/#{v.v}", class: classy) do
                  h3(do: v.v)
                end
              end
            end

            c(&menu/1, assigns: assigns)
          end
        end

        div(class: "rounded p-2 md ", id: "content_area") do
          div(class: "inline-flex", data_on: "_parse->yeetNextTwoInside")

          span(
            id: "expand_button",
            class: "mt-2 sm:mt-8 inline-block hero-play-solid sticky bg-slate-300 h-10 w-10 margin",
            data_on: "click->toggle"
          )

          raw(@docs_info.html)
        end
      end
    end
  end
end
