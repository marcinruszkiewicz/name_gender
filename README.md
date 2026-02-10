# NameGender

Lookup gender by first/given name. Returns `:male`, `:female`, `:unisex`, or `nil`. Data is loaded at runtime from binary files in `priv/` (one file per language). English (UCI + FiveThirtyEight unisex) and Polish are included; you can add more languages by adding more `.dat` files.

## Installation

Add `name_gender` to your dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:name_gender, "~> 0.1.0"}
  ]
end
```

Ensure the application is started (e.g. in your application's `mix.exs` `applications` list, or by starting it in your supervision tree). The library starts a small GenServer that loads all `priv/name_gender_*.dat` files on startup.

## Usage

```elixir
# Try all loaded languages in default order (e.g. :en, :pl)
NameGender.lookup("John")    # => :male
NameGender.lookup("Anna")    # => :female
NameGender.lookup("Casey")   # => :unisex
NameGender.lookup("Xyz")     # => nil

# Single language
NameGender.lookup("John", :en)       # => :male
NameGender.lookup("Wojciech", :pl)  # => :male

# Try languages in order (first match wins)
NameGender.lookup("Anna", [:pl, :en])  # => :female
```

Input is trimmed and matched case-insensitively (lowercase). Polish diacritics (ą, ę, ć, ł, ń, ó, ś, ź, ż) are preserved.

## Adding more languages

Data lives in `priv/name_gender_<lang>.dat` (e.g. `name_gender_en.dat`, `name_gender_pl.dat`). Each file is an Erlang term: a map of lowercase name (binary) to `:male`, `:female`, or `:unisex`. Generate one with:

```elixir
map = %{"jan" => :male, "anna" => :female}
File.write!("priv/name_gender_xx.dat", :erlang.term_to_binary(map))
```

The GenServer loads any `name_gender_*.dat` in `priv/` at startup; the language code is the part between `name_gender_` and `.dat` (e.g. `en`, `pl`).

## Data sources and licenses

- **UCI Machine Learning Repository – Gender by Name**  
  [archive.ics.uci.edu/dataset/591/gender+by+name](https://archive.ics.uci.edu/dataset/591/gender+by+name)  
  English first names with gender and counts. **CC BY 4.0.**

- **FiveThirtyEight – Unisex names**  
  [github.com/fivethirtyeight/data/.../unisex_names_table.csv](https://github.com/fivethirtyeight/data/blob/master/unisex-names/unisex_names_table.csv)  
  Used to mark names as `:unisex`. **CC BY 4.0.**

- **Polish given names**  
  [github.com/bart-turczynski/wykaz-imion-uzywanych-w-polskiej-rzeczypospolitej-ludowej](https://github.com/bart-turczynski/wykaz-imion-uzywanych-w-polskiej-rzeczypospolitej-ludowej)  
  `given_names.csv` (Form m/f). Check the repository for license and attribution.

English data: UCI (gender by higher count when a name has both M and F), then FiveThirtyEight unisex overrides. Polish data is a separate file.

## Regenerating data

To refresh the built-in English and Polish data (e.g. before a release):

```bash
mix build_data
```

Requires network access and the `req` dev dependency. Writes `priv/name_gender_en.dat` and `priv/name_gender_pl.dat`. Commit these so the package ships with data.

## License

Apache-2.0. See [LICENSE](LICENSE). Data sources have their own licenses (see above); attribution is required for CC BY 4.0.