class EventBus
  def initialize
    @subscribers = Hash.new { |hash, key| hash[key] = [] }
    @filters = Hash.new { |hash, key| hash[key] = [] }
    @middlewares = []
    @error_handler = nil
    @next_id = 0
    @metrics = {
      published: 0,
      handled: 0,
      errors: 0,
      rejected: 0
    }
  end

  def subscribe(event, &block)
    raise ArgumentError, "Потрібен блок обробника" unless block_given?

    id = next_subscriber_id
    @subscribers[event] << { id: id, handler: block }
    id
  end

  def unsubscribe(event, id)
    list = @subscribers[event]
    return false unless list

    before = list.size
    list.reject! { |entry| entry[:id] == id }
    list.size < before
  end

  def use(middleware)
    raise ArgumentError, "Middleware має бути Proc або Lambda" unless middleware.respond_to?(:call)

    @middlewares << middleware
    self
  end

  def add_filter(event, predicate)
    raise ArgumentError, "Фільтр має бути Lambda/Proc" unless predicate.respond_to?(:call)

    @filters[event] << predicate
    self
  end

  def on_error(&block)
    raise ArgumentError, "Потрібен блок обробника помилок" unless block_given?

    @error_handler = block
    self
  end

  def publish(event, payload = nil)
    @metrics[:published] += 1

    unless filters_pass?(event, payload)
      @metrics[:rejected] += 1
      return false
    end

    handlers = @subscribers.fetch(event, []).dup
    return true if handlers.empty?

    dispatch = lambda do |current_payload|
      handlers.each do |entry|
        begin
          entry[:handler].call(current_payload)
          @metrics[:handled] += 1
        rescue StandardError => e
          @metrics[:errors] += 1
          @error_handler&.call(event, e, entry[:id])
        end
      end
    end

    pipeline = build_middleware_chain(dispatch)
    pipeline.call(payload)
    true
  end

  def stats
    keys = %i[published handled errors rejected]
    keys.each_with_object({}) do |key, acc|
      acc[key] = @metrics.fetch(key, 0)
    end
  end

  private

  def next_subscriber_id
    @next_id += 1
  end

  def filters_pass?(event, payload)
    event_filters = @filters.fetch(event, [])
    event_filters.all? { |predicate| predicate.call(payload) }
  end

  def build_middleware_chain(final_handler)
    @middlewares.reverse.reduce(final_handler) do |next_step, mw|
      ->(data) { mw.call(data, next_step) }
    end
  end
end

def create_rate_limiter(limit)
  raise ArgumentError, "Ліміт має бути невід'ємним цілим числом" unless limit.is_a?(Integer) && limit >= 0

  used = 0
  ->(_payload) do
    return false if used >= limit

    used += 1
    true
  end
end

if __FILE__ == $PROGRAM_NAME
  bus = EventBus.new

  #Middleware (зберігають порядок виконання)
  bus.use(proc do |payload, next_handler|
    payload = payload.is_a?(Hash) ? payload.merge(step: "m1") : payload
    next_handler.call(payload)
  end)

  bus.use(->(payload, next_handler) do
    payload = payload.is_a?(Hash) ? payload.merge(text: payload[:text].to_s.strip) : payload
    next_handler.call(payload)
  end)

  # фільтр + замикання rate limiter
  limiter = create_rate_limiter(2)
  bus.add_filter(:message, ->(payload) { payload.is_a?(Hash) && !payload[:text].empty? })
  bus.add_filter(:message, limiter)

  # Обробка помилок
  bus.on_error do |event, error, sub_id|
    warn "[ERR] event=#{event} sub_id=#{sub_id} msg=#{error.message}"
  end

  #  Підписки
  id1 = bus.subscribe(:message) { |p| puts "Sub1: #{p[:text]}" }
  bus.subscribe(:message) { |_p| raise "збій у другому обробнику" }
  bus.subscribe(:message) { |p| puts "Sub3: #{p[:text].upcase}" }

  bus.publish(:message, { text: "  привіт  " })
  bus.publish(:message, { text: "   " })             # відхилено фільтром
  bus.publish(:message, { text: "друге" })
  bus.publish(:message, { text: "третє (ліміт)" })  # відхилено rate limiter

  bus.unsubscribe(:message, id1)
  puts "Статистика: #{bus.stats.inspect}"
end
