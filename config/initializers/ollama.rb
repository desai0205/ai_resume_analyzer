Rails.application.config.ollama = ActiveSupport::OrderedOptions.new
Rails.application.config.ollama.url = ENV.fetch("OLLAMA_URL", "http://localhost:11434")
Rails.application.config.ollama.model = ENV.fetch("OLLAMA_MODEL", "llama3.2:1b")
Rails.application.config.ollama.read_timeout = ENV.fetch("OLLAMA_READ_TIMEOUT", 900).to_i
