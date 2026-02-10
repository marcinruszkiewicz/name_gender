defmodule NameGender.MixProject do
  use Mix.Project

  @source_url "https://github.com/your-username/name_gender"

  def project do
    [
      app: :name_gender,
      version: "0.1.0",
      elixir: "~> 1.18",
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      description: description(),
      package: package(),
      docs: [source_url: @source_url]
    ]
  end

  def application do
    [extra_applications: [:logger], mod: {NameGender.Application, []}]
  end

  defp deps do
    [
      {:req, "~> 0.4", only: :dev}
    ]
  end

  defp description do
    "Lookup gender by first/given name. Returns :male, :female, :unisex, or nil. " <>
      "Runtime binary data per language (e.g. English, Polish); easy to add more languages."
  end

  defp package do
    [
      files: ["lib", "priv", "mix.exs", "README.md", "LICENSE"],
      licenses: ["Apache-2.0"],
      links: %{"GitHub" => @source_url},
      maintainers: []
    ]
  end
end
