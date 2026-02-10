defmodule Mix.Tasks.BuildData do
  @shortdoc "Download name CSVs and write per-language binary data to priv/"
  @moduledoc """
  Downloads name datasets and writes one binary file per language to `priv/`:
  `priv/name_gender_en.dat`, `priv/name_gender_pl.dat`, etc. The GenServer
  loads these at runtime.

  Run before release to refresh data: `mix build_data`
  Requires network access and the `req` dependency (dev).
  """

  use Mix.Task

  @uci_zip "https://archive.ics.uci.edu/static/public/591/gender+by+name.zip"
  @ft538_csv "https://raw.githubusercontent.com/fivethirtyeight/data/master/unisex-names/unisex_names_table.csv"
  @polish_csv "https://raw.githubusercontent.com/bart-turczynski/wykaz-imion-uzywanych-w-polskiej-rzeczypospolitej-ludowej/master/given_names.csv"

  defp req_get!(url, opts \\ []) do
    case Code.ensure_loaded(Req) do
      {:module, mod} -> apply(mod, :get!, [url, opts])
      _ -> raise "Req is required for mix build_data. Run with mix deps.get in dev."
    end
  end

  @impl Mix.Task
  def run(_args) do
    Mix.Task.run("app.start")

    priv_dir = Path.join(File.cwd!(), "priv")
    File.mkdir_p!(priv_dir)

    en_data = load_uci(%{}) |> apply_unisex()
    en_path = Path.join(priv_dir, "name_gender_en.dat")
    File.write!(en_path, :erlang.term_to_binary(en_data))
    Mix.shell().info("Wrote #{en_path} (#{map_size(en_data)} entries)")

    pl_data = load_polish_standalone()
    pl_path = Path.join(priv_dir, "name_gender_pl.dat")
    File.write!(pl_path, :erlang.term_to_binary(pl_data))
    Mix.shell().info("Wrote #{pl_path} (#{map_size(pl_data)} entries)")
  end

  defp to_binary(body) when is_binary(body), do: body
  defp to_binary(body) when is_list(body), do: IO.iodata_to_binary(body)
  defp to_binary(stream) when is_struct(stream, Stream) do
    stream |> Enum.into([]) |> IO.iodata_to_binary()
  end
  defp to_binary(other), do: raise("Unexpected response body type: #{inspect(other)}")

  defp load_uci(acc) do
    Mix.shell().info("Downloading UCI Gender by Name...")
    tmp = Path.join(File.cwd!(), "priv/build/uci.zip")
    File.mkdir_p!(Path.dirname(tmp))
    %{body: body} = req_get!(@uci_zip, raw: true)
    File.write!(tmp, to_binary(body))

    {:ok, files} = :zip.extract(String.to_charlist(tmp), [:memory])
    csv = find_csv(files)
    File.rm(tmp)
    csv = String.replace_prefix(csv, "\uFEFF", "")

    [header | rows] = String.split(csv, "\n", trim: true)
    keys = parse_csv_header(header)

    # Same name can appear as M and F with different counts; keep gender with higher count.
    by_name = Enum.reduce(rows, %{}, fn line, map ->
      case parse_uci_row_with_count(line, keys) do
        {name, gender, count} ->
          key = String.downcase(name)
          case map do
            %{^key => {prev_count, _}} when count > prev_count -> Map.put(map, key, {count, gender})
            %{^key => _} -> map
            _ -> Map.put(map, key, {count, gender})
          end
        nil -> map
      end
    end)

    Enum.reduce(by_name, acc, fn {key, {_count, gender}}, m -> Map.put(m, key, gender) end)
  end

  defp find_csv(files) do
    csv_entry =
      Enum.find(files, fn
        {name, _} when is_list(name) -> List.to_string(name) =~ ~r/name_gender.*\.csv$/i
        _ -> false
      end)

    case csv_entry do
      {_name, bin} -> to_string(bin)
      nil -> raise "No name_gender_dataset.csv found in UCI zip"
    end
  end

  defp parse_csv_header(header) do
    header
    |> String.split(",")
    |> Enum.map(&String.trim(String.trim(&1), "\""))
    |> Enum.with_index()
    |> Map.new(fn {k, i} -> {k, i} end)
  end

  defp parse_uci_row_with_count(line, keys) do
    parts = split_csv_line(line)
    name_idx = keys["Name"]
    gender_idx = keys["Gender"]
    count_idx = keys["Count"]

    if name_idx != nil and gender_idx != nil and length(parts) > max(name_idx, gender_idx) do
      name = trim_quotes(Enum.at(parts, name_idx))
      g = trim_quotes(Enum.at(parts, gender_idx))
      count_str = if count_idx != nil and length(parts) > count_idx, do: trim_quotes(Enum.at(parts, count_idx)), else: "0"
      count = case Integer.parse(count_str) do
        {n, _} -> n
        _ -> 0
      end

      gender =
        case String.upcase(String.trim(g)) do
          "M" -> :male
          "F" -> :female
          _ -> nil
        end

      if name != "" and gender != nil, do: {name, gender, count}, else: nil
    else
      nil
    end
  end

  defp apply_unisex(acc) do
    Mix.shell().info("Downloading FiveThirtyEight unisex names...")
    %{body: body} = req_get!(@ft538_csv)
    [header | rows] = String.split(body, "\n", trim: true)
    name_idx = header |> String.split(",") |> Enum.find_index(&(&1 == "name")) || 1

    unisex =
      Enum.reduce(rows, %{}, fn line, map ->
        parts = split_csv_line(line)
        if length(parts) > name_idx do
          name = parts |> Enum.at(name_idx) |> trim_quotes() |> String.downcase()
          if name != "", do: Map.put(map, name, :unisex), else: map
        else
          map
        end
      end)

    Map.merge(acc, unisex)
  end

  defp load_polish_standalone do
    Mix.shell().info("Downloading Polish given names...")
    %{body: body} = req_get!(@polish_csv)
    body = ensure_utf8(body)
    [header | rows] = String.split(body, "\n", trim: true)
    keys = parse_csv_header(header)
    name_idx = keys["Name"]
    form_idx = keys["Form"]

    if name_idx == nil or form_idx == nil do
      Mix.shell().error("Polish CSV missing Name or Form column")
      %{}
    else
      Enum.reduce(rows, %{}, fn line, map ->
        parts = split_csv_line(line)
        if length(parts) > max(name_idx, form_idx) do
          name = trim_quotes(Enum.at(parts, name_idx)) |> String.downcase()
          form = trim_quotes(Enum.at(parts, form_idx))

          gender =
            case form do
              "m" -> :male
              "f" -> :female
              _ -> nil
            end

          if name != "" and gender != nil and not Map.has_key?(map, name),
            do: Map.put(map, name, gender),
            else: map
        else
          map
        end
      end)
    end
  end

  defp ensure_utf8(body) when is_binary(body) do
    if String.valid?(body), do: body, else: :unicode.characters_to_binary(body, {:utf16, :little}, :utf8)
  end

  defp split_csv_line(line) do
    # Simple CSV: split by "," and trim quotes from each part
    line
    |> String.split(",")
    |> Enum.map(&trim_quotes/1)
  end

  defp trim_quotes(s) when is_binary(s), do: String.trim(String.trim(s), "\"")
end
