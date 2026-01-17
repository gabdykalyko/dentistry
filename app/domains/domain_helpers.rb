# frozen_string_literal: true

module DomainHelpers
  module_function

  def get_domains # rubocop:disable Naming/AccessorMethodName
    parent_directory = 'app/domains'
    folders = Dir.glob(File.join(parent_directory, '*')).select { |f| File.directory?(f) }
    folders.map { |f| File.basename(f) }
  end
end
