require_relative 'inventory'

file_path = ARGV[0] || File.expand_path('data/products.json', __dir__)

begin
  products = Inventory.load(file_path)
  total_kopecks = Inventory.total(products)
  puts format('%.2f грн.', total_kopecks / 100.0)
rescue Inventory::ReadError => e
  warn e.message
  exit 3
rescue Inventory::DataError => e
  warn e.message
  exit 2
end
