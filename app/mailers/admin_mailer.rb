# frozen_string_literal: true

class AdminMailer < ApplicationMailer
  layout 'admin_mailer'

  helper :accounts
  helper :languages

  before_action :process_params
  before_action :set_instance

  after_action :set_important_headers!, only: [:new_critical_software_updates, :end_of_support_out_of_support_warning]

  around_action :set_locale

  default to: -> { @me.user_email }

  self.delivery_job = Treehouse::DeliveryJob

  def new_report(report)
    # HACK: remove this when mail works again
    return if Rails.configuration.x.th_drop_admin_mail
    @report = report

    mail subject: default_i18n_subject(instance: @instance, id: @report.id)
  end

  def new_appeal(appeal)
    # HACK: remove this when mail works again
    return if Rails.configuration.x.th_drop_admin_mail
    @appeal = appeal

    mail subject: default_i18n_subject(instance: @instance, username: @appeal.account.username)
  end

  def new_pending_account(user)
    # HACK: remove this when mail works again
    return if Rails.configuration.x.th_drop_admin_mail
    @account = user.account

    mail subject: default_i18n_subject(instance: @instance, username: @account.username)
  end

  def new_pending_accounts(accounts)
    @accounts = accounts

    mail subject: default_i18n_subject(instance: @instance)
  end

  def new_trends(links, tags, statuses)
    # HACK: remove this when mail works again
    return if Rails.configuration.x.th_drop_admin_mail
    ActiveRecord::Associations::Preloader.new(records: [*links, *tags, *statuses], associations: [:trend]).call

    @links                  = links.filter { |link| link.trend.present? }
    @tags                   = tags.filter { |tag| tag.trend.present? }
    @statuses               = statuses.filter { |status| status.trend.present? }

    return unless @links.any? || @tags.any? || @statuses.any?

    mail subject: default_i18n_subject(instance: @instance)
  end

  def new_software_updates
    # HACK: remove this when mail works again
    return if Rails.configuration.x.th_drop_admin_mail
    @software_updates = SoftwareUpdate.all.to_a.sort_by(&:gem_version)

    mail subject: default_i18n_subject(instance: @instance)
  end

  def new_critical_software_updates
    @software_updates = SoftwareUpdate.urgent.by_version
    # HACK: remove this when mail works again
    return if Rails.configuration.x.th_drop_all_admin_mail
    @software_updates = SoftwareUpdate.where(urgent: true).to_a.sort_by(&:gem_version)

    headers['Priority'] = 'urgent'
    headers['X-Priority'] = '1'
    headers['Importance'] = 'high'

    mail subject: default_i18n_subject(instance: @instance)
  end

  def end_of_support_three_months_warning
    @software_updates = SoftwareUpdate.by_version

    mail subject: default_i18n_subject(instance: @instance, branch: SoftwareDeprecation.current_branch)
  end

  def end_of_support_two_weeks_warning
    @software_updates = SoftwareUpdate.by_version

    mail subject: default_i18n_subject(instance: @instance, branch: SoftwareDeprecation.current_branch)
  end

  def end_of_support_out_of_support_warning
    @software_updates = SoftwareUpdate.by_version

    mail subject: default_i18n_subject(instance: @instance, branch: SoftwareDeprecation.current_branch)
  end

  def auto_close_registrations
    # HACK: remove this when mail works again
    return if Rails.configuration.x.th_drop_all_admin_mail
    mail subject: default_i18n_subject(instance: @instance)
  end

  def new_moderation_suggestions
    mail subject: default_i18n_subject(instance: @instance)
  end

  private

  def process_params
    @me = params[:recipient]
  end

  def set_instance
    @instance = Rails.configuration.x.local_domain
  end

  def set_locale(&block)
    locale_for_account(@me, &block)
  end

  def set_important_headers!
    headers(
      'Importance' => 'high',
      'Priority' => 'urgent',
      'X-Priority' => '1'
    )
  end
end
