class EnsureReminderCustomField < ActiveRecord::Migration[6.1]
  def up
    settings = Setting.plugin_redmine_issue_reminder || {}
    configured_id = settings['custom_field_id'].to_i

    custom_field =
      if configured_id > 0
        IssueCustomField.where(id: configured_id).first
      end

    custom_field ||= IssueCustomField.where(name: 'Ticket Erinnerung').first

    unless custom_field
      custom_field = IssueCustomField.new(
        name: 'Ticket Erinnerung',
        field_format: 'string',
        is_required: false
      )
      custom_field.is_for_all = true if custom_field.respond_to?(:is_for_all=)
      custom_field.visible = true if custom_field.respond_to?(:visible=)
      custom_field.save!
    end

    if custom_field.respond_to?(:tracker_ids=)
      custom_field.tracker_ids = Tracker.pluck(:id)
    end

    if custom_field.respond_to?(:is_for_all=) && !custom_field.is_for_all
      custom_field.update!(is_for_all: true)
    end

    if custom_field.respond_to?(:visible=) && !custom_field.visible
      custom_field.update!(visible: true)
    end

    if settings['custom_field_id'].to_s.strip.empty?
      settings['custom_field_id'] = custom_field.id.to_s
      Setting.plugin_redmine_issue_reminder = settings
    end
  end

  def down
  end
end
