defmodule NameGenderTest do
  use ExUnit.Case
  doctest NameGender

  describe "lookup/1" do
    test "returns :male for common male names" do
      assert NameGender.lookup("John") == :male
      assert NameGender.lookup("James") == :male
      assert NameGender.lookup("Michael") == :male
    end

    test "returns :female for common female names" do
      assert NameGender.lookup("Mary") == :female
      assert NameGender.lookup("Anna") == :female
      assert NameGender.lookup("Elizabeth") == :female
    end

    test "returns :unisex for unisex names" do
      assert NameGender.lookup("Casey") == :unisex
      assert NameGender.lookup("Riley") == :unisex
    end

    test "normalizes input: trim and case-insensitive" do
      assert NameGender.lookup("  john  ") == :male
      assert NameGender.lookup("ANNA") == :female
      assert NameGender.lookup("JoHn") == :male
    end

    test "returns nil for unknown name" do
      assert NameGender.lookup("UnknownName123") == nil
      assert NameGender.lookup("") == nil
    end

    test "returns nil for non-string" do
      assert NameGender.lookup(123) == nil
      assert NameGender.lookup(nil) == nil
    end

    test "Polish names" do
      assert NameGender.lookup("Anna") == :female
      assert NameGender.lookup("Zofia") == :female
      assert NameGender.lookup("Wojciech") == :male
    end
  end

  describe "lookup/2" do
    test "single language" do
      assert NameGender.lookup("John", :en) == :male
      assert NameGender.lookup("Wojciech", :pl) == :male
      # Polish-only name (not in English dataset)
      assert NameGender.lookup("Dobromiła", :pl) == :female
      assert NameGender.lookup("Dobromiła", :en) == nil
    end

    test "list of languages tries in order" do
      assert NameGender.lookup("Anna", [:pl, :en]) == :female
      assert NameGender.lookup("John", [:pl, :en]) == :male
    end
  end
end
