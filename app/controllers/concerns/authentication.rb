module Authentication
  extend ActiveSupport::Concern

  included do
    before_action :require_authentication
    helper_method :authenticated?
  end

  class_methods do
    def allow_unauthenticated_access(**options)
      skip_before_action :require_authentication, **options
    end
  end

  private
    def authenticated?
      resume_session
    end

    def require_authentication
      resume_session || request_authentication
    end

    def resume_session
      Current.session ||= find_session_by_cookie
    end

    def find_session_by_cookie
      session = Session.find_by(id: cookies.signed[:session_id]) if cookies.signed[:session_id]
      return unless session

      if session.expired?
        session.destroy
        cookies.delete(:session_id)
        return
      end

      session.record_activity!
      session
    end

    # Not logged in
    def request_authentication
      session[:return_to_after_authenticating] = request.url
      redirect_to login_path
    end

    def after_authentication_url
      session.delete(:return_to_after_authenticating) || dashboard_url
    end

    def start_new_session_for(user, remember: false)
      Session.expired.delete_all
      user.sessions.create!(user_agent: request.user_agent, ip_address: request.remote_ip).tap do |session|
        Current.session = session
        cookie = { value: session.id, httponly: true, same_site: :lax }
        cookie[:expires] = Session::MAX_AGE.from_now if remember
        cookies.signed[:session_id] = cookie
      end
    end

    def terminate_session
      Current.session.destroy
      cookies.delete(:session_id)
    end
end
