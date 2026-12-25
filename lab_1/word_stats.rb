def word_stats(text)
  words = text.scan(/[[:alnum:]_'-]+/i)
  {
    count: words.size,
    longest: words.max_by(&:length) || "",
    unique: words.map(&:downcase).uniq.size
  }
end

if __FILE__ == $PROGRAM_NAME
  print "Введіть рядок тексту: "
  input = gets.to_s.strip
  input = "Ruby is fun and ruby is powerful" if input.empty?
  stats = word_stats(input)
  puts "#{stats[:count]} слів, найдовше: #{stats[:longest]}, унікальних: #{stats[:unique]}"
end
