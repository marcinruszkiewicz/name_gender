defmodule NameGender do
  @moduledoc """
  Lookup gender by first/given name (English and Polish data, compile-time map).

  Data sources: UCI Gender by Name (CC BY 4.0), FiveThirtyEight unisex names (CC BY 4.0),
  and Polish given names. See README for attribution.
  """

  @doc """
  Returns the gender associated with the given name, or `nil` if unknown.

  ## Normalization
  Input is trimmed and compared case-insensitively (lowercase). Polish diacritics
  (ą, ę, ć, ł, ń, ó, ś, ź, ż) are preserved.

  ## Examples

      iex> NameGender.lookup("John")
      :male

      iex> NameGender.lookup("ANNA")
      :female

      iex> NameGender.lookup("  Jordan  ")
      :unisex

      iex> NameGender.lookup("UnknownName123")
      nil

  """
  @spec lookup(String.t()) :: :male | :female | :unisex | nil
  def lookup(name) when is_binary(name) do
    name
    |> normalize()
    |> then(&Map.get(NameGender.Data.data(), &1))
  end

  def lookup(_), do: nil

  @doc false
  def normalize(name) when is_binary(name) do
    name
    |> String.trim()
    |> String.downcase()
  end
end
