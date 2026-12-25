CHOICES = { "камінь" => "Камінь", "ножиці" => "Ножиці", "папір" => "Папір" }.freeze
WIN_MAP = { "камінь" => "ножиці", "ножиці" => "папір", "папір" => "камінь" }.freeze

def play_rps
  stats = { rounds: 0, user: 0, comp: 0, draws: 0 }
  puts "Введіть камінь / ножиці / папір або вихід:"

  loop do
    print "> "
    line = gets
    break if line.nil?
    key = line.strip.downcase
    break if %w[вихід exit quit].include?(key)
    next puts("Некоректний вибір.") unless CHOICES.key?(key)

    comp = CHOICES.keys.sample
    puts "Вибір комп'ютера: #{CHOICES[comp]}"
    stats[:rounds] += 1

    if key == comp
      stats[:draws] += 1
      puts "Нічия!"
    elsif WIN_MAP[key] == comp
      stats[:user] += 1
      puts "Ви перемогли!"
    else
      stats[:comp] += 1
      puts "Комп'ютер переміг!"
    end

    puts "Раундів: #{stats[:rounds]} | Перемог: #{stats[:user]} | Поразок: #{stats[:comp]} | Нічиїх: #{stats[:draws]}"
  end
end

play_rps if __FILE__ == $PROGRAM_NAME
