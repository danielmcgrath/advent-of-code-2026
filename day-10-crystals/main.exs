defmodule Solution do
  @directions %{
    up: %{offset: {-1, 0}},
    down: %{offset: {1, 0}},
    right: %{offset: {0, 1}},
    left: %{offset: {0, -1}}
  }

  def check(file, broadcast) do
    solver = if broadcast, do: &broadcast/1, else: &solve/1

    file
    |> parse()
    |> Enum.map(&positions/1)
    |> Enum.map(solver)
    |> Enum.product()
  end

  defp parse(file) do
    file
    |> File.read!()
    |> String.split("\n\n", trim: true)
    |> Enum.map(&parse_region/1)
  end

  defp parse_region(region) do
    for {row, r} <- region |> String.split("\n", trim: true) |> Enum.with_index(),
        {char, c} <- row |> String.graphemes() |> Enum.with_index(),
        into: %{},
        do: {{r, c}, char}
  end

  defp step({r, c} = pos, dir, grid) do
    {dr, dc} = @directions[dir].offset
    next = {r + dr, c + dc}
    tile = grid[next]
    if tile != "#", do: next, else: pos
  end

  defp move(state, dir, grid), do: Enum.map(state, &step(&1, dir, grid))
  defp done?(state, shelters), do: Enum.all?(state, &MapSet.member?(shelters, &1))

  defp shelter_distances(grid, shelters) do
    shelter_distances(grid, Map.new(shelters, &{&1, 0}), shelters, 0)
  end

  defp shelter_distances(grid, dists, frontier, depth) do
    if Enum.empty?(frontier) do
      dists
    else
      next =
        for {r, c} <- frontier,
            %{offset: {dr, dc}} <- Map.values(@directions),
            pos = {r + dr, c + dc},
            Map.get(grid, pos, "#") != "#",
            not Map.has_key?(dists, pos),
            into: MapSet.new(),
            do: pos

      dists = Map.merge(dists, Map.new(next, &{&1, depth + 1}))
      shelter_distances(grid, dists, next, depth + 1)
    end
  end

  defp estimate(state, dists) do
    state |> Enum.map(&dists[&1]) |> Enum.max()
  end

  defp broadcast({grid, robots, shelters}) do
    dists = shelter_distances(grid, shelters)
    queue = :gb_sets.singleton({estimate(robots, dists), 0, robots})
    broadcast(grid, shelters, dists, queue, MapSet.new())
  end

  defp broadcast(grid, shelters, dists, queue, seen) do
    {{_f, g, state}, queue} = :gb_sets.take_smallest(queue)

    cond do
      done?(state, shelters) ->
        g

      state in seen ->
        broadcast(grid, shelters, dists, queue, seen)

      true ->
        queue =
          for dir <- Map.keys(@directions),
              next = move(state, dir, grid),
              next not in seen,
              reduce: queue do
            acc -> :gb_sets.add({g + 1 + estimate(next, dists), g + 1, next}, acc)
          end

        broadcast(grid, shelters, dists, queue, MapSet.put(seen, state))
    end
  end

  defp positions(grid) do
    robots = for {pos, "@"} <- grid, do: pos
    shelters = for {pos, "S"} <- grid, into: MapSet.new(), do: pos
    {grid, robots, shelters}
  end

  defp distances(grid, start), do: distances(grid, [start], %{start => 0}, 0)
  defp distances(_grid, [], dist, _d), do: dist

  defp distances(grid, frontier, dist, d) do
    next =
      frontier
      |> Enum.flat_map(&paths(grid, &1))
      |> Enum.uniq()
      |> Enum.reject(&Map.has_key?(dist, &1))

    dist = Enum.reduce(next, dist, &Map.put(&2, &1, d + 1))
    distances(grid, next, dist, d + 1)
  end

  defp solve({grid, robots, shelters}) do
    shelters = Enum.with_index(shelters)

    robots
    |> Enum.map(&distances(grid, &1))
    |> Enum.reduce(%{0 => 0}, fn dist, states ->
      for {mask, cost} <- states,
          {s, j} <- shelters,
          Bitwise.band(mask, Bitwise.bsl(1, j)) == 0,
          d <- [dist[s]],
          d != nil,
          reduce: %{} do
        acc ->
          key = Bitwise.bor(mask, Bitwise.bsl(1, j))
          Map.update(acc, key, cost + d, &min(&1, cost + d))
      end
    end)
    |> Map.values()
    |> Enum.min()
  end

  defp paths(grid, {r, c}) do
    @directions
    |> Map.values()
    |> Enum.map(fn %{offset: {dr, dc}} ->
      {r + dr, c + dc}
    end)
    |> Enum.filter(fn {r, c} ->
      grid[{r, c}] not in ["#", nil]
    end)
  end
end

IO.inspect(Solution.check("input_test.txt", false), label: "Phase one (test)")
IO.inspect(Solution.check("input.txt", false), label: "Phase one")
IO.inspect(Solution.check("input_test.txt", true), label: "Phase two (test)")
IO.inspect(Solution.check("input.txt", true), label: "Phase two")
