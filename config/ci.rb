CI.run do
  step "Setup", "bin/setup --skip-server"
  step "Style", "bin/rubocop"
  step "Gem audit", "bin/bundler-audit check --update"
  step "Static analysis", "bin/brakeman --quiet --no-pager"
  step "Tests", "bin/rails test"
  step "Autoloading", "bin/rails zeitwerk:check"
end
