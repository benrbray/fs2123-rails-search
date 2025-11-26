class TvShow < ApplicationRecord

  # [Method 6] multisearch
  include PgSearch::Model
  multisearchable against: [:title, :synopsis]
end
