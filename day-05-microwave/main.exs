defmodule Solution do
  def check(file, opts \\ []) do
    file
    |> read()
    |> buttons()
    |> walk(opts)
    |> Enum.sum()
  end

  defp walk(buttons, opts) do
    max_digits = Keyword.get(opts, :max_digits)

    walk(
      buttons,
      {0, MapSet.new([0]), MapSet.new([0])},
      Keyword.get(opts, :max_depth, :infinity),
      if(max_digits == nil, do: :infinity, else: 10 ** max_digits - 1)
    )
  end

  defp walk(buttons, {depth, seen, new}, max_depth, max_value) do
    cond do
      depth >= max_depth or Enum.empty?(new) ->
        seen

      true ->
        steps =
          for n <- new,
              b <- buttons,
              into: MapSet.new(),
              do: press(n, b, max_value)

        walk(
          buttons,
          {depth + 1, MapSet.union(seen, steps), MapSet.difference(steps, seen)},
          max_depth,
          max_value
        )
    end
  end

  defp read(file) do
    File.stream!(file)
    |> Enum.map(&String.trim/1)
    |> List.first()
  end

  defp buttons(input) do
    input
    |> String.split()
    |> Enum.map(fn str ->
      case String.replace(str, ~r/[\[\]]/, "") do
        "*" <> x ->
          {:mul, String.to_integer(x)}

        "/" <> x ->
          {:div, String.to_integer(x)}

        "oct" ->
          :oct

        "bksp" ->
          :bksp

        x ->
          case String.split(x, "->") do
            [from, to] -> {:replace, from, to}
            [digits] -> {:append, digits}
          end
      end
    end)
  end

  defp press(value, button, max_value) do
    res = press(value, button)
    if res > max_value, do: value, else: res
  end

  defp press(value, {:append, digits}) do
    value
    |> Integer.to_string()
    |> Kernel.<>(digits)
    |> String.to_integer()
  end

  defp press(value, {:replace, from, to}) do
    value
    |> Integer.to_string()
    |> String.replace(from, to)
    |> String.to_integer()
  end

  defp press(value, {:mul, n}) do
    value * n
  end

  defp press(value, {:div, n}) do
    Integer.floor_div(value, n)
  end

  defp press(value, :oct) do
    value
    |> Integer.to_string(8)
    |> String.to_integer()
  end

  defp press(value, :bksp) do
    Integer.floor_div(value, 10)
  end
end

IO.puts("Phase one (test): #{Solution.check("input_test.txt", max_depth: 3)}")
IO.puts("Phase one: #{Solution.check("input.txt", max_depth: 3)}")
IO.puts("Phase two (test): #{Solution.check("input_test.txt", max_digits: 4)}")
IO.puts("Phase two: #{Solution.check("input.txt", max_digits: 4)}")
