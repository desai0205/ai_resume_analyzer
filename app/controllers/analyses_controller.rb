class AnalysesController < ApplicationController
  def new
    @analysis = Analysis.new
  end

  def create
    @analysis = Analysis.new(analysis_params)

    if @analysis.save
      AnalysisJob.perform_later(@analysis.id)
      redirect_to @analysis, notice: "Analysis started. Results will appear shortly."
    else
      render :new, status: :unprocessable_entity
    end
  end

  def show
    @analysis = Analysis.find(params[:id])
  end

  def status
    @analysis = Analysis.find(params[:id])
    render json: {
      status: @analysis.status,
      error_message: @analysis.error_message
    }
  end

  private

  def analysis_params
    params.require(:analysis).permit(:job_description, :resume)
  end
end
