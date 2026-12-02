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
    end
    puts "Credentials saved for #{user.email_address}."
  end
end
