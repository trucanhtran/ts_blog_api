# Turns a search box query into LIKE terms: at most 5 words, each matched
# separately (so word order does not matter), with LIKE wildcards escaped.
module Search
  MAX_TERMS = 5
  MAX_LENGTH = 100

  module_function

  def terms(query)
    query.to_s.strip.first(MAX_LENGTH).split.first(MAX_TERMS)
      .map { |word| ActiveRecord::Base.sanitize_sql_like(word) }
  end
end
