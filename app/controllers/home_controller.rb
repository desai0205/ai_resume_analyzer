class HomeController < ApplicationController
  def index
    redirect_to new_analysis_path
  end
end
