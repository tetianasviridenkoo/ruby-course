RULES = {
  name: [
    ->(v) { (v.is_a?(String) && v.strip.length.between?(3, 30)) ? nil : "Ім'я має бути рядком від 3 до 30 символів" }
  ].freeze,
  age: [
    ->(v) { (v.is_a?(Integer) && !v.is_a?(FalseClass) && v.between?(18, 100)) ? nil : "Вік повинен бути від 18 до 100" }
  ].freeze,
  email: [
    ->(v) { (v.is_a?(String) && v.match?(/\A[^@\s]+@[^@\s]+\.[^@\s]+\z/)) ? nil : "Некоректний email" }
  ].freeze,
  password: [
    ->(v) { (v.is_a?(String) && v.length >= 8) ? nil : "Пароль має містити мінімум 8 символів" },
    ->(v) { (v.is_a?(String) && v.match?(/\d/)) ? nil : "Пароль має містити хоча б одну цифру" },
    ->(v) { (v.is_a?(String) && v.match?(/[A-ZА-ЯІЇЄҐ]/)) ? nil : "Пароль має містити хоча б одну велику літеру" }
  ].freeze
}.freeze

def create_min_length_validator(length)
  ->(value) do
    if value.is_a?(String) && value.length >= length
      nil
    else
      "Довжина має бути не менше #{length} символів"
    end
  end
end

def validate(value, rules)
  rules.each_with_object([]) do |rule, errors|
    msg = rule.call(value)
    errors << msg if msg
  end
end

def validate_user(user, validators)
  validators.each_with_object({}) do |(field, rules), report|
    report[field] = validate(user[field], rules)
  end
end

def process_users(users)
  return users.map(&:dup) unless block_given?

  users.map do |user|
    copy = user.dup
    yield(copy)
  end
end

# рroc для формування правил з урахуванням умовної валідації (вік < 21 -> обов'язковий parent_email)
build_user_validators = proc do |user|
  validators = RULES.transform_values(&:dup)
  age = user[:age]

  if age.is_a?(Integer) && age < 21
    email_rules = RULES[:email]
    validators[:parent_email] = [
      ->(v) { (v.is_a?(String) && !v.strip.empty?) ? nil : "Для користувачів молодше 21 року обов'язковий parent_email" },
      *email_rules
    ]
  end

  validators
end

if __FILE__ == $PROGRAM_NAME
  users = [
    { name: "Іван", age: 19, email: "ivan@example.com", password: "Password1", parent_email: nil },
    { name: "А", age: 15, email: "bad-email", password: "abc", parent_email: "wrong" },
    { name: "Олена Коваль", age: 25, email: "olena@example.com", password: "Secret12" }
  ].freeze

  #приклад власного правила через замикання
  min_bio_rule = create_min_length_validator(5)
  puts "Перевірка замиканням ('Ruby'): #{validate('Ruby', [min_bio_rule]).inspect}"

  # обробка користувачів через блок, оригінал не змінюється при уьому
  results = process_users(users) do |user|
    validators = build_user_validators.call(user)
    errors = validate_user(user, validators)
    { user: user, errors: errors }
  end

  results.each do |entry|
    puts "\nКористувач: #{entry[:user][:name]} (вік: #{entry[:user][:age]})"
    entry[:errors].each do |field, errs|
      puts "  #{field}: #{errs.empty? ? 'OK' : errs.join('; ')}"
    end
  end
end
