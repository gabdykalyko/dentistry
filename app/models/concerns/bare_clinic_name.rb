# frozen_string_literal: true

# A clinic's name for a sentence that already says the word: «клиника «Алма
# Дент»», not «клиника «Клиника «Алма Дент»»».
module BareClinicName
  # Kept whole when what follows reads only with it («Клиника на Абая»).
  NAME_PREFIX = /\A(?i:(?:стоматологическая\s+)?клиника)\s+(?=[«"“[:upper:][:digit:]])/

  def bare_name
    name.to_s.strip.sub(NAME_PREFIX, '').sub(/\A[«"“]([^«»"“”]+)[»"”]\z/, '\1')
  end
end
