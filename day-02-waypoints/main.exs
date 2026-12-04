defmodule Solution do
  @start "r"
  @keys ["r", "o", "y", "g", "b", "v"]
  @indexed Enum.with_index(@keys)

  @lookup (for {a, i} <- @indexed, into: %{} do
             {a,
              for(
                {b, j} <- @indexed,
                into: %{},
                do: {b, if(a == b, do: length(@keys), else: Integer.mod(j - i, length(@keys)))}
              )}
           end)

  def check(file) do
    file
    |> read_file()
    |> List.insert_at(0, @start)
    |> Enum.chunk_every(2, 1, :discard)
    |> Enum.sum_by(fn [a, b] -> @lookup[a][b] end)
  end

  def check_v2(file) do
    counts =
      Map.merge(
        Map.new(@keys, &{&1, 0}),
        file |> read_file() |> Enum.frequencies()
      )

    step(@start, 0, counts)
  end

  defp read_file(file) do
    File.stream!(file)
    |> Enum.flat_map(fn line ->
      line |> String.trim() |> String.graphemes()
    end)
  end

  defp step(current, total, remaining) do
    case Enum.sum(Map.values(remaining)) do
      0 ->
        total

      _ ->
        target =
          @lookup[current]
          |> Enum.filter(fn {c, _dist} -> remaining[c] > 0 end)
          |> Enum.max_by(fn {_key, value} -> value end)
          |> elem(0)

        step(target, total + @lookup[current][target], Map.update!(remaining, target, &(&1 - 1)))
    end
  end
end

IO.puts("Phase one (test): #{Solution.check("input_test.txt")}")
IO.puts("Phase one: #{Solution.check("input.txt")}")
IO.puts("Phase two (test): #{Solution.check_v2("input_test.txt")}")
IO.puts("Phase two: #{Solution.check_v2("input.txt")}")
