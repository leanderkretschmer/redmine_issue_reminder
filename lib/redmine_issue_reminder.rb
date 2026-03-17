module RedmineIssueReminder
  def self.settings
    Setting.plugin_redmine_issue_reminder || {}
  end
end

require_relative 'redmine_issue_reminder/reminder_runner'
