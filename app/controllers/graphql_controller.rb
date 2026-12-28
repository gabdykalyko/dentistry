# frozen_string_literal: true

class GraphqlController < ApplicationController
  # Sent by the Expo app (and any other API client) on every request.
  API_CLIENT_HEADER = 'X-Dentistry-Client'

  # Browser clients post from a page that carries the CSRF meta tag. API
  # clients have no cookie session to protect, so there is nothing for CSRF to
  # defend. An API client is one with a Bearer token, or, before it has one
  # (signing in), one that sends API_CLIENT_HEADER. Another site cannot add that
  # header to a request from a visitor's browser: a custom header needs a CORS
  # preflight, and this app grants none.
  skip_forgery_protection if: :api_request?

  # /graphql is public and every client polls it while signing in (every two
  # seconds), so the overall limit is generous: it is there to stop a script,
  # not a person, and several people can share one mobile-network address.
  # Starting a sign-in is limited on its own: each start is a row and a t.me
  # link, and a stream of them is what a phishing run would look like.
  rate_limit to: 300, within: 1.minute, name: 'all', with: :too_many_requests
  rate_limit to: 20, within: 10.minutes, name: 'start-telegram-login', if: :starts_telegram_login?,
             with: :too_many_requests

  def execute
    result = DentistrySchema.execute(params[:query], variables: prepare_variables(params[:variables]),
                                                     context: schema_context, operation_name: params[:operationName])
    render json: result
  rescue StandardError => e
    raise e unless Rails.env.development?

    handle_error_in_development(e)
  end

  private

  def schema_context
    {
      current_user: graphql_user,
      access_token: bearer_token,
      request_ip: request.remote_ip,
      user_agent: request.user_agent,
      # For absolute photo URLs: the app has no page to resolve a relative one against.
      base_url: request.base_url,
      api_client: api_request?,
      # The language of the page or the phone, for what the bot writes.
      locale: request.headers['X-Locale'].presence_in(%w[ru kk]),
      # API clients get a token, never a cookie session: one way in per client.
      sign_in: (->(user) { sign_in(user) } unless api_request?),
      sign_out: (-> { sign_out(:user) } unless api_request?),
      # Signing in replaces the session's CSRF token (Devise), so a browser that
      # signs in without reloading needs the new one to send its next mutation.
      csrf_token: (-> { form_authenticity_token } unless api_request?)
    }
  end

  # Shaped like any GraphQL error, so clients branch on the code.
  def too_many_requests
    render json: { errors: [{ message: 'Too many requests', extensions: { code: 'TOO_MANY_REQUESTS' } }] },
           status: :too_many_requests
  end

  # The field's name is in the document whatever the alias or operation name.
  def starts_telegram_login?
    params[:query].to_s.match?(/\bstartTelegramLogin\b/)
  end

  # An API client is whoever its token names, or nobody. Never the browser's
  # cookie session: CSRF is skipped for these requests (a custom header is all
  # that marks them), so a cookie must not be able to authorise one.
  def graphql_user
    api_request? ? Auth::Services::AccessTokens.user_for(bearer_token) : current_user
  end

  def bearer_token
    Auth::Services::AccessTokens.from_authorization_header(request.headers['Authorization'])
  end

  def bearer_request?
    bearer_token.present?
  end

  def api_request?
    bearer_request? || request.headers[API_CLIENT_HEADER].present?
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
