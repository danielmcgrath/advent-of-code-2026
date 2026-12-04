defmodule Solution do
  def check(file, direction) do
    File.stream!(file)
    |> Stream.map(&String.trim/1)
    |> Stream.reject(&(&1 == ""))
    |> Enum.map(&String.to_integer/1)
    |> Enum.frequencies()
    |> Enum.sort_by(fn {_n, count} -> count end, direction)
    |> Enum.take(3)
    |> Enum.map(&elem(&1, 0))
    |> Enum.product()
  end
end

IO.puts("Phase one (test): #{Solution.check("input_test.txt", :desc)}")
IO.puts("Phase one: #{Solution.check("input.txt", :desc)}")
IO.puts("Phase two (test): #{Solution.check("input_test.txt", :asc)}")
IO.puts("Phase two: #{Solution.check("input.txt", :asc)}")
