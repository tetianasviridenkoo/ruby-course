module Battleship
  class Game
    def initialize
      @wins = 0
      @losses = 0
    end

    def run
      loop do
        print_menu
        print "> "
        line = gets
        break if line.nil?

        case line.strip
        when "1" then play_match
        when "2" then print_rules
        when "3" then break
        else puts "Оберіть пункт 1, 2 або 3."
        end
      end
      puts "Вихід. Статистика: перемог — #{@wins}, поразок — #{@losses}."
    end

    private

    def print_menu
      puts "\n=== МОРСЬКИЙ БІЙ ==="
      puts "1. Нова гра"
      puts "2. Правила"
      puts "3. Вихід"
      puts "Статистика: перемог — #{@wins}, поразок — #{@losses}"
    end

    def print_rules
      puts "\nПравила:"
      puts "- Поле 10×10 (стовпці A–J, рядки 1–10)."
      puts "- Флот: 1×4, 2×3, 3×2, 4×1 (без дотику навіть по діагоналі)."
      puts "- Позначки: ~ (невідомо), S (ваш корабель), X (влучання), · (промах)."
      puts "- Для виходу з партії під час ходу введіть q."
    end

    def play_match
      player_board = Board.new
      enemy_board = Board.new
      player_board.place_fleet_randomly
      enemy_board.place_fleet_randomly

      available_ai_shots = (0...GridHelper::SIZE).to_a.product((0...GridHelper::SIZE).to_a).shuffle

      puts "\nКораблі розставлено! Ваш хід."

      loop do
        print_boards(player_board, enemy_board)

        # хід гравця
        player_turn_done = false
        until player_turn_done
          print "Координата пострілу (A1..J10 або q): "
          input = gets
          return if input.nil?
          cmd = input.strip
          return if %w[q quit exit].include?(cmd.downcase)

          begin
            row, col = GridHelper.parse_coord(cmd)
            result = enemy_board.shoot_at(row, col)
            case result
            when :miss then puts "Промах (#{cmd.upcase})."
            when :hit  then puts "Влучання (#{cmd.upcase})!"
            when :sunk then puts "Корабель знищено (#{cmd.upcase})!"
            end
            player_turn_done = true
          rescue InvalidMoveError => e
            puts "Помилка: #{e.message}"
          end
        end

        if enemy_board.all_sunk?
          print_boards(player_board, enemy_board)
          puts "Вітаю! Ви знищили весь флот комп'ютера!"
          @wins += 1
          break
        end

        # хід комп'ютера без повторів.
        ai_r, ai_c = available_ai_shots.pop
        ai_result = player_board.shoot_at(ai_r, ai_c)
        coord_str = GridHelper.format_coord(ai_r, ai_c)
        case ai_result
        when :miss then puts "Комп'ютер промахнувся (#{coord_str})."
        when :hit  then puts "Комп'ютер влучив у ваш корабель (#{coord_str})!"
        when :sunk then puts "Комп'ютер знищив ваш корабель (#{coord_str})!"
        end

        if player_board.all_sunk?
          print_boards(player_board, enemy_board)
          puts "Поразка: комп'ютер знищив усі ваші кораблі."
          @losses += 1
          break
        end
      end
    end

    def print_boards(player_board, enemy_board)
      puts "\n--- ВАШЕ ПОЛЕ ---"
      puts player_board.render(reveal_ships: true)
      puts "\n--- ПОЛЕ СУПЕРНИКА ---"
      puts enemy_board.render(reveal_ships: false)
    end
  end
end
