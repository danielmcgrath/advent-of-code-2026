defmodule Solution do
  def check(file, remove_newlines \\ false) do
    file
    |> read(remove_newlines)
    |> Enum.sum_by(&min/1)
  end

  defp min(line) do
    indexed = line |> String.graphemes() |> Enum.with_index()

    1..length(indexed)
    |> Enum.find(&satisfies?(indexed, &1))
  end

  defp satisfies?(indexed, len) do
    indexed
    |> Enum.reduce_while(%{}, fn
      {"?", _idx}, acc ->
        {:cont, acc}

      {c, idx}, acc ->
        k = rem(idx, len)

        case acc[k] do
          ^c -> {:cont, acc}
          nil -> {:cont, Map.put(acc, k, c)}
          _ -> {:halt, false}
        end
    end)
    |> is_map()
  end

  defp read(file, remove_newlines) do
    parsed =
      file
      |> File.stream!()
      |> Enum.map(&String.trim/1)
      |> Enum.reject(&(&1 == ""))

    if remove_newlines, do: [Enum.join(parsed)], else: parsed
  end
end

IO.puts("Phase one (test): #{Solution.check("input_test.txt")}")
IO.puts("Phase one: #{Solution.check("input.txt")}")
IO.puts("Phase two (test): #{Solution.check("input_test_2.txt", true)}")
IO.puts("Phase two: #{Solution.check("input.txt", true)}")
