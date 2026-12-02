require "io/console"

namespace :railsdeck do
  desc "Create a user or change the password if the account already exists"
  task :user, [ :email ] => :environment do |_, arguments|
    email = arguments[:email].presence || abort("Provide an email address.")
    abort("Run this task in an interactive terminal.") unless $stdin.tty?

    password = $stdin.getpass("Password: ")
    confirmation = $stdin.getpass("Confirm password: ")
    abort("Passwords do not match.") unless password == confirmation
    abort("Use a password of at least 12 characters.") if password.length < 12

    user = User.find_or_initialize_by(email_address: email)
    User.transaction do
      user.update!(password: password)
      user.sessions.destroy_all
      AuditEvent.record!("account_credentials_updated", user, actor: nil)
    end
    puts "Credentials saved for #{user.email_address}."
  end
end

namespace :railsdeck do
  desc "Set role and environment scope for an existing account"
  task :access, [ :email, :role, :environments ] => :environment do |_, arguments|
    user = User.find_by!(email_address: arguments[:email])
    role = arguments[:role]
    unless %w[operator viewer].include?(role)
      abort("Choose operator or viewer.")
    end

    environments = arguments[:environments].to_s.split("|").map(&:strip).reject(&:blank?).uniq
    User.transaction do
      user.update!(role: role, allowed_environments: role == "viewer" ? environments : [])
      if role == "viewer"
        user.log_alerts.update_all(enabled: false, state: "pending", firing_since: nil)
      end
      user.sessions.destroy_all
      AuditEvent.record!("account_access_changed", user, actor: nil)
    end
    puts "Updated #{user.email_address} to #{user.role}."
  end
end
