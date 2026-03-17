class IssueReminderMailer < Mailer
  def reminder(user, issues, remind_at)
    @user = user
    @issues = issues.sort_by { |i| [i.project_id, i.id] }
    @remind_at = remind_at

    mail to: user.mail, subject: I18n.t('redmine_issue_reminder.mail_subject', count: @issues.size)
  end
end
