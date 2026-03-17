require_relative 'lib/redmine_issue_reminder'

Redmine::Plugin.register :redmine_issue_reminder do
  name 'Redmine Issue Reminder'
  author 'Leander Kretschmer'
  author_url 'https://github.com/leanderkretschmer/redmine_issue_reminder'
  description 'Sends issue reminders based on a custom field date/time.'
  version '0.0.2'

  settings(
    default: {},
    partial: 'settings/redmine_issue_reminder'
  )
end
