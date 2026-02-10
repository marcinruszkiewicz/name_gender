defmodule NameGender do
  @moduledoc """
  Lookup gender by first/given name. Data is loaded at runtime from binary files
  in `priv/` (one per language). Returns `:male`, `:female`, `:unisex`, or `nil`.

  Data sources: UCI Gender by Name (CC BY 4.0), FiveThirtyEight unisex names (CC BY 4.0),
  and Polish given names. See README for attribution.

  The application must be started (e.g. in your supervision tree) so the GenServer
  can load the data. Add `name_gender` to your application's dependencies; if your
  app starts its dependencies, the data is loaded automatically.
  """

  @doc """
  Returns the gender associated with the given name, or `nil` if unknown.

  Tries all loaded languages in default order (sorted by language code). Use
  `lookup/2` to restrict to one language or a custom order.

  ## Normalization
  Input is trimmed and compared case-insensitively (lowercase). Polish diacritics
  (ą, ę, ć, ł, ń, ó, ś, ź, ż) are preserved.

  ## Examples

      iex> NameGender.lookup("John")
      :male

      iex> NameGender.lookup("ANNA")
      :female

      iex> NameGender.lookup("  Casey  ")
      :unisex

      iex> NameGender.lookup("UnknownName123")
      nil

  """
  @spec lookup(String.t()) :: :male | :female | :unisex | nil
  def lookup(name) when is_binary(name) do
    NameGender.Server.lookup(name, nil)
  end

  def lookup(_), do: nil

  @doc """
  Returns the gender for the given name in the specified language(s).

  - `lang` — single atom or string (e.g. `:en`, `"pl"`): lookup in that language only.
  - `langs` — list of atoms or strings: try each in order and return the first match.

  ## Examples

      iex> NameGender.lookup("John", :en)
      :male

      iex> NameGender.lookup("Anna", [:pl, :en])
      :female

  """
  @spec lookup(String.t(), atom() | String.t() | [atom() | String.t()]) :: :male | :female | :unisex | nil
  def lookup(name, lang_or_langs) when is_binary(name) do
    NameGender.Server.lookup(name, lang_or_langs)
  end

  def lookup(_, _), do: nil

  @doc false
  def normalize(name) when is_binary(name) do
    name
    |> String.trim()
    |> String.downcase()
  end
end
