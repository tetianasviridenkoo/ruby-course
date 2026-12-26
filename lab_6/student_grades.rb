require "csv"

CSV_PATH = File.join(__dir__, "grades.csv").freeze
REPORT_PATH = File.join(__dir__, "report.txt").freeze

class DataError < StandardError; end

def ask(prompt)
  print prompt
  gets&.strip
end

def valid_grade?(val)
  val.is_a?(Integer) && val.between?(0, 100)
end

def parse_grade_str(str)
  return nil unless str&.match?(/\A\d+\z/)
  num = str.to_i
  valid_grade?(num) ? num : nil
end

def load_records(path = CSV_PATH)
  return [] unless File.exist?(path)

  content = File.read(path, encoding: "UTF-8")
  return [] if content.strip.empty?

  table = CSV.parse(content, headers: true)
  unless table.headers && %w[name subject grade].all? { |h| table.headers.include?(h) }
    raise DataError, "Некоректні заголовки CSV (очікується name,subject,grade)."
  end

  records = []
  table.each_with_index do |row, idx|
    line_num = idx + 2
    name = row["name"].to_s.strip
    subject = row["subject"].to_s.strip
    grade_raw = row["grade"].to_s.strip

    raise DataError, "Рядок #{line_num}: порожнє ім'я або предмет." if name.empty? || subject.empty?
    raise DataError, "Рядок #{line_num}: оцінка має бути числом від 0 до 100." unless grade_raw.match?(/\A\d+\z/)

    grade = grade_raw.to_i
    raise DataError, "Рядок #{line_num}: оцінка поза межами 0..100." unless valid_grade?(grade)

    records << { name: name, subject: subject, grade: grade }
  end
  records
rescue CSV::MalformedCSVError => e
  raise DataError, "Помилка формату CSV: #{e.message}"
end

def save_records(records, path = CSV_PATH)
  CSV.open(path, "w", encoding: "UTF-8", write_headers: true, headers: %w[name subject grade]) do |csv|
    records.each { |r| csv << [r[:name], r[:subject], r[:grade]] }
  end
  true
rescue SystemCallError, CSV::Error => e
  warn "Не вдалося зберегти CSV: #{e.message}"
  false
end

def student_averages(records)
  records.group_by { |r| r[:name] }.transform_values do |list|
    (list.sum { |r| r[:grade] }.to_f / list.size).round(2)
  end
end

def subject_averages(records)
  records.group_by { |r| r[:subject] }.transform_values do |list|
    (list.sum { |r| r[:grade] }.to_f / list.size).round(2)
  end
end

def print_all(records)
  return puts("Записів немає.") if records.empty?

  puts format("\n%-4s | %-15s | %-15s | %s", "#", "Студент", "Предмет", "Оцінка")
  puts "-" * 50
  records.each_with_index do |r, i|
    puts format("%-4d | %-15s | %-15s | %d", i + 1, r[:name], r[:subject], r[:grade])
  end
end

def add_record(records)
  name = ask("Ім'я студента: ")
  subject = ask("Предмет: ")
  grade = parse_grade_str(ask("Оцінка (0..100): "))

  if name.to_s.empty? || subject.to_s.empty? || grade.nil?
    return puts("Помилка: перевірте ім'я, предмет та оцінку (0..100).")
  end

  backup = records.map(&:dup)
  records << { name: name, subject: subject, grade: grade }
  if save_records(records)
    puts "Оцінку додано."
  else
    records.replace(backup)
  end
end

