## Setup

### Boilerplate

Start from Le Wagon's [Rails Minimal
Template](https://github.com/lewagon/rails-templates/tree/master#minimal){target="_blank"}:

```bash
rails new \
  -d postgresql \
  -m https://raw.githubusercontent.com/lewagon/rails-templates/master/minimal.rb \
  rails-search

cd rails-search
```

### Schema

![](/camps/2123/lectures/content/assets/rails/movies_tv_shows_directors_schema.png)

### Migrations

```bash
rails g model director first_name last_name
rails g model movie title year:integer synopsis:text director:references
rails g model tv_show title year:integer synopsis:text
```

```bash
rails db:migrate
```

```ruby
# app/models/director.rb
# [...]
has_many :movies
```

### Seed

```ruby
# db/seeds.rb
require "open-uri"

url = "https://gist.githubusercontent.com/ssaunier/be9a933b64116e2422176aab7528473e/raw/d1e1b06e25616771fddf44bf066765f518b0655d/imdb.yml"
sample = YAML.load(URI.parse(url).read)

puts "Creating directors..."
directors = {} # slug => Director
sample["directors"].each do |director|
  directors[director["slug"]] = Director.create!(director.slice("first_name", "last_name"))
end

puts "Creating movies..."
sample["movies"].each do |movie|
  Movie.create!(movie.slice("title", "year", "synopsis").merge(director: directors[movie["director_slug"]]))
end

puts "Creating TV shows..."
sample["tv_shows"].each { |tv_show| TvShow.create!(tv_show) }
puts "Done."
```

```bash
rails db:seed
```

### Routes

```ruby
# app/config/routes.rb
Rails.application.routes.draw do
  root to: "pages#home"
  resources :movies, only: :index
end
```

### Controller

```ruby
rails g controller movies
```

```ruby
# app/controllers/movies_controller.rb
# [...]
def index
  @movies = Movie.all
end
```

### View

```html
<!-- app/views/movies/index.html.erb -->
<div class="container">
  <div class="row justify-content-center">
    <div class="col-sm-8">
      <div id="movies">
        <% if @movies.any? %>
          <% @movies.each do |movie| %>
            <h4><%= movie.title %></h4>
            <p><%= movie.synopsis %></p>
          <% end %>
        <% else %>
          <em>Sorry, no movies found.</em>
        <% end %>
      </div>
    </div>
  </div>
</div>
```

Now "`rails s`" and go to
[localhost:3000/movies](http://localhost:3000/movies){target="_blank"}
🚀

------------------------------------------------------------------------

## Plain Active Record

### Search form

Add an `input` to search for movies in the `index` view:

```html
<!-- app/views/movies/index.html.erb -->

<!-- TODO: Insert inside the `.container`, above the first `.row` -->
<div class="row justify-content-center">
  <div class="col-sm-8 my-3">
    <%= form_with url: movies_path, method: :get, class: "d-flex" do %>
      <%= label_tag :query, "Search movies", class: "visually-hidden" %>
      <%= text_field_tag :query,
            params[:query],
            class: "form-control",
            placeholder: "Type a keyword"
        %>
      <%= submit_tag "Search", name: "", class: "btn btn-primary" %>
    <% end %>
  </div>
</div>
<!-- [...] -->
```

### 1. `WHERE` {#1-where}

Find movies by title:

```ruby
# app/controllers/movies_controller.rb
# [...]
def index
  @movies = Movie.all
  if params[:query].present?
    @movies = @movies.where(title: params[:query])
  end
end
```

⚠️ "`super`" won't return *Superman Returns* (we are matching the
*whole* title)

💡 Notice we are using **chained queries**

### 2. `WHERE ILIKE` {#2-where-ilike}

We want "`super`" to return movies with `Superman` in its title:

```ruby
# app/controllers/movies_controller.rb
# [...]
def index
  @movies = Movie.all
  if params[:query].present?
    @movies = @movies.where("title ILIKE ?", "%#{params[:query]}%")
  end
end
```

`I` stands for case **I**nsensitive.

### 3. Searching multiple columns - `OR` {#3-searching-multiple-columns---or}

The term might be in the movie's title **or** in its synopsis...

```ruby
# app/controllers/movies_controller.rb
# [...]
def index
  @movies = Movie.all
  if params[:query].present?
    sql_subquery = "title ILIKE :query OR synopsis ILIKE :query"
    @movies = @movies.where(sql_subquery, query: "%#{params[:query]}%")
  end
end
```

### 4. Searching through association - `JOIN` {#4-searching-through-association---join}

The term might also be in the director's name:

```ruby
# app/controllers/movies_controller.rb
# [...]
def index
  @movies = Movie.all
  if params[:query].present?
    sql_subquery = <<~SQL
      movies.title ILIKE :query
      OR movies.synopsis ILIKE :query
      OR directors.first_name ILIKE :query
      OR directors.last_name ILIKE :query
    SQL
    @movies = @movies.joins(:director).where(sql_subquery, query: "%#{params[:query]}%")
  end
end
```

### 5. Searching multiple terms - `@@` {#5-searching-multiple-terms---}

If a user looks for "`superman batman`", `ILIKE` won't return anything:

```ruby
# app/controllers/movies_controller.rb
# [...]
def index
  @movies = Movie.all
  if params[:query].present?
    sql_subquery = <<~SQL
      movies.title @@ :query
      OR movies.synopsis @@ :query
      OR directors.first_name @@ :query
      OR directors.last_name @@ :query
    SQL
    @movies = @movies.joins(:director).where(sql_subquery, query: params[:query])
  end
end
```

Posgresql's full text search with `@@` to the rescue!

### 5. Searching multiple terms - `@@` {#5-searching-multiple-terms----1}

But "`superman batm`" won't return anything either...

We need something even stronger for partial keyword matching

------------------------------------------------------------------------

## PG SEARCH

### `pg_search` gem

[github.com/Casecommons/pg_search](https://github.com/Casecommons/pg_search){target="_blank"}

```ruby
# Gemfile
gem "pg_search"
```

```bash
bundle
```

### Searching one model

```ruby
# app/models/movie.rb
# [...]
include PgSearch::Model
pg_search_scope :search_by_title_and_synopsis,
  against: [ :title, :synopsis ],
  using: {
    tsearch: { prefix: true } # <-- now `superman batm` will return something!
  }
```

```ruby
# rails c
Movie.search_by_title_and_synopsis("superman batm")
```

You can add
[weighting](https://github.com/Casecommons/pg_search#tsearch-full-text-search){target="_blank"}\
to each field searched.

### Searching through association

We want "`chris nolan`" to return Nolan's movies:

```ruby
# app/models/movie.rb
# [...]
pg_search_scope :global_search,
  against: [ :title, :synopsis ],
  associated_against: {
    director: [ :first_name, :last_name ]
  },
  using: {
    tsearch: { prefix: true }
  }
```

```ruby
# rails c
Movie.global_search("chris nolan")
```
:::
:::

What about our `tv_shows` table? 🤔

### Multi-search - Setup

```bash
rails g pg_search:migration:multisearch
rails db:migrate
```

```ruby
# app/models/movie.rb
class Movie < ApplicationRecord
  include PgSearch::Model
  multisearchable against: [:title, :synopsis]
end
```

```ruby
# app/models/tv_show.rb
class TvShow < ApplicationRecord
  include PgSearch::Model
  multisearchable against: [:title, :synopsis]
end
```

### Multi-search - Usage

```ruby
# rails c
PgSearch::Multisearch.rebuild(Movie)
PgSearch::Multisearch.rebuild(TvShow)
results = PgSearch.multisearch("superman")

results.each do |result|
  puts result.searchable.title
end
```

`results` is a **polymorphic** collection, watch out!

### A lot more

Read the
[doc](https://github.com/Casecommons/pg_search){target="_blank"}.