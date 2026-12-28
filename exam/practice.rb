class Node
  attr_accessor :value, :next_node

  def initialize(value, next_node = nil)
    @value = value
    @next_node = next_node
  end
end

class LinkedList
  def initialize
    @head = nil
  end

  # додавання в кінець
  def append(value)
    node = Node.new(value)
    if @head.nil?
      @head = node
    else
      current = @head
      current = current.next_node while current.next_node
      current.next_node = node
    end
    self
  end

  # пошук за значенням
  def find(value)
    current = @head
    until current.nil?
      return current if current.value == value
      current = current.next_node
    end
    nil
  end

  # видалення першого вузла зі значенням value
  def remove(value)
    return false if @head.nil?

    if @head.value == value
      @head = @head.next_node
      return true
    end

    current = @head
    while current.next_node
      if current.next_node.value == value
        current.next_node = current.next_node.next_node
        return true
      end
      current = current.next_node
    end
    false
  end

  def to_s
    values = []
    current = @head
    while current
      values << current.value
      current = current.next_node
    end
    values.join(" -> ")
  end
end

list = LinkedList.new
list.append(1).append(2).append(3)
puts list          # 1 -> 2 -> 3
puts list.find(2)&.value # 2
list.remove(2)
puts list          # 1 -> 3
