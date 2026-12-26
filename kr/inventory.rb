require 'json'

module Inventory
  class Error < StandardError; end
  class ReadError < Error; end
  class DataError < Error; end

  def self.load(path)
    content = File.read(path, encoding: 'UTF-8')
    data = JSON.parse(content)

    unless data.is_a?(Array)
      raise DataError, 'Кореневий елемент у файлі має бути масивом'
    end

    data.each_with_index do |item, index|
      record_num = index + 1

      unless item.is_a?(Hash)
        raise DataError, "Запис №#{record_num}: очікується об'єкт (Hash)"
      end

      name = item['name']
      unless name.is_a?(String) && !name.strip.empty?
        raise DataError, "Запис №#{record_num}: поле 'name' має бути непорожнім рядком"
      end

      price = item['price_in_kopecks']
      unless price.is_a?(Integer) && price >= 0
        raise DataError, "Запис №#{record_num}: поле 'price_in_kopecks' має бути невід'ємним цілим числом"
      end

      qty = item['quantity']
      unless qty.is_a?(Integer) && qty >= 0
        raise DataError, "Запис №#{record_num}: поле 'quantity' має бути невід'ємним цілим числом"
      end
    end

    data
  rescue Errno::ENOENT => e
    raise ReadError, "Не вдалося знайти файл '#{path}': #{e.message}"
  rescue JSON::ParserError => e
    raise DataError, "Помилка синтаксису JSON у файлі '#{path}': #{e.message}"
  end

  def self.total(products)
    products.reduce(0) do |sum, item|
      sum + item['price_in_kopecks'] * item['quantity']
    end
  end
end
