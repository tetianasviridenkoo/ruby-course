# розрізаю пиріг на шматочки однакової площі і по 1 родзинці в кожному

def cut_cake(cake)
  lines = cake.strip.lines.map(&:chomp)
  rows = lines.size
  cols = lines[0].length

  # Збираю координати всіх родзинок
  raisins = []
  rows.times do |r|
    cols.times do |c|
      ch = lines[r][c]
      raisins << [r, c] if ch == 'o' || ch == 'о' || ch == 'O' || ch == 'О'
    end
  end

  n = raisins.size
  total_area = rows * cols
  piece_area = total_area / n

  # перебираю можливі розміри (h x w) шматка з площею piece_area
  # Сортую так, щоб спочатку пробували більшу ширину 
  shapes = []
  (1..piece_area).each do |h|
    next unless (piece_area % h).zero?
    w = piece_area / h
    shapes << [h, w] if h <= rows && w <= cols
  end
  shapes.sort_by! { |h, w| [-w, h] }

  used = Array.new(rows) { Array.new(cols, false) }
  pieces = []

  # для кожної родзинки шукаю прямокутник
  solve = lambda do |idx|
    if idx == n
      return pieces.map { |r1, c1, h, w| (r1...(r1 + h)).map { |r| lines[r][c1, w] } }
    end

    rr, cc = raisins[idx]

    shapes.each do |h, w|
      # верхній лівий кут може бути десь поруч з родзинкою
      r_start_min = [0, rr - h + 1].max
      r_start_max = [rows - h, rr].min
      c_start_min = [0, cc - w + 1].max
      c_start_max = [cols - w, cc].min

      (r_start_min..r_start_max).each do |r1|
        (c_start_min..c_start_max).each do |c1|
          next unless valid_piece?(lines, used, r1, c1, h, w, rr, cc)

          mark_used(used, r1, c1, h, w, true)
          pieces << [r1, c1, h, w]

          res = solve.call(idx + 1)
          return res if res

          pieces.pop
          mark_used(used, r1, c1, h, w, false)
        end
      end
    end

    nil
  end

  solve.call(0) || []
end

def valid_piece?(lines, used, r1, c1, h, w, rr, cc)
  raisin_count = 0

  (r1...(r1 + h)).each do |r|
    (c1...(c1 + w)).each do |c|
      return false if used[r][c]
      ch = lines[r][c]
      if ch == 'o' || ch == 'о' || ch == 'O' || ch == 'О'
        raisin_count += 1
        return false if raisin_count > 1
      end
    end
  end

  # превіряю що всередині точно ця родзинка
  r1 <= rr && rr < r1 + h && c1 <= cc && cc < c1 + w && raisin_count == 1
end

def mark_used(used, r1, c1, h, w, val)
  (r1...(r1 + h)).each do |r|
    (c1...(c1 + w)).each do |c|
      used[r][c] = val
    end
  end
end

if __FILE__ == $PROGRAM_NAME
  cake = <<~CAKE
    ........
    ..o.....
    ...o....
    ........
  CAKE

  result = cut_cake(cake)
  result.each_with_index do |piece, i|
    puts "--- Шматок #{i + 1} ---"
    puts piece.join("\n")
  end
end
