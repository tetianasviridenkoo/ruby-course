module Battleship
  class Ship
    attr_reader :size, :hits, :cells

    def initialize(size)
      @size = size
      @cells = []
      @hits = []
    end

    def place(coords)
      @cells = coords.dup
      @hits = []
    end

    def hit?(row, col)
      @hits.include?([row, col])
    end

    def register_hit(row, col)
      return false unless @cells.include?([row, col])
      return false if hit?(row, col)

      @hits << [row, col]
      true
    end

    def sunk?
      @cells.size == @size && @hits.size == @size
    end
  end
end
