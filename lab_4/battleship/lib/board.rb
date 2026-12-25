module Battleship
  module GridHelper
    SIZE = 10
    FLEET_SIZES = [4, 3, 3, 2, 2, 2, 1, 1, 1, 1].freeze
    COL_LETTERS = ("A".."J").to_a.freeze

    def self.parse_coord(input)
      str = input.to_s.strip.upcase
      match = str.match(/\A([A-J])(10|[1-9])\z/)
      raise InvalidMoveError, "Координата має бути у форматі A1..J10 (наприклад, B5)." unless match

      col = COL_LETTERS.index(match[1])
      row = match[2].to_i - 1
      [row, col]
    end

    def self.format_coord(row, col)
      "#{COL_LETTERS[col]}#{row + 1}"
    end
  end

  class Board
    attr_reader :ships, :shots

    def initialize
      @ships = []
      @shots = Array.new(GridHelper::SIZE) { Array.new(GridHelper::SIZE, :unknown) }
    end

    def place_fleet_randomly
      @ships = []
      @shots = Array.new(GridHelper::SIZE) { Array.new(GridHelper::SIZE, :unknown) }

      GridHelper::FLEET_SIZES.each do |size|
        placed = false
        1000.times do
          orientation = [:h, :v].sample
          max_r = orientation == :v ? GridHelper::SIZE - size : GridHelper::SIZE - 1
          max_c = orientation == :h ? GridHelper::SIZE - size : GridHelper::SIZE - 1

          r0 = rand(0..max_r)
          c0 = rand(0..max_c)
          coords = (0...size).map do |i|
            orientation == :v ? [r0 + i, c0] : [r0, c0 + i]
          end

          next unless can_place?(coords)

          ship = Ship.new(size)
          ship.place(coords)
          @ships << ship
          placed = true
          break
        end
        raise "Не вдалося розставити флот." unless placed
      end
    end

    def shoot_at(row, col)
      unless in_bounds?(row, col)
        raise InvalidMoveError, "Координата виходить за межі поля 10×10."
      end

      if @shots[row][col] != :unknown
        raise InvalidMoveError, "У клітинку #{GridHelper.format_coord(row, col)} вже стріляли."
      end

      ship = ship_at(row, col)
      if ship
        ship.register_hit(row, col)
        @shots[row][col] = :hit
        ship.sunk? ? :sunk : :hit
      else
        @shots[row][col] = :miss
        :miss
      end
    end

    def all_sunk?
      !@ships.empty? && @ships.all?(&:sunk?)
    end

    def render(reveal_ships: false)
      header = "    " + GridHelper::COL_LETTERS.join(" ")
      lines = [header]

      GridHelper::SIZE.times do |r|
        row_label = format("%2d", r + 1)
        cells = GridHelper::SIZE.times.map do |c|
          case @shots[r][c]
          when :hit then "X"
          when :miss then "·"
          else
            (reveal_ships && ship_at(r, c)) ? "S" : "~"
          end
        end
        lines << "#{row_label}  #{cells.join(' ')}"
      end

      lines.join("\n")
    end

    private

    def in_bounds?(row, col)
      row.between?(0, GridHelper::SIZE - 1) && col.between?(0, GridHelper::SIZE - 1)
    end

    def ship_at(row, col)
      @ships.find { |s| s.cells.include?([row, col]) }
    end

    def can_place?(coords)
      occupied = @ships.flat_map(&:cells)

      coords.all? do |r, c|
        next false unless in_bounds?(r, c)

        # перевіряю саму клітинку і всіх сусідів включно з діагоналями
        (-1..1).all? do |dr|
          (-1..1).all? do |dc|
            !occupied.include?([r + dr, c + dc])
          end
        end
      end
    end
  end
end
