class CreateIssueReminderDeliveries < ActiveRecord::Migration[6.1]
  def change
    create_table :issue_reminder_deliveries do |t|
      t.integer :issue_id, null: false
      t.integer :recipient_id, null: false
      t.string :recipient_type, null: false
      t.datetime :remind_at, null: false
      t.datetime :sent_at, null: false
      t.timestamps
    end

    add_index :issue_reminder_deliveries,
      [:issue_id, :recipient_id, :recipient_type, :remind_at],
      unique: true,
      name: 'idx_issue_reminder_deliveries_unique'
  end
end
