require "json"
require "date"

CATEGORIES = %w[food transport study entertainment other].freeze
STORAGE_PATH = File.join(__dir__, "expenses.json").freeze

class AppError < StandardError; end

def valid_date?(s)
  return false unless s.is_a?(String) && s.match?(/\A\d{4}-\d{2}-\d{2}\z/)
  y, m, d = s.split("-").map(&:to_i)
  Date.valid_date?(y, m, d)
end

def fmt_uah(kop) = format("%.2f грн", kop / 100.0)
def ask(q) = (print(q); (gets&.strip))

def check_record!(h, require_id: true)
  raise AppError, "очікується об'єкт" unless h.is_a?(Hash)
  raise AppError, "некоректний id" if require_id && !(h["id"].is_a?(Integer) && h["id"] > 0)
  raise AppError, "дата YYYY-MM-DD" unless valid_date?(h["date"])
  raise AppError, "сума > 0" unless h["amount_in_kopecks"].is_a?(Integer) && h["amount_in_kopecks"] > 0
  raise AppError, "категорія" unless CATEGORIES.include?(h["category"])
  desc = h["description"].to_s.strip
  raise AppError, "опис 1..200" if desc.empty? || desc.length > 200
  { "id" => h["id"], "date" => h["date"], "amount_in_kopecks" => h["amount_in_kopecks"],
    "category" => h["category"], "description" => desc }
end

def load_data(path)
  return [] unless File.exist?(path)
  raw = File.read(path, encoding: "UTF-8")
  raise AppError, "файл порожній" if raw.strip.empty?
  arr = JSON.parse(raw)
  raise AppError, "очікується масив" unless arr.is_a?(Array)
  arr.map { |e| check_record!(e, require_id: true) }
rescue JSON::ParserError => e
  raise AppError, "битий JSON: #{e.message}"
end

def save_data(path, list)
  File.write(path, JSON.pretty_generate(list) + "\n", encoding: "UTF-8")
rescue SystemCallError, JSON::GeneratorError => e
  raise AppError, "не вдалося зберегти: #{e.message}"
end

def mutate_and_save(list, path)
  backup = list.map(&:dup)
  yield
  save_data(path, list)
rescue AppError => e
  list.replace(backup)
  puts "Помилка збереження (#{e.message}). Стан відкочено."
  false
end

def print_table(list)
  return puts("Записів немає.") if list.empty?
  puts format("%-4s | %-10s | %-12s | %-13s | %s", "ID", "Дата", "Сума", "Категорія", "Опис")
  puts "-" * 78
  list.sort_by { |e| [e["date"], e["id"]] }.each do |e|
    puts format("%-4d | %-10s | %12s | %-13s | %s",
                e["id"], e["date"], fmt_uah(e["amount_in_kopecks"]), e["category"], e["description"][0, 35])
  end
end

def add_expense(list, path)
  date = ask("Дата (YYYY-MM-DD): "); return unless date && valid_date?(date)
  kop = ask("Копійок: "); return unless kop&.match?(/\A\d+\z/) && kop.to_i > 0
  cat = ask("Категорія (#{CATEGORIES.join('/')}): "); return unless cat && CATEGORIES.include?(cat)
  desc = ask("Опис: ").to_s.strip; return if desc.empty? || desc.length > 200

  id = (list.map { |e| e["id"] }.max || 0) + 1
  ok = mutate_and_save(list, path) do
    list << { "id" => id, "date" => date, "amount_in_kopecks" => kop.to_i, "category" => cat, "description" => desc }
  end
  puts "Додано ##{id}." if ok
rescue NoMethodError
end

def filter_expenses(list)
  cat = ask("Категорія (або Enter): ")
  cat = nil if cat.nil? || cat.empty?
  return puts("Невірна категорія.") if cat && !CATEGORIES.include?(cat)

  d1 = ask("Від (YYYY-MM-DD або Enter): "); d1 = nil if d1&.empty?
  d2 = ask("До (YYYY-MM-DD або Enter): "); d2 = nil if d2&.empty?
  if (d1 && !valid_date?(d1)) || (d2 && !valid_date?(d2)) || (d1 && d2 && Date.parse(d1) > Date.parse(d2))
    return puts("Некоректний період.")
  end

  res = list.select { |e| (!cat || e["category"] == cat) && (!d1 || e["date"] >= d1) && (!d2 || e["date"] <= d2) }
  print_table(res)
end

def delete_expense(list, path)
  id_s = ask("ID: "); return unless id_s&.match?(/\A\d+\z/)
  idx = list.find_index { |e| e["id"] == id_s.to_i }
  return puts("Не знайдено.") unless idx
  return puts("Скасовано.") unless %w[y yes так].include?(ask("Підтвердити (y/n)? ").to_s.downcase)

  ok = mutate_and_save(list, path) { list.delete_at(idx) }
  puts "Видалено." if ok
end

def show_stats(list)
  puts "Разом: #{fmt_uah(list.sum { |e| e["amount_in_kopecks"] })}"
  CATEGORIES.each { |c| puts "  #{c}: #{fmt_uah(list.select { |e| e["category"] == c }.sum { |e| e["amount_in_kopecks"] })}" }

  if list.any?
    mx = list.map { |e| e["amount_in_kopecks"] }.max
    puts "Максимум (#{fmt_uah(mx)}):"
    list.select { |e| e["amount_in_kopecks"] == mx }.each { |e| puts "  ##{e["id"]} #{e["date"]} #{e["description"]}" }
  end

  d1 = ask("Період від: "); d2 = ask("Період до: ")
  return puts("Некоректний період.") unless valid_date?(d1) && valid_date?(d2) && Date.parse(d1) <= Date.parse(d2)
  sub = list.select { |e| e["date"] >= d1 && e["date"] <= d2 }
  puts sub.empty? ? "За період порожньо. Сума: 0.00 грн" : "Сума за період: #{fmt_uah(sub.sum { |e| e["amount_in_kopecks"] })}"
end

def import_json(list, path)
  p = ask("Шлях до JSON: "); return unless p && File.exist?(p)
  arr = JSON.parse(File.read(p, encoding: "UTF-8"))
  raise AppError, "очікується масив" unless arr.is_a?(Array)
  items = arr.map { |e| check_record!(e, require_id: false) }

  max_id = list.map { |e| e["id"] }.max || 0
  ok = mutate_and_save(list, path) do
    items.each { |e| list << e.merge("id" => (max_id += 1)) }
  end
  puts "Імпортовано: #{items.size}" if ok
rescue JSON::ParserError, AppError, SystemCallError => e
  puts "Помилка імпорту: #{e.message}"
end

begin
  list = load_data(STORAGE_PATH)
rescue AppError => e
  warn "Помилка завантаження #{STORAGE_PATH}: #{e.message}"
  exit 1
end

loop do
  puts "\n1.Додати  2.Усі  3.Фільтр  4.Видалити  5.Статистика  6.Імпорт  7.Вихід"
  case ask("> ")
  when "1" then add_expense(list, STORAGE_PATH)
  when "2" then print_table(list)
  when "3" then filter_expenses(list)
  when "4" then delete_expense(list, STORAGE_PATH)
  when "5" then show_stats(list)
  when "6" then import_json(list, STORAGE_PATH)
  when "7" then break
  else puts "Невірна команда."
  end
end
