defmodule Solution do
  def check(file, offset \\ 0) do
    {seed, start, pwlength} = parse(file)

    (start + offset)..(start + offset + pwlength - 1)
    |> Enum.map_join(&trace(&1, seed))
  end

  defp trace(position, seed) do
    seed_length = byte_size(seed)

    if position <= seed_length do
      String.at(seed, position - 1)
    else
      n = block(position, seed_length)
      k = position - len(n - 1, seed_length) - 1
      trace(2 * n - 1 - k, seed)
    end
  end

  defp block(position, seed_length), do: block(position, seed_length, 1, position)

  defp block(position, seed_length, low, high) do
    if low == high do
      low
    else
      n = div(low + high, 2)

      if len(n, seed_length) >= position do
        block(position, seed_length, low, n)
      else
        block(position, seed_length, n + 1, high)
      end
    end
  end

  defp len(n, seed_length), do: seed_length + div(n * (n + 1), 2)

  defp parse(file) do
    lines =
      file
      |> File.read!()
      |> String.split("\n", trim: true)

    ["Seed: " <> seed, "Password start: " <> start, "Password length: " <> pwlength] = lines
    {seed, String.to_integer(start), String.to_integer(pwlength)}
  end
end

IO.inspect(Solution.check("input_test.txt"), label: "Phase one (test)")
IO.inspect(Solution.check("input.txt"), label: "Phase one")
IO.inspect(Solution.check("input_test.txt", 100_000_000_000_000), label: "Phase two (test)")
IO.inspect(Solution.check("input.txt", 100_000_000_000_000), label: "Phase two")
