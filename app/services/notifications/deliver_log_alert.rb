module Notifications
  class DeliverLogAlert
    def initialize(alertmanager: Alertmanager.new)
      @alertmanager = alertmanager
    end

    def call(rule, now: Time.current)
      rule.with_lock do
        return if rule.last_delivery_at && rule.last_delivery_at >= now

        if rule.enabled && %w[firing evaluation_failed awaiting_samples].include?(rule.state) && rule.firing_since
          @alertmanager.publish(rule, starts_at: rule.firing_since, ends_at: now + 5.minutes)
          rule.update!(notification_active_since: rule.firing_since, last_delivery_at: now, delivery_error_at: nil)
        elsif rule.notification_active_since
          @alertmanager.publish(rule, starts_at: rule.notification_active_since, ends_at: now)
          rule.update!(notification_active_since: nil, last_delivery_at: now, delivery_error_at: nil)
        end
      rescue Alertmanager::Unavailable
        rule.update!(delivery_error_at: now)
      end
    end
  end
end
