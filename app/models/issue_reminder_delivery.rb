class IssueReminderDelivery < ActiveRecord::Base
  belongs_to :issue
  belongs_to :recipient, polymorphic: true

  validates :issue_id, presence: true
  validates :recipient_id, presence: true
  validates :recipient_type, presence: true
  validates :remind_at, presence: true
end
