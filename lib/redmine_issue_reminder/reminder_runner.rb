require 'set'

module RedmineIssueReminder
  class ReminderRunner
    class << self
      def call(now: Time.zone.now)
        custom_field_id = RedmineIssueReminder.settings['custom_field_id'].to_i
        return if custom_field_id <= 0

        mode = (RedmineIssueReminder.settings['mode'] || 'date_time').to_s
        default_time = (RedmineIssueReminder.settings['default_time'] || '03:00').to_s
        recipients_mode = (RedmineIssueReminder.settings['recipients'] || 'assignee').to_s

        default_hour, default_minute = parse_time_of_day(default_time)
        custom_field = IssueCustomField.where(id: custom_field_id).first
        return unless custom_field

        due = collect_due_issues(
          custom_field_id: custom_field_id,
          mode: mode,
          default_hour: default_hour,
          default_minute: default_minute,
          now: now
        )

        buckets = bucket_by_recipient_and_minute(due, recipients_mode: recipients_mode)
        deliver_and_record(buckets)
      end

      private

      def parse_time_of_day(value)
        m = value.to_s.strip.match(/\A(\d{1,2}):(\d{2})\z/)
        hour = (m ? m[1].to_i : 3)
        minute = (m ? m[2].to_i : 0)
        [hour.clamp(0, 23), minute.clamp(0, 59)]
      end

      def collect_due_issues(custom_field_id:, mode:, default_hour:, default_minute:, now:)
        issues = Issue.open
          .joins(:custom_values)
          .where(custom_values: { custom_field_id: custom_field_id })
          .where.not(custom_values: { value: [nil, ''] })
          .preload(:project, :author, :assigned_to, :custom_values)

        due = []
        issues.find_each(batch_size: 200) do |issue|
          raw = extract_custom_value(issue, custom_field_id)
          remind_at = compute_remind_at(raw, mode: mode, default_hour: default_hour, default_minute: default_minute)
          next unless remind_at
          next unless remind_at <= now

          due << [issue, remind_at]
        end

        due
      end

      def extract_custom_value(issue, custom_field_id)
        cv = issue.custom_values.detect { |v| v.custom_field_id == custom_field_id }
        cv&.value
      end

      def compute_remind_at(raw, mode:, default_hour:, default_minute:)
        value = raw.to_s.strip
        return nil if value.empty?

        if mode == 'date_only'
          date = parse_date(value)
          return nil unless date
          Time.zone.local(date.year, date.month, date.day, default_hour, default_minute)
        else
          dt = parse_datetime(value)
          return dt if dt
          date = parse_date(value)
          return nil unless date
          Time.zone.local(date.year, date.month, date.day, default_hour, default_minute)
        end
      end

      def parse_date(value)
        return value if value.is_a?(Date)
        Date.parse(value)
      rescue ArgumentError, TypeError
        nil
      end

      def parse_datetime(value)
        return value if value.is_a?(Time)
        Time.zone.parse(value)
      rescue ArgumentError, TypeError
        nil
      end

      def bucket_by_recipient_and_minute(due, recipients_mode:)
        buckets = Hash.new { |h, k| h[k] = [] }

        due.each do |issue, remind_at|
          recipients(issue, mode: recipients_mode).each do |user|
            next unless user&.active?
            next if user.mail.to_s.strip.empty?

            minute_key = remind_at.change(sec: 0)
            buckets[[user.id, minute_key]] << [issue, remind_at]
          end
        end

        buckets
      end

      def recipients(issue, mode:)
        users = []
        if mode == 'author' || mode == 'both'
          users << issue.author if issue.author.is_a?(User)
        end
        if mode == 'assignee' || mode == 'both'
          users.concat(expand_assignee(issue.assigned_to))
        end
        users.compact.uniq { |u| u.id }
      end

      def expand_assignee(principal)
        return [] unless principal
        return [principal] if principal.is_a?(User)
        return principal.users.to_a if principal.is_a?(Group)
        []
      end

      def deliver_and_record(buckets)
        buckets.each do |(user_id, minute_key), issue_rows|
          user = User.where(id: user_id).first
          next unless user

          issues = issue_rows.map(&:first)
          remind_at = minute_key

          issues = filter_already_sent(issues, user: user, remind_at: remind_at)
          next if issues.empty?

          IssueReminderMailer.reminder(user, issues, remind_at).deliver_now
          record_deliveries(issues, user: user, remind_at: remind_at)
        end
      end

      def filter_already_sent(issues, user:, remind_at:)
        sent_issue_ids = IssueReminderDelivery
          .where(issue_id: issues.map(&:id), recipient_id: user.id, recipient_type: 'User', remind_at: remind_at)
          .pluck(:issue_id)
          .to_set

        issues.reject { |i| sent_issue_ids.include?(i.id) }
      end

      def record_deliveries(issues, user:, remind_at:)
        now = Time.zone.now
        rows = issues.map do |issue|
          {
            issue_id: issue.id,
            recipient_id: user.id,
            recipient_type: 'User',
            remind_at: remind_at,
            sent_at: now,
            created_at: now,
            updated_at: now
          }
        end

        IssueReminderDelivery.insert_all(rows)
      rescue ActiveRecord::RecordNotUnique
        nil
      end
    end
  end
end
