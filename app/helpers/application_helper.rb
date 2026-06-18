module ApplicationHelper
  def score_color_class(score)
    case score.to_i
    when 80..100 then "bg-emerald-500"
    when 60..79 then "bg-amber-500"
    else "bg-red-500"
    end
  end

  def score_text_color_class(score)
    case score.to_i
    when 80..100 then "text-emerald-600"
    when 60..79 then "text-amber-600"
    else "text-red-600"
    end
  end
end
