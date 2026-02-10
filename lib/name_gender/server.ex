defmodule NameGender.Server do
  @moduledoc false
  use GenServer

  @dat_glob "name_gender_*.dat"

  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @impl GenServer
  def init(_opts) do
    data = load_all_languages()
    order = data |> Map.keys() |> Enum.sort()
    state = %{data: data, order: order}
    {:ok, state}
  end

  def lookup(name, lang_or_langs) when is_binary(name) do
    GenServer.call(__MODULE__, {:lookup, String.trim(name) |> String.downcase(), lang_or_langs})
  end

  @impl GenServer
  def handle_call({:lookup, normalized_name, lang_or_langs}, _from, %{data: data, order: order} = state) do
    langs = normalize_langs(lang_or_langs, order)
    result = find_first(data, normalized_name, langs)
    {:reply, result, state}
  end

  defp load_all_languages do
    dir = Application.app_dir(:name_gender, "priv")
    path_glob = Path.join(dir, @dat_glob)

    case File.exists?(dir) do
      true ->
        path_glob
        |> Path.wildcard()
        |> Enum.reduce(%{}, fn path, acc ->
          lang = path |> Path.basename() |> strip_prefix_suffix("name_gender_", ".dat") |> String.to_atom()
          bin = File.read!(path)
          map = :erlang.binary_to_term(bin)
          Map.put(acc, lang, map)
        end)
      false ->
        %{}
    end
  rescue
    _ -> %{}
  end

  defp strip_prefix_suffix(str, prefix, suffix) do
    str
    |> String.replace_prefix(prefix, "")
    |> String.replace_suffix(suffix, "")
  end

  defp normalize_langs(nil, default_order), do: default_order
  defp normalize_langs([_ | _] = list, _), do: List.wrap(list) |> Enum.map(&to_lang/1)
  defp normalize_langs(single, _), do: [to_lang(single)]

  defp to_lang(atom) when is_atom(atom), do: atom
  defp to_lang(str) when is_binary(str), do: String.to_atom(str)

  defp find_first(_data, _name, []), do: nil
  defp find_first(data, name, [lang | rest]) do
    case data do
      %{^lang => map} -> case Map.get(map, name) do
        nil -> find_first(data, name, rest)
        g -> g
      end
      _ -> find_first(data, name, rest)
    end
  end
end
