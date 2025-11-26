class PagesController < ApplicationController
  def home
  end

  def multisearch_example
    # IMPORTANT:  If your models already had existing records
    # before adding multisearch, you will need to rebuild the
    # multisearch pg_search_documents table, for example:
    #
    #     PgSearch::Multisearch.rebuild(Movie)
    #     PgSearch::Multisearch.rebuild(TvShow)
    #
    # (rebuilding should be done in the seeds, migrations,
    #  or from the command line, NOT from a controller)
    
    # get multisearch results
    # note that each result may have a different data type!
    @results = PgSearch.multisearch(params[:query])
  end
end
