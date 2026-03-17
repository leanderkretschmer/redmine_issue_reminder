namespace :redmine do
  namespace :plugins do
    namespace :redmine_issue_reminder do
      desc 'Send issue reminder emails based on a custom field'
      task send: :environment do
        RedmineIssueReminder::ReminderRunner.call
      end
    end
  end
end
