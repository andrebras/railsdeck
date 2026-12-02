class AuditEvent < ApplicationRecord
  belongs_to :actor, class_name: "User", optional: true

  def self.record!(action, record, actor: Current.user)
    create!(actor: actor, action: action, resource: record.model_name.human, record_id: record.id)
  end
end
