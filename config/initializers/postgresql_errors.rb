# frozen_string_literal: true

# PostgreSQL explains a refused row with a DETAIL line that quotes the row, so a
# patient's name and phone would stand in the log and in the exception. Terse
# errors keep the message and the constraint's name and drop the row.
module TersePostgresqlErrors
  private

  def configure_connection
    super
    @raw_connection.set_error_verbosity(PG::PQERRORS_TERSE)
  end
end

ActiveSupport.on_load(:active_record_postgresqladapter) { prepend TersePostgresqlErrors }
