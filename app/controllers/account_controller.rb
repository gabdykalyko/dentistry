# frozen_string_literal: true

# «Профиль»: who is signed in, the way to the doctor's and the clinic's pages,
# the documents, signing out and deleting the account. The same screen as the
# app's profile tab (docs/surfaces.md). A stranger is asked to sign in.
class AccountController < CabinetController
  # Old links into the React account area (/account?tab=…) and the app's
  # web build sent a patient to their visits.
  def show
    return redirect_to visits_path if params[:tab] == 'patient' && current_user

    cabinet_page(t('account.profile.heading'))
    @next_visit = current_user && next_visit
  end

  # The name patients and clinics see; a doctor's waits for a moderator.
  def update
    return redirect_to account_path if current_user.nil?

    form = params.fetch(:user, {})
    result = Auth::Services::NameChange.new(current_user).call(first_name: form[:first_name], last_name: form[:last_name])
    message = result == :invalid ? { alert: t('account.name.invalid') } : { notice: t("account.name.#{result}") }
    redirect_to account_path, status: :see_other, **message
  end

  # The confirmation step: what deleting will do to this particular account.
  def confirm_deletion
    return redirect_to account_path if current_user.nil?

    cabinet_page(t('account.deletion.heading'))
    @by_staff = Auth::Services::AccountDeletion.new(current_user).by_staff?
  end

  # Both stores require deletion in the app; the site offers the same, through
  # the same service. A patient's account goes at once and the session with
  # it; a professional's becomes a request for staff.
  def destroy
    return redirect_to account_path if current_user.nil?

    result = Auth::Services::AccountDeletion.new(current_user).call
    return redirect_to account_path, notice: t('account.deletion.requested') if result.requested?

    sign_out(:user)
    cabinet_page(t('account.deletion.done'))
    render :deleted
  end

  private

  def next_visit
    current_user.appointments.where(status: %i[pending confirmed]).where(requested_at: Time.current..)
                .includes(:clinic, dentist_profile: :user).order(:requested_at).first
  end
end
