module RedmineIssueReminder
  CUSTOM_FIELD_NAME = 'Erinnerung'.freeze

  def self.reminder_custom_field
    IssueCustomField.where('LOWER(name) = ?', CUSTOM_FIELD_NAME.downcase).first
  end

  def self.reminder_custom_field_usable?
    cf = reminder_custom_field
    return false unless cf
    cf.respond_to?(:field_format) && cf.field_format.to_s == 'date'
  end
end

require_relative 'redmine_issue_reminder/reminder_runner'
