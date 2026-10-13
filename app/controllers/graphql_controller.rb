# frozen_string_literal: true

class GraphqlController < ApplicationController
  # Browser clients post from a page that carries the CSRF meta tag. API
  # clients authenticate with a Bearer token and have no cookie session to
  # protect, so there is nothing for CSRF to defend there.
  skip_forgery_protection if: :bearer_request?

  def execute
    variables = prepare_variables(params[:variables])
    query = params[:query]
    operation_name = params[:operationName]
    context = {
      current_user: current_user,
      access_token: bearer_token,
      request_ip: request.remote_ip,
      sign_in: ->(user) { sign_in(user) },
      sign_out: -> { sign_out(current_user) }
    }
    result = DentistrySchema.execute(query, variables: variables, context: context, operation_name: operation_name)
    render json: result
  rescue StandardError => e
    raise e unless Rails.env.development?

    handle_error_in_development(e)
  end

  private

  def bearer_token
    Auth::Services::AccessTokens.from_authorization_header(request.headers['Authorization'])
  end

  def bearer_request?
    bearer_token.present?
  end

  # Handle variables in form data, JSON body, or a blank value
  def prepare_variables(variables_param)
    case variables_param
    when String
      if variables_param.present?
        JSON.parse(variables_param) || {}
      else
        {}
      end
    when Hash
      variables_param
    when ActionController::Parameters
      variables_param.to_unsafe_hash # GraphQL-Ruby will validate name and type of incoming variables.
    when nil
      {}
    else
      raise ArgumentError, "Unexpected parameter: #{variables_param}"
    end
  end

  def handle_error_in_development(error)
    logger.error error.message
    logger.error error.backtrace.join("\n")

    render json: { errors: [{ message: error.message, backtrace: error.backtrace }], data: {} },
           status: :internal_server_error
  end
end
