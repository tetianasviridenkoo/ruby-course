module Battleship
  class Error < StandardError; end
  class InvalidMoveError < Error; end
  class PlacementError < Error; end
end
