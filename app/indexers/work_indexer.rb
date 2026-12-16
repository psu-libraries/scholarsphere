# frozen_string_literal: true

# @abstract Indexes a work and all of its versions, regardless of state.
#   * works are always indexed
#   * each work version is always indexed
#   * withdrawn versions are not removed

class WorkIndexer
  def self.call(work, commit: false, reload: false)
    work.reload if reload

    documents = work.versions.map(&:to_solr) +
      work.collections.map(&:to_solr) +
      [work.to_solr]

    IndexingService.add_documents(documents, commit: commit)
  end
end
