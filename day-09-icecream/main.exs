defmodule Solution do
  @dirs [:top, :right, :bottom, :left]

  @directions %{
    top: %{opposite: :bottom, offset: {-1, 0}},
    right: %{opposite: :left, offset: {0, 1}},
    bottom: %{opposite: :top, offset: {1, 0}},
    left: %{opposite: :right, offset: {0, -1}}
  }

  @tiles %{
    "|" => %{top: :yes, right: :no, bottom: :yes, left: :no},
    "-" => %{top: :no, right: :yes, bottom: :no, left: :yes},
    "F" => %{top: :no, right: :yes, bottom: :yes, left: :no},
    "7" => %{top: :no, right: :no, bottom: :yes, left: :yes},
    "L" => %{top: :yes, right: :yes, bottom: :no, left: :no},
    "J" => %{top: :yes, right: :no, bottom: :no, left: :yes}
  }

  def check(file) do
    file
    |> parse()
    |> sync()
    |> resolve()
    |> score()
  end

  def check_part_two(file) do
    grid = file |> parse() |> sync()
    total = Enum.count(grid, fn {_pos, cell} -> cell.kind != :obstruction end)

    grid
    |> resolve(Map.keys(grid), total)
    |> score()
  end

  defp parse(file) do
    lines =
      file |> File.read!() |> String.split("\n", trim: true) |> Enum.map(&String.graphemes/1)

    for {line, row} <- Enum.with_index(lines),
        {char, col} <- Enum.with_index(line),
        into: %{},
        do: {{row, col}, tile(char)}
  end

  defp score(grid) do
    for {{row, col}, cell} <- grid, reduce: 0 do
      acc ->
        acc + shape_time(cell) * (1 + row + 1000 * col)
    end
  end

  defp resolve(grid), do: resolve(grid, Map.keys(grid), nil)

  defp resolve(grid, [], _total), do: grid

  defp resolve(grid, [pos | rest], total) do
    case grid[pos] do
      %{kind: :damaged} = before ->
        updated = grid |> deduce(pos) |> loop_rule(pos, total)
        changed = for dir <- @dirs, before[dir] != updated[pos][dir], do: neighbor(pos, dir)

        todo =
          if changed == [],
            do: rest,
            else: [pos | changed] ++ path_ends(updated, pos) ++ rest

        resolve(updated, todo, total)

      _ ->
        resolve(grid, rest, total)
    end
  end

  defp deduce(grid, pos) do
    counts =
      grid[pos]
      |> Map.take(Map.keys(@directions))
      |> Map.values()
      |> Enum.frequencies()

    case counts do
      %{yes: 2} ->
        fill(grid, pos, :no)

      %{no: 2} ->
        fill(grid, pos, :yes)

      _ ->
        grid
    end
  end

  defp trace(grid, pos, prev, start, count) do
    if pos == start do
      count
    else
      next = Enum.find(@dirs, fn d -> grid[pos][d] == :yes and neighbor(pos, d) != prev end)

      if next,
        do: trace(grid, neighbor(pos, next), pos, start, count + 1),
        else: {:open, pos, count}
    end
  end

  defp loop_rule(grid, _pos, nil), do: grid

  defp loop_rule(grid, pos, total) do
    cell = grid[pos]

    case Enum.filter(@dirs, &(cell[&1] == :yes)) do
      [dir] ->
        with {:open, other, count} when count + 1 < total <-
               trace(grid, neighbor(pos, dir), pos, pos, 1),
             closing when closing != nil <-
               Enum.find(unknowns(cell), &(neighbor(pos, &1) == other)) do
          set_edge(grid, pos, closing, :no)
        else
          _ -> grid
        end

      _ ->
        grid
    end
  end

  defp path_ends(grid, pos) do
    for dir <- @dirs,
        grid[pos][dir] == :yes,
        {:open, other, _} <- [trace(grid, neighbor(pos, dir), pos, pos, 1)],
        do: other
  end

  defp fill(grid, pos, target) do
    for dir <- unknowns(grid[pos]),
        reduce: grid do
      acc -> set_edge(acc, pos, dir, target)
    end
  end

  defp unknowns(cell) do
    @directions |> Map.keys() |> Enum.filter(fn k -> cell[k] == :unknown end)
  end

  defp sync(grid) do
    for pos <- Map.keys(grid),
        dir <- Map.keys(@directions),
        reduce: grid do
      acc ->
        npos = neighbor(pos, dir)

        cond do
          not Map.has_key?(acc, npos) -> set_edge(acc, pos, dir, :no)
          acc[pos][dir] != :unknown -> set_edge(acc, pos, dir, acc[pos][dir])
          true -> acc
        end
    end
  end

  defp neighbor({row, col}, dir) do
    {dr, dc} = @directions[dir][:offset]
    {row + dr, col + dc}
  end

  defp set_edge(grid, pos, dir, value) do
    updated = put_in(grid, [pos, dir], value)
    npos = neighbor(pos, dir)

    if Map.has_key?(grid, npos),
      do: put_in(updated, [npos, @directions[dir][:opposite]], value),
      else: updated
  end

  defp tile("#"), do: %{kind: :obstruction, top: :no, right: :no, bottom: :no, left: :no}

  defp tile("."),
    do: %{kind: :damaged, top: :unknown, right: :unknown, bottom: :unknown, left: :unknown}

  defp tile(char), do: Map.put(@tiles[char], :kind, :trace)

  defp shape_time(%{top: :yes, bottom: :yes}), do: 2
  defp shape_time(%{left: :yes, right: :yes}), do: 3
  defp shape_time(%{right: :yes, bottom: :yes}), do: 5
  defp shape_time(%{left: :yes, bottom: :yes}), do: 7
  defp shape_time(%{top: :yes, right: :yes}), do: 11
  defp shape_time(%{top: :yes, left: :yes}), do: 13
  defp shape_time(_), do: 0
end

IO.inspect(Solution.check("input_test.txt"), label: "Phase one (test)")
IO.inspect(Solution.check("input.txt"), label: "Phase one")
IO.inspect(Solution.check_part_two("input_test.txt"), label: "Phase two (test)")
IO.inspect(Solution.check_part_two("input.txt"), label: "Phase two")
