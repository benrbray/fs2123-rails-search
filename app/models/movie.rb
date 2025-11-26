include PgSearch::Model

class Movie < ApplicationRecord
  belongs_to :director

  # [Method 5a]
  pg_search_scope :search_by_title_and_synopsis,
    against: [ :title, :synopsis ],
    using: {
      tsearch: { prefix: true } # <-- now `superman batm` will return something!
    }

  # [Method 5b] we want "chris nolan" to return nolan's movies
  pg_search_scope :global_search,
    against: [ :title, :synopsis ],
    associated_against: {
      director: [ :first_name, :last_name ]
    },
    using: {
      tsearch: { prefix: true }
    }

  # [Method 6] multisearch
  include PgSearch::Model
  multisearchable against: [:title, :synopsis]
end
