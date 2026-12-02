class ExceptionResolution < ApplicationRecord
  def self.fingerprint(group)
    Digest::SHA256.hexdigest(JSON.generate(group.values_at("service", "environment", "operation", "exception_type")))
  end

  def self.for_groups(groups)
    where(fingerprint: groups.map { |group| fingerprint(group) }).index_by(&:fingerprint)
  end

  def regressed?(last_seen)
    Time.iso8601(last_seen) > resolved_at
  end
end
