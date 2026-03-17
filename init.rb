require_relative 'lib/redmine_issue_reminder'

Redmine::Plugin.register :redmine_issue_reminder do
  name 'Redmine Issue Reminder'
  author 'ChatGPT'
  description 'Sends issue reminders based on a custom field date/time.'
  version '0.1.0'
  url 'https://example.invalid'
  author_url 'https://example.invalid'

  settings(
    default: {
      'custom_field_id' => '',
      'mode' => 'date_time',
      'default_time' => '03:00',
      'recipients' => 'assignee'
    },
    partial: 'settings/redmine_issue_reminder'
  )
end
