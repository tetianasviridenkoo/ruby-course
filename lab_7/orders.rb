DISCOUNTS = {
  over_1000: ->(order) { order[:amount] > 1000 ? 0.10 : 0.0 },
  books:     ->(order) { order[:category] == :books ? 0.05 : 0.0 },
  electronics: ->(order) { order[:category] == :electronics ? 0.15 : 0.0 }
}.freeze

def filter_orders(orders)
  return orders.dup unless block_given?

  orders.select { |order| yield(order) }
end

def apply_discount(order, rule)
  rate = rule.call(order).to_f
  rate = 0.0 if rate.negative?
  rate = 1.0 if rate > 1.0

  new_amount = (order[:amount] * (1.0 - rate)).round(2)
  order.merge(amount: new_amount)
end

def process_orders(orders, operation)
  orders.map { |order| operation.call(order) }
end

def order_stats(orders)
  total_count = orders.size
  paid_orders = orders.select { |o| o[:status] == :paid }
  paid_count = paid_orders.size
  paid_amounts = paid_orders.map { |o| o[:amount] }
  paid_total = paid_amounts.reduce(0.0) { |acc, val| acc + val }
  paid_avg = paid_count.zero? ? 0.0 : (paid_total / paid_count).round(2)

  {
    total_count: total_count,
    paid_count: paid_count,
    paid_total: paid_total.round(2),
    paid_avg: paid_avg
  }
end

if __FILE__ == $PROGRAM_NAME
  orders = [
    { id: 1, customer: "Олена",  amount: 1500.0, status: :paid,      category: :electronics },
    { id: 2, customer: "Максим", amount: 600.0,  status: :paid,      category: :books },
    { id: 3, customer: "Ірина",  amount: 1200.0, status: :pending,   category: :clothing },
    { id: 4, customer: "Денис",  amount: 400.0,  status: :cancelled, category: :books },
    { id: 5, customer: "Софія",  amount: 2200.0, status: :paid,      category: :clothing }
  ].freeze

  # фільтрація через блок
  paid_only = filter_orders(orders) { |o| o[:status] == :paid }

  # застосування Lambda-знижок. початковий масив не змінюється
  discounted = orders.map do |o|
    o = apply_discount(o, DISCOUNTS[:over_1000])
    o = apply_discount(o, DISCOUNTS[:books])
    apply_discount(o, DISCOUNTS[:electronics])
  end

  # обробка через Proc
  format_order = proc do |o|
    format("#%d | %-6s | %-11s | %-9s | %.2f грн", o[:id], o[:customer], o[:category], o[:status], o[:amount])
  end

  puts "Усі замовлення (оригінал не змінено):"
  puts process_orders(orders, format_order)

  puts "\nОплачені замовлення:"
  puts process_orders(paid_only, format_order)

  puts "\nПісля знижок:"
  puts process_orders(discounted, format_order)

  # статистика
  stats = order_stats(orders)
  puts "\nСтатистика:"
  puts "Усього: #{stats[:total_count]}, оплачених: #{stats[:paid_count]}, " \
       "сума оплачених: #{stats[:paid_total]} грн, середня: #{stats[:paid_avg]} грн"
end
