class SavedViewsController < ApplicationController
  def create
    filter = Telemetry::LogFilter.new(params)
    filters = filter.to_params.except(:before, :after)
    view = Current.user.saved_views.build(name: params[:name], filters: filters)

    if view.save
      redirect_to logs_path(filters), notice: "View saved.", status: :see_other
    else
      redirect_to logs_path(filters), alert: view.errors.full_messages.to_sentence, status: :see_other
    end
  rescue Telemetry::LogFilter::Invalid => error
    redirect_to logs_path, alert: error.message, status: :see_other
  end

  def destroy
    Current.user.saved_views.find(params[:id]).destroy!
    redirect_to logs_path, notice: "View removed.", status: :see_other
  end
end
