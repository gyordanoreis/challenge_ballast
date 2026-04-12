# frozen_string_literal: true

module Api
  module Pagination
    extend ActiveSupport::Concern

    DEFAULT_PER_PAGE = 25
    MAX_PER_PAGE = 100

    private
      def pagination_options
        page = [ params.fetch(:page, 1).to_i, 1 ].max
        per_page = params.fetch(:per_page, DEFAULT_PER_PAGE).to_i
        per_page = DEFAULT_PER_PAGE if per_page < 1
        per_page = [ per_page, MAX_PER_PAGE ].min
        { page: page, per_page: per_page }
      end

      # Returns [records_relation_or_array, meta_hash] with keys :page, :per_page, :total_count, :total_pages
      def paginate(scope)
        opts = pagination_options
        total_count = scope.count(:all)
        offset = (opts[:page] - 1) * opts[:per_page]
        records = scope.offset(offset).limit(opts[:per_page])
        total_pages = (total_count / opts[:per_page].to_f).ceil
        meta = opts.merge(total_count: total_count, total_pages: total_pages)
        [ records, meta ]
      end
  end
end
