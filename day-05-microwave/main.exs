defmodule Solution do
  def check(file) do
    file
    |> read()
    |> buttons()
    |> walk()
    |> Enum.sum()
  end

  defp walk(buttons) do
    1..3
    |> Enum.reduce({MapSet.new([0]), MapSet.new([0])}, fn _round, {seen, new} ->
      steps = for n <- new, b <- buttons, into: MapSet.new(), do: press(n, b)
      {MapSet.union(seen, steps), MapSet.difference(steps, seen)}
    end)
    |> elem(0)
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

IO.puts("Phase one (test): #{Solution.check("input_test.txt")}")
IO.puts("Phase one: #{Solution.check("input.txt")}")
