defmodule Solution do
  def check(file) do
    file
    |> parse()
    |> extend(1)
    |> password()
  end

  defp extend({str, start, pwlength}, stepcount) do
    if byte_size(str) >= start + pwlength - 1 do
      {str, start, pwlength}
    else
      segment = str |> String.slice(stepcount - 1, stepcount) |> String.reverse()
      extend({str <> segment, start, pwlength}, stepcount + 1)
    end
  end

  defp password({str, start, pwlength}) do
    String.slice(str, start - 1, pwlength)
  end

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
