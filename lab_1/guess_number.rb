def play_game(range = 1..100)
  secret = rand(range)
  attempts = 0
  puts "Загадано число від #{range.first} до #{range.last}."

  loop do
    print "Число: "
    line = gets
    break if line.nil?
    raw = line.strip
    next puts("Введіть ціле число.") unless raw.match?(/\A-?\d+\z/)

    guess = raw.to_i
    attempts += 1
    if guess < secret then puts "більше"
    elsif guess > secret then puts "менше"
    else puts "вгадано! Спроб: #{attempts}"; break
    end
  end
end

play_game if __FILE__ == $PROGRAM_NAME