def edit_record(records)
  return puts("Записів немає.") if records.empty?
  print_all(records)

  idx_str = ask("\nНомер запису для редагування: ")
  return puts("Некоректний номер.") unless idx_str&.match?(/\A\d+\z/)
  idx = idx_str.to_i - 1
  return puts("Запис не знайдено.") unless idx.between?(0, records.size - 1)

  current = records[idx]
  name = ask("Нове ім'я (#{current[:name]}): ")
  name = current[:name] if name.nil? || name.empty?

  subject = ask("Новий предмет (#{current[:subject]}): ")
  subject = current[:subject] if subject.nil? || subject.empty?

  grade_input = ask("Нова оцінка (#{current[:grade]}, 0..100): ")
  grade = grade_input.nil? || grade_input.empty? ? current[:grade] : parse_grade_str(grade_input)
  return puts("Помилка: оцінка має бути від 0 до 100.") if grade.nil?

  backup = records.map(&:dup)
  records[idx] = { name: name, subject: subject, grade: grade }
  if save_records(records)
    puts "Запис оновлено."
  else
    records.replace(backup)
  end
end

def delete_record(records)
  return puts("Записів немає.") if records.empty?
  print_all(records)

  idx_str = ask("\nНомер запису для видалення: ")
  return puts("Некоректний номер.") unless idx_str&.match?(/\A\d+\z/)
  idx = idx_str.to_i - 1
  return puts("Запис не знайдено.") unless idx.between?(0, records.size - 1)

  backup = records.map(&:dup)
  removed = records.delete_at(idx)
  if save_records(records)
    puts "Видалено: #{removed[:name]} — #{removed[:subject]} (#{removed[:grade]})."
  else
    records.replace(backup)
  end
end

def search_student(records)
  query = ask("Введіть ім'я для пошуку: ").to_s.downcase
  return puts("Порожній запит.") if query.empty?

  matches = records.select { |r| r[:name].downcase.include?(query) }
  if matches.empty?
    puts "Студента не знайдено."
  else
    print_all(matches)
    student_averages(matches).each { |name, avg| puts "Середній бал #{name}: #{avg}" }
  end
end

def build_report(records)
  lines = ["ЗВІТ З УСПІШНОСТІ СТУДЕНТІВ", "=" * 35]
  if records.empty?
    lines << "Дані відсутні."
    return lines.join("\n")
  end

  st_avg = student_averages(records)
  sub_avg = subject_averages(records)

  lines << "\nСередній бал студентів:"
  st_avg.sort_by { |name, _| name }.each { |name, avg| lines << "  #{name}: #{avg}" }

  max_val = st_avg.values.max
  min_val = st_avg.values.min
  best = st_avg.select { |_, v| v == max_val }.keys
  worst = st_avg.select { |_, v| v == min_val }.keys

  lines << "\nНайвищий середній бал (#{max_val}): #{best.join(', ')}"
  lines << "Найнижчий середній бал (#{min_val}): #{worst.join(', ')}"

  lines << "\nСередній бал за предметами:"
  sub_avg.sort_by { |subj, _| subj }.each { |subj, avg| lines << "  #{subj}: #{avg}" }

  lines.join("\n")
end

def save_report(records)
  report_text = build_report(records)
  File.write(REPORT_PATH, report_text + "\n", encoding: "UTF-8")
  puts "\n#{report_text}\n\nЗвіт збережено у #{REPORT_PATH}"
rescue SystemCallError => e
  warn "Помилка запису звіту: #{e.message}"
end

def run_app
  records = begin
    load_records(CSV_PATH)
  rescue DataError => e
    warn "Помилка читання #{CSV_PATH}: #{e.message}"
    return
  rescue SystemCallError => e
    warn "Системна помилка доступу до файлу: #{e.message}"
    return
  end

  loop do
    puts "\n=== АНАЛІЗ УСПІШНОСТІ СТУДЕНТІВ ==="
    puts "1. Усі студенти та оцінки"
    puts "2. Додати оцінку"
    puts "3. Редагувати оцінку"
    puts "4. Видалити оцінку"
    puts "5. Пошук студента за іменем"
    puts "6. Статистика та зберегти report.txt"
    puts "7. Вихід"

    case ask("> ")
    when "1" then print_all(records)
    when "2" then add_record(records)
    when "3" then edit_record(records)
    when "4" then delete_record(records)
    when "5" then search_student(records)
    when "6" then save_report(records)
    when "7" then break
    else puts "Невірний пункт меню."
    end
  end
end

run_app if __FILE__ == $PROGRAM_NAME
