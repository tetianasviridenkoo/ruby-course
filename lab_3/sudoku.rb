# консольне судоку 4x4 (блоки 2x2)

INITIAL_BOARD = [
  [1, 0, 0, 4],
  [0, 0, 1, 0],
  [0, 3, 0, 0],
  [2, 0, 0, 3]
].freeze

def print_board(board)
  puts "\n  1 2   3 4"
  board.each_with_index do |row, r|
    puts "  +-------+-------+" if (r % 2).zero?
    left = row[0..1].map { |v| v.zero? ? "." : v.to_s }.join(" ")
    right = row[2..3].map { |v| v.zero? ? "." : v.to_s }.join(" ")
    puts "#{r + 1} | #{left} | #{right} |"
  end
  puts "  +-------+-------+\n"
end

def valid_move?(board, fixed, row, col, num)
  return [false, "Не можна змінювати початкове число."] if fixed[row][col]
  return [false, "Число має бути від 1 до 4."] unless (1..4).include?(num)

  # перевіряю рядок і стовпець
  4.times do |i|
    return [false, "Число вже є в цьому рядку."] if i != col && board[row][i] == num
    return [false, "Число вже є в цьому стовпці."] if i != row && board[i][col] == num
  end

  # перевіряємо блок 2x2
  box_r = (row / 2) * 2
  box_c = (col / 2) * 2
  (box_r...(box_r + 2)).each do |r|
    (box_c...(box_c + 2)).each do |c|
      next if r == row && c == col
      return [false, "Число вже є в цьому блоці 2x2."] if board[r][c] == num
    end
  end

  [true, nil]
end

def solved?(board)
  4.times do |r|
    4.times do |c|
      val = board[r][c]
      return false if val.zero?
      ok, = valid_move?(board, Array.new(4) { Array.new(4, false) }, r, c, val)
      return false unless ok
    end
  end
  true
end

def play_sudoku
  board = INITIAL_BOARD.map(&:dup)
  fixed = INITIAL_BOARD.map { |row| row.map { |v| !v.zero? } }
  moves = 0
  mistakes = 0

  puts "Судоку 4x4. Формат ходу: рядок стовпець число (наприклад: 1 2 3). Для виходу: q"

  loop do
    print_board(board)
    print "> "
    line = gets
    break if line.nil?

    input = line.strip.downcase
    if %w[q quit exit вихід].include?(input)
      puts "Гру завершено. Ходів: #{moves}, помилок: #{mistakes}."
      break
    end

    parts = input.split
    if parts.size != 3 || !parts.all? { |p| p.match?(/\A\d+\z/) }
      puts "Помилка введення: потрібно 3 числа (рядок, стовпець, число)."
      mistakes += 1
      next
    end

    row = parts[0].to_i - 1
    col = parts[1].to_i - 1
    num = parts[2].to_i

    unless (0..3).include?(row) && (0..3).include?(col)
      puts "Рядок і стовпець мають бути від 1 до 4."
      mistakes += 1
      next
    end

    ok, reason = valid_move?(board, fixed, row, col, num)
    unless ok
      puts "Невірний хід: #{reason}"
      mistakes += 1
      next
    end

    board[row][col] = num
    moves += 1

    if solved?(board)
      print_board(board)
      puts "Вітаю, поле заповнено правильно! Ходів: #{moves}, помилок: #{mistakes}."
      break
    end
  end
end

play_sudoku if __FILE__ == $PROGRAM_NAME

