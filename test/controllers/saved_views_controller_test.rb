require "test_helper"

class SavedViewsControllerTest < ActionDispatch::IntegrationTest
  test "only the owner can remove a view" do
    view = users(:one).saved_views.create!(name: "Private", filters: { q: "timeout" })
    sign_in_as users(:two)

    assert_no_difference "SavedView.count" do
      delete saved_view_path(view)
      assert_response :not_found
    end
  end

  test "stores only supported relative filters" do
    sign_in_as users(:one)

    assert_difference "SavedView.count" do
      post saved_views_path, params: { name: "Browser failures", service: "screenshot", before: Time.current.iso8601, user_id: users(:two).id }
    end

    view = users(:one).saved_views.find_by!(name: "Browser failures")
    assert_equal({ "service" => "screenshot", "window" => "15m" }, view.filters)
  end
end
