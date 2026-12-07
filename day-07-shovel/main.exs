defmodule Solution do
  def check(file, target) do
    relations = parse(file)
    clusters = clusters(relations)

    known =
      relations
      |> anchors(clusters)
      |> settle(relations, clusters)
      |> solve_system(relations, clusters)

    {rep, {ox, oy}} = clusters[target]

    case known[rep] do
      nil -> nil
      {x, y} -> {x + ox, y + oy}
    end
  end

  defp clusters(relations) do
    links =
      relations
      |> Enum.flat_map(fn
        {:delta, s, r, {dx, dy}} -> [{r, {s, {dx, dy}}}, {s, {r, {-dx, -dy}}}]
        _ -> []
      end)
      |> Enum.group_by(&elem(&1, 0), &elem(&1, 1))

    relations
    |> Enum.flat_map(&names/1)
    |> Enum.uniq()
    |> Enum.reduce(%{}, fn name, assigned ->
      if Map.has_key?(assigned, name), do: assigned, else: spread(links, name, assigned)
    end)
  end

  defp spread(links, rep, assigned) do
    spread(links, rep, Map.put(assigned, rep, {rep, {0, 0}}), [rep])
  end

  defp spread(_links, _rep, assigned, []), do: assigned

  defp spread(links, rep, assigned, frontier) do
    {assigned, next} =
      for name <- frontier,
          {other, {dx, dy}} <- Map.get(links, name, []),
          reduce: {assigned, []} do
        {acc, next} ->
          if Map.has_key?(acc, other) do
            {acc, next}
          else
            {_rep, {ox, oy}} = acc[name]
            {Map.put(acc, other, {rep, {ox + dx, oy + dy}}), [other | next]}
          end
      end

    spread(links, rep, assigned, next)
  end

  defp anchors(relations, clusters) do
    for {:at, loc, {x, y}} <- relations, into: %{} do
      {rep, {ox, oy}} = clusters[loc]
      {rep, {x - ox, y - oy}}
    end
  end

  defp settle(known, relations, clusters) do
    updated =
      for {:between, s, a, b} <- relations, reduce: known do
        acc ->
          case solve_between(s, a, b, clusters, acc) do
            nil -> acc
            {rep, pos} -> Map.put(acc, rep, pos)
          end
      end

    if map_size(updated) == map_size(known),
      do: known,
      else: settle(updated, relations, clusters)
  end

  defp solve_between(s, a, b, clusters, known) do
    terms = [{s, 2}, {a, -1}, {b, -1}]

    unknown_reps =
      terms
      |> Enum.map(fn {name, _weight} -> elem(clusters[name], 0) end)
      |> Enum.uniq()
      |> Enum.reject(&Map.has_key?(known, &1))

    case unknown_reps do
      [u] ->
        {c, kx, ky} =
          Enum.reduce(terms, {0, 0, 0}, fn {name, w}, {c, kx, ky} ->
            {rep, {ox, oy}} = clusters[name]

            if rep == u do
              {c + w, kx + w * ox, ky + w * oy}
            else
              {px, py} = known[rep]
              {c, kx + w * (px + ox), ky + w * (py + oy)}
            end
          end)

        if c == 0,
          do: nil,
          else: {u, {Integer.floor_div(-kx, c), Integer.floor_div(-ky, c)}}

      _ ->
        nil
    end
  end

  defp solve_system(known, relations, clusters) do
    equations =
      for {:between, s, a, b} <- relations,
          eq = between_equation(s, a, b, clusters, known),
          map_size(elem(eq, 0)) > 0,
          do: eq

    equations
    |> eliminate([])
    |> Enum.reduce(known, fn {coefs, kx, ky}, acc ->
      case Map.to_list(coefs) do
        [{rep, {1, 1}}] -> Map.put(acc, rep, {to_int(rneg(kx)), to_int(rneg(ky))})
        _ -> acc
      end
    end)
  end

  defp between_equation(s, a, b, clusters, known) do
    {coefs, kx, ky} =
      Enum.reduce([{s, 2}, {a, -1}, {b, -1}], {%{}, 0, 0}, fn {name, w}, {coefs, kx, ky} ->
        {rep, {ox, oy}} = clusters[name]

        case known[rep] do
          nil -> {Map.update(coefs, rep, w, &(&1 + w)), kx + w * ox, ky + w * oy}
          {px, py} -> {coefs, kx + w * (px + ox), ky + w * (py + oy)}
        end
      end)

    coefs =
      for {rep, c} <- coefs, c != 0, into: %{}, do: {rep, q(c)}

    {coefs, q(kx), q(ky)}
  end

  defp eliminate([], solved), do: solved

  defp eliminate([{coefs, _kx, _ky} = row | rest], solved) do
    case Enum.at(Map.to_list(coefs), 0) do
      nil ->
        eliminate(rest, solved)

      {var, c} ->
        pivot = scale(row, rdiv({1, 1}, c))
        rest = Enum.map(rest, &cancel(&1, var, pivot))
        solved = Enum.map(solved, &cancel(&1, var, pivot))
        eliminate(rest, [pivot | solved])
    end
  end

  defp cancel({coefs, _, _} = row, var, pivot) do
    case coefs[var] do
      nil -> row
      k -> subtract(row, scale(pivot, k))
    end
  end

  defp scale({coefs, kx, ky}, f) do
    {Map.new(coefs, fn {r, c} -> {r, rmul(c, f)} end), rmul(kx, f), rmul(ky, f)}
  end

  defp subtract({c1, x1, y1}, {c2, x2, y2}) do
    coefs =
      c1
      |> Map.merge(Map.new(c2, fn {r, c} -> {r, rneg(c)} end), fn _r, a, b -> radd(a, b) end)
      |> Map.reject(fn {_r, c} -> zero?(c) end)

    {coefs, radd(x1, rneg(x2)), radd(y1, rneg(y2))}
  end

  defp q(n), do: {n, 1}

  defp rnorm({n, d}) do
    g = Integer.gcd(n, d)
    sign = if d < 0, do: -1, else: 1
    {sign * div(n, g), sign * div(d, g)}
  end

  defp radd({a, b}, {c, d}), do: rnorm({a * d + c * b, b * d})
  defp rmul({a, b}, {c, d}), do: rnorm({a * c, b * d})
  defp rdiv({a, b}, {c, d}), do: rnorm({a * d, b * c})
  defp rneg({a, b}), do: {-a, b}
  defp zero?({n, _d}), do: n == 0

  defp to_int({n, 1}), do: n
  defp to_int({n, d}), do: Integer.floor_div(n, d)

  defp parse(file) do
    file
    |> File.read!()
    |> String.split("\n", trim: true)
    |> Enum.map(fn line ->
      [loc, rest] = line |> String.trim() |> String.split(" is ")

      case rest do
        "at " <> coords ->
          [x, y] = coords |> String.split(",") |> Enum.map(&String.to_integer/1)
          {:at, loc, {x, y}}

        "between " <> pair ->
          [a, b] = String.split(pair, " and ")
          {:between, loc, a, b}

        _ ->
          [deltas, reference] = String.split(rest, " from ")
          [dx, dy] = deltas |> String.split(",") |> Enum.map(&String.to_integer/1)
          {:delta, loc, reference, {dx, dy}}
      end
    end)
  end

  defp names({:at, loc, _point}), do: [loc]
  defp names({:between, loc, a, b}), do: [loc, a, b]
  defp names({:delta, loc, reference, _offset}), do: [loc, reference]
end

IO.inspect(Solution.check("input_test.txt", "SHOVEL"), label: "Phase one (test)")
IO.inspect(Solution.check("input.txt", "SHOVEL"), label: "Phase one")
IO.inspect(Solution.check("input.txt", "X"), label: "Phase two")
