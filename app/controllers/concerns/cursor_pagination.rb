# Keyset ("cursor") pagination on the primary key.
#
#   GET /api/v1/posts?per_page=20&cursor=<meta.next_cursor from the previous page>
#
# The cursor is opaque to clients so the ordering can change later (for example
# to a hotness score) without breaking them.
module CursorPagination
  extend ActiveSupport::Concern

  DEFAULT_PER_PAGE = 20
  MAX_PER_PAGE = 100

  # Rendered as 400 by Api::BaseController.
  class InvalidCursor < StandardError; end

  private

  # Returns [records, meta]. `direction` is :desc for newest first, :asc for oldest first.
  def cursor_paginate(scope, direction: :desc)
    limit = per_page_param
    id = scope.arel_table[:id]
    scope = scope.reorder(id: direction)

    if (after_id = decode_cursor(params[:cursor]))
      scope = scope.where(direction == :desc ? id.lt(after_id) : id.gt(after_id))
    end

    records = scope.limit(limit + 1).to_a
    has_more = records.size > limit
    records = records.first(limit)

    [ records, { next_cursor: has_more ? encode_cursor(records.last.id) : nil, per_page: limit } ]
  end

  def per_page_param
    return DEFAULT_PER_PAGE if params[:per_page].blank?

    Integer(params[:per_page].to_s, 10).clamp(1, MAX_PER_PAGE)
  rescue ArgumentError
    DEFAULT_PER_PAGE
  end

  def encode_cursor(id)
    Base64.urlsafe_encode64({ id: id }.to_json, padding: false)
  end

  def decode_cursor(cursor)
    return if cursor.blank?

    id = JSON.parse(Base64.urlsafe_decode64(cursor.to_s)).fetch("id")
    raise InvalidCursor unless id.is_a?(Integer) && id.positive?

    id
  rescue ArgumentError, JSON::ParserError, KeyError, TypeError, NoMethodError
    raise InvalidCursor
  end
end
