module Integrations
  class GithubActionsController < ApplicationController
    MAX_BODY_BYTES = 1.megabyte
    ACTIONS = %w[queued in_progress completed].freeze

    before_action :require_operator, only: :index
    allow_unauthenticated_access only: :receive
    protect_from_forgery except: :receive

    def index
      @connected = secret.present? && repositories.any?
      @jobs = RunnerJob.where(repository: repositories).order(updated_at: :desc).limit(100) if @connected
    end

    def receive
      return head :unauthorized if secret.blank? || repositories.empty?
      return head :content_too_large if request.content_length.to_i > MAX_BODY_BYTES

      body = request.body.read(MAX_BODY_BYTES + 1)
      return head :content_too_large if body.bytesize > MAX_BODY_BYTES

      expected = "sha256=#{OpenSSL::HMAC.hexdigest('SHA256', secret, body)}"
      return head :unauthorized unless ActiveSupport::SecurityUtils.secure_compare(expected, request.headers["X-Hub-Signature-256"].to_s)
      return head :accepted unless request.headers["X-GitHub-Event"] == "workflow_job"

      payload = JSON.parse(body)
      repository = payload.dig("repository", "full_name").to_s.downcase
      job = payload.fetch("workflow_job")
      action = payload.fetch("action")
      return head :accepted unless repositories.include?(repository) && ACTIONS.include?(action)

      external_id = job.fetch("id")
      return head :unprocessable_entity unless external_id.is_a?(Integer) && external_id.positive?

      record = RunnerJob.find_or_create_by!(repository: repository, external_id: external_id) do |row|
        row.name = safe_text(job["name"], 200).presence || "Workflow job"
      end
      record.with_lock do
        record.queued_at = [ record.queued_at, timestamp(job["created_at"]) ].compact.min
        record.queued_at ||= Time.current if action == "queued"
        record.started_at ||= timestamp(job["started_at"])
        record.completed_at ||= timestamp(job["completed_at"])
        record.completed_at ||= Time.current if action == "completed"
        record.runner ||= safe_text(job["runner_name"], 200)
        record.conclusion ||= safe_text(job["conclusion"], 30)
        record.save!
      end
      head :accepted
    rescue JSON::ParserError, KeyError, TypeError
      head :unprocessable_entity
    end

    private

    def secret
      ENV["RAILSDECK_GITHUB_WEBHOOK_SECRET"]
    end

    def repositories
      ENV.fetch("RAILSDECK_GITHUB_REPOSITORIES", "").split(",").map { |name| name.strip.downcase }.reject(&:blank?)
    end

    def timestamp(value)
      Time.iso8601(value).utc if value.is_a?(String)
    rescue ArgumentError
      nil
    end

    def safe_text(value, limit)
      value.slice(0, limit).presence if value.is_a?(String)
    end
  end
end
