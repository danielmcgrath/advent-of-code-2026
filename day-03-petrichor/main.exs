defmodule Solution do
  def check(file, with_rotations) do
    grid =
      file
      |> read()
      |> trees()

    if with_rotations, do: squares_with_rotation(grid), else: squares(grid)
  end

  defp squares(grid) do
    for {y0, x0} <- grid,
        {y1, x1} <- grid,
        y1 > y0,
        y1 - y0 == x1 - x0,
        {y0, x1} in grid,
        {y1, x0} in grid,
        reduce: 0 do
      acc -> acc + 1
    end
  end

  defp squares_with_rotation(grid) do
    squares =
      for {y0, x0} <- grid,
          {y1, x1} <- grid,
          {y0, x0} != {y1, x1},
          dy = y1 - y0,
          dx = x1 - x0,
          c2 = {y0 + dx, x0 - dy},
          c3 = {y1 + dx, x1 - dy},
          c2 in grid,
          c3 in grid,
          into: MapSet.new() do
        MapSet.new([{y0, x0}, {y1, x1}, c2, c3])
      end

    MapSet.size(squares)
  end

  defp trees(input) do
    for {row, yidx} <- Enum.with_index(input),
        {"#", xidx} <- Enum.with_index(row),
        into: MapSet.new() do
      {yidx, xidx}
    end
  end

  defp read(file) do
    file
    |> File.stream!()
    |> Enum.map(fn line ->
      line |> String.trim() |> String.graphemes()
    end)
  end
end

IO.puts("Phase one (test): #{Solution.check("input_test.txt", false)}")
IO.puts("Phase one: #{Solution.check("input.txt", false)}")
IO.puts("Phase two (test): #{Solution.check("input_test.txt", true)}")
IO.puts("Phase two: #{Solution.check("input.txt", true)}")
