module Deployments
  class Token
    def self.valid?(authorization, expected: ENV["RAILSDECK_DEPLOY_TOKEN"])
      return false if expected.blank? || !authorization.to_s.start_with?("Bearer ")

      ActiveSupport::SecurityUtils.secure_compare(authorization.delete_prefix("Bearer "), expected)
    end
  end
end
