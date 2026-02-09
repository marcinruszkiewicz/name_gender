defmodule NameGenderTest do
  use ExUnit.Case
  doctest NameGender

  test "greets the world" do
    assert NameGender.hello() == :world
  end
end
