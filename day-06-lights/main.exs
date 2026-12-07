defmodule Solution do
  def check(file) do
    grid = parse(file)

    grid
    |> corners()
    |> Enum.map(&bfs(grid, &1))
    |> middle()
  end

  def check_v2(file, target, anchors) do
    grid = parse(file)
    corners = corners(grid)

    distances =
      Map.new(corners, fn v ->
        {v, bfs(grid, v)}
      end)

    [head | tail] = corners
    adjacent = Enum.min_by(tail, fn v -> distances[head][v] end)
    side_length = distances[head][adjacent] + 1

    coords =
      grid
      |> Map.keys()
      |> Map.new(fn k -> {k, coordinates(k, distances, head, adjacent, side_length)} end)

    orientations =
      for swap <- [true, false],
          negate_first <- [true, false],
          negate_second <- [true, false],
          do: {swap, negate_first, negate_second}

    {orientation, shift} =
      Enum.find_value(orientations, fn o ->
        {ox, oy} = orient(coords[1], o)
        {ax, ay} = anchors[1]
        shift = {ax - ox, ay - oy}

        if place(coords[2], o, shift) == anchors[2] and
             place(coords[3], o, shift) == anchors[3] do
          {o, shift}
        end
      end)

    {x, y} = place(coords[target], orientation, shift)
    "#{x},#{y}"
  end

  defp parse(file) do
    file
    |> neighbors()
    |> List.flatten()
    |> Enum.group_by(fn {a, _b} -> a end, fn {_a, b} -> b end)
    |> Map.new(fn {key, val} -> {key, MapSet.new(val)} end)
  end

  defp neighbors(file) do
    for line <- File.stream!(file),
        [node, conns] = line |> String.trim() |> String.split("-"),
        id = String.to_integer(node),
        neighbor <- conns |> String.split(",") |> Enum.map(&String.to_integer/1),
        do: [{id, neighbor}, {neighbor, id}]
  end

  defp corners(grid) do
    for {id, conns} <- grid, MapSet.size(conns) == 2, do: id
  end

  defp bfs(grid, start) do
    bfs(grid, %{start => 0}, MapSet.new([start]), 0)
  end

  defp bfs(grid, distances, frontier, depth) do
    if MapSet.size(frontier) == 0 do
      distances
    else
      next =
        for id <- frontier,
            neighbor <- grid[id],
            not Map.has_key?(distances, neighbor),
            into: MapSet.new(),
            do: neighbor

      new_distances = Map.merge(distances, Map.new(next, fn id -> {id, depth + 1} end))
      bfs(grid, new_distances, next, depth + 1)
    end
  end

  defp middle(corner_distances) do
    corner_distances
    |> List.first()
    |> Map.keys()
    |> Enum.find(fn k ->
      corner_distances |> Enum.map(fn ds -> ds[k] end) |> Enum.uniq() |> length() == 1
    end)
  end

  defp coordinates(id, distances, head, adjacent, side_length) do
    d1 = distances[head][id]
    d2 = distances[adjacent][id]
    row = div(d1 - d2 + side_length - 1, 2)
    col = d1 - row
    {row, col}
  end

  defp orient({r, c}, {swap, negate_first, negate_second}) do
    one = if negate_first, do: -r, else: r
    two = if negate_second, do: -c, else: c
    if swap, do: {two, one}, else: {one, two}
  end

  defp place(position, orientation, {dx, dy}) do
    {a, b} = orient(position, orientation)
    {a + dx, b + dy}
  end
end

IO.puts("Phase one (test): #{Solution.check("input_test.txt")}")
IO.puts("Phase one: #{Solution.check("input.txt")}")

IO.puts(
  "Phase two (test): #{Solution.check_v2("input_test.txt", 7, %{1 => {11, 20}, 2 => {10, 22}, 3 => {12, 20}})}"
)

IO.puts(
  "Phase two: #{Solution.check_v2("input.txt", 2026, %{1 => {47, 30}, 2 => {29, 59}, 3 => {56, 35}})}"
)
