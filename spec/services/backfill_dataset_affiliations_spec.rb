# frozen_string_literal: true

require 'rails_helper'

RSpec.describe BackfillDatasetAffiliations do
  describe '.call' do
    let(:psu_actor) { create(:actor, psu_id: 'abc123') }
    let(:non_psu_actor) { create(:actor, psu_id: nil) }

    let(:published_psu_creator) { build(:authorship, resource: nil, actor: psu_actor) }
    let(:published_non_psu_creator) { build(:authorship, resource: nil, actor: non_psu_actor) }
    let(:published_actorless_creator) { build(:authorship, resource: nil, actor: nil) }
    let(:published_dataset_version) do
      build(:work_version,
            :published,
            work: nil,
            creators: [published_psu_creator, published_non_psu_creator, published_actorless_creator])
    end

    let(:draft_psu_creator) { build(:authorship, resource: nil, actor: psu_actor) }
    let(:draft_dataset_version) do
      build(:work_version,
            :draft,
            work: nil,
            creators: [draft_psu_creator])
    end

    let(:article_psu_creator) { build(:authorship, resource: nil, actor: psu_actor) }
    let(:article_version) do
      build(:work_version,
            :published,
            work: nil,
            creators: [article_psu_creator])
    end

    let(:collection) { create(:collection) }
    let!(:collection_psu_creator) { create(:authorship, resource: collection, actor: psu_actor) }

    before do
      create(:work, work_type: 'dataset', versions: [published_dataset_version])
      create(:work, work_type: 'dataset', versions: [draft_dataset_version])
      create(:work, work_type: 'article', versions: [article_version])
    end

    it 'links Penn State creators on all dataset versions (including drafts) to Penn State' do
      expect {
        expect(described_class.call).to eq(2)
      }.to change(AuthorshipAffiliation, :count).by(2)

      penn_state = ResearchOrganization.penn_state
      expect(published_psu_creator.reload.research_organizations).to contain_exactly(penn_state)
      expect(draft_psu_creator.reload.research_organizations).to contain_exactly(penn_state)
      expect(published_non_psu_creator.reload.research_organizations).to be_empty
      expect(published_actorless_creator.reload.research_organizations).to be_empty
      expect(article_psu_creator.reload.research_organizations).to be_empty
      expect(collection_psu_creator.reload.research_organizations).to be_empty
    end

    context 'when run multiple times' do
      it 'is idempotent and does not create duplicate affiliations' do
        expect(described_class.call).to eq(2)
        expect {
          expect(described_class.call).to eq(0)
        }.not_to change(AuthorshipAffiliation, :count)
      end
    end
  end
end
