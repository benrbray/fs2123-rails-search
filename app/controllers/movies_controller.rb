class MoviesController < ApplicationController
  def index
    @movies = Movie.all
    
    
    if params[:query].present?

      # [Method 1] WHERE
      # @movies = @movies.where(title: params[:query])

      # [Method 2] WHERE ILIKE
      # case-insensitive regex pattern matching
      #   _ symbol matches any single character
      #   % symbol matches any sequence of zero or more characters
      #
      # so to search for titles containing a specific substring, case-insensitive
      #   %query%
      # @movies = @movies.where("title ILIKE ?", "%#{params[:query]}%")

      # [Method 3] Title OR Synopsis
      # sql_subquery = "title ILIKE :query OR synopsis ILIKE :query"
      # @movies = @movies.where(sql_subquery, query: "%#{params[:query]}%")

      # [Method 4] Searching through Association
      #   (example: "Batman", "Superman", "Nolan")
      # sql_subquery = <<~SQL
      #   movies.title ILIKE :query
      #   OR movies.synopsis ILIKE :query
      #   OR directors.first_name ILIKE :query
      #   OR directors.last_name ILIKE :query
      # SQL
      # @movies = @movies.joins(:director).where(
      #   sql_subquery,
      #   query: "%#{params[:query]}%"
      # )

      # [Method 5] Postgres Full Text Search
      #   (example: "superman batman")
      # sql_subquery = <<~SQL
      #   movies.title @@ :query
      #   OR movies.synopsis @@ :query
      #   OR directors.first_name @@ :query
      #   OR directors.last_name @@ :query
      # SQL
      # @movies = @movies.joins(:director).where(
      #   sql_subquery,
      #   query: params[:query]
      # )

      # the methods above match the ENTIRE string, in order
      # what if we want partial keyword matching, like
      #    e.g. "superman batm"

      # [Method 5a] pg_search
      # @movies = Movie.search_by_title_and_synopsis(params[:query])

      # [Method 5b] pg_search
      @movies = Movie.global_search(params[:query])
    end
  end
end
