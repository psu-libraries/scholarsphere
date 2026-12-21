# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Adding funding references in the data and code deposit pathway', :js, with_user: :user do
  let(:user) { create(:user) }
  let(:work) { create(:work, work_type: 'dataset', depositor: user.actor, has_draft: false) }
  let!(:work_version) { create(:work_version, :draft, :able_to_be_published, work: work) }
  let(:ror_client) { instance_double(RorApiClient) }

  let(:nsf_result) do
    instance_double(RorApiSearchResult, ror_id: '021nxhr62', name: 'National Science Foundation')
  end
  let(:nih_result) do
    instance_double(RorApiSearchResult, ror_id: '01cwqze88', name: 'National Institutes of Health')
  end

  before do
    allow(SolrIndexingJob).to receive(:perform_later)
    allow(RorApiClient).to receive(:new).and_return(ror_client)
    allow(ror_client).to receive(:search_by_name).with('National').and_return([nsf_result, nih_result])
    allow(ror_client).to receive(:find_by_id).with('021nxhr62').and_return(nsf_result)
    allow(ror_client).to receive(:find_by_id).with('01cwqze88').and_return(nih_result)
  end

  context 'when adding and removing funders on the Work Details page' do
    it 'persists selected funders and displays them on the work show page' do
      visit dashboard_form_work_version_details_path(work_version)

      fill_in 'work_version_funder', with: 'National'
      find('[role="option"]', text: 'National Science Foundation').click

      fill_in 'work_version_funder', with: 'National'
      find('[role="option"]', text: 'National Institutes of Health').click

      expect(page).to have_css('.funder-autocomplete__selected-item', text: 'National Science Foundation')
      expect(page).to have_css('.funder-autocomplete__selected-item', text: 'National Institutes of Health')

      FeatureHelpers::DashboardForm.save_as_draft_and_exit

      expect(page).to have_current_path(resource_path(work_version.uuid))
      expect(page).to have_css('th.work-version-funder', text: 'Funder')
      expect(page).to have_css('td.work-version-funder', text: 'National Science Foundation')
      expect(page).to have_css('td.work-version-funder', text: 'National Institutes of Health')

      expect(work_version.reload.research_organizations.pluck(:ror_id))
        .to contain_exactly('021nxhr62', '01cwqze88')

      visit dashboard_form_work_version_details_path(work_version)

      find('button[aria-label="Remove National Institutes of Health"]').click
      expect(page).to have_no_css('.funder-autocomplete__selected-item', text: 'National Institutes of Health')

      FeatureHelpers::DashboardForm.save_as_draft_and_exit

      expect(page).to have_css('td.work-version-funder', text: 'National Science Foundation')
      expect(page).to have_no_css('td.work-version-funder', text: 'National Institutes of Health')
      expect(work_version.reload.research_organizations.pluck(:ror_id)).to contain_exactly('021nxhr62')
    end
  end

  context 'when updating funders on the Review & Publish page' do
    it 'persists funders submitted from the publish form' do
      visit dashboard_form_publish_path(work_version)

      fill_in 'work_version_funder', with: 'National'
      find('[role="option"]', text: 'National Science Foundation').click

      expect(page).to have_css('.funder-autocomplete__selected-item', text: 'National Science Foundation')

      FeatureHelpers::DashboardForm.save_as_draft_and_exit

      expect(page).to have_current_path(resource_path(work_version.uuid))
      expect(page).to have_css('td.work-version-funder', text: 'National Science Foundation')
      expect(work_version.reload.research_organizations.pluck(:ror_id)).to contain_exactly('021nxhr62')
    end
  end
end
