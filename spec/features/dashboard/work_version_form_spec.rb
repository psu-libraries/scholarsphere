# frozen_string_literal: true

require 'fileutils'
require 'rails_helper'
require 'support/vcr'

RSpec.describe 'Publishing a work', with_user: :user do
  let(:user) { create(:user) }
  let(:metadata) { attributes_for(:work_version, :with_complete_metadata) }

  before do
    allow(SolrIndexingJob).to receive(:perform_later)
  end

  describe 'The Work Details tab for a new work' do
    context 'when selecting a work type that uses the general deposit pathway' do
      context 'when saving as draft and exiting' do
        it 'creates a new work with all fields provided' do
          initial_work_count = Work.count

          visit dashboard_form_work_versions_path

          FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_draft(metadata)
          FeatureHelpers::DashboardForm.save_as_draft_and_exit

          expect(Work.count).to eq(initial_work_count + 1)

          new_work = Work.last
          expect(new_work.work_type).to eq 'other'
          expect(new_work.versions.length).to eq 1

          new_work_version = new_work.versions.last
          expect(page).to have_content(metadata[:title])
          expect(new_work_version.title).to eq metadata[:title]
          expect(new_work_version.version_number).to eq 1

          expect(page).to have_current_path(resource_path(new_work_version.uuid))
          expect(SolrIndexingJob).to have_received(:perform_later).at_least(:once)
        end
      end

      context 'when saving and_continuing' do
        it 'creates a new work with all fields provided' do
          initial_work_count = Work.count

          visit dashboard_form_work_versions_path

          FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_draft(metadata)
          FeatureHelpers::DashboardForm.save_and_continue
          FeatureHelpers::DashboardForm.fill_in_work_details(metadata)
          FeatureHelpers::DashboardForm.save_and_continue

          expect(Work.count).to eq(initial_work_count + 1)
          new_work = Work.last
          expect(new_work.work_type).to eq 'other'
          expect(new_work.versions.length).to eq 1

          new_work_version = new_work.versions.last
          expect(new_work_version.version_number).to eq 1
          expect(new_work_version.title).to eq metadata[:title]
          expect(new_work_version.description).to eq metadata[:description]
          expect(new_work_version.published_date).to eq metadata[:published_date]
          expect(new_work_version.keyword).to eq [metadata[:keyword]]
          expect(new_work_version.subtitle).to eq metadata[:subtitle]
          expect(new_work_version.version_name).to eq metadata[:version_name]
          expect(new_work_version.publisher).to eq [metadata[:publisher]]
          expect(new_work_version.subject).to eq [metadata[:subject]]
          expect(new_work_version.language).to eq [metadata[:language]]
          expect(new_work_version.related_url).to eq [metadata[:related_url]]
          expect(new_work_version.based_near).to eq [metadata[:based_near]]
          expect(new_work_version.source).to eq [metadata[:source]]

          expect(page).to have_current_path(dashboard_form_contributors_path('work_version', new_work_version))
          expect(SolrIndexingJob).to have_received(:perform_later).at_least(:twice)
        end

        context 'with invalid data' do
          it 'does not save the data and rerenders the form with errors' do
            visit dashboard_form_work_versions_path

            FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_draft(metadata)
            FeatureHelpers::DashboardForm.save_and_continue
            FeatureHelpers::DashboardForm.fill_in_work_details(metadata)
            fill_in 'work_version_description', with: ''
            FeatureHelpers::DashboardForm.save_and_continue

            new_work_version = Work.last.versions.last

            expect(page).to have_current_path(dashboard_form_work_version_details_path(new_work_version))
            expect(page).to have_content 'Description is required to publish the work'
            expect(SolrIndexingJob).to have_received(:perform_later).once

            expect(new_work_version.description).to be_nil
            expect(new_work_version.published_date).to be_nil
            expect(new_work_version.keyword).to be_empty
            expect(new_work_version.subtitle).to be_nil
            expect(new_work_version.version_name).to be_nil
            expect(new_work_version.publisher).to be_empty
            expect(new_work_version.subject).to be_empty
            expect(new_work_version.language).to be_empty
            expect(new_work_version.related_url).to be_empty
            expect(new_work_version.based_near).to be_empty
            expect(new_work_version.source).to be_empty
          end
        end
      end

      context 'when saving-and-continuing, then hitting cancel' do
        it 'returns to the resource page' do
          visit dashboard_form_work_versions_path

          FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_draft(metadata)
          FeatureHelpers::DashboardForm.save_and_continue
          FeatureHelpers::DashboardForm.fill_in_work_details(metadata)
          FeatureHelpers::DashboardForm.save_and_continue

          FeatureHelpers::DashboardForm.cancel

          expect(page).to have_content metadata[:title]
        end
      end
    end

    context 'when selecting a work type that uses the scholarly works deposit pathway' do
      it 'shows only the fields for scholarly works' do
        visit dashboard_form_work_versions_path

        FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_scholarly_works_draft(metadata)
        FeatureHelpers::DashboardForm.save_and_continue

        expect(page).to have_no_field('work_version_based_near')
        expect(page).to have_no_field('work_version_source')
        expect(page).to have_no_field('work_version_version_name')
        expect(page).to have_no_field('work_version_publisher_statement')
        expect(page).to have_no_field('work_version_identifier')
      end

      context 'when saving as draft and exiting' do
        it 'creates a new work with all fields provided' do
          initial_work_count = Work.count

          visit dashboard_form_work_versions_path

          FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_scholarly_works_draft(metadata)
          FeatureHelpers::DashboardForm.save_as_draft_and_exit

          expect(Work.count).to eq(initial_work_count + 1)

          new_work = Work.last
          expect(new_work.work_type).to eq 'article'
          expect(new_work.versions.length).to eq 1

          new_work_version = new_work.versions.last
          expect(page).to have_content(metadata[:title])
          expect(new_work_version.title).to eq metadata[:title]
          expect(new_work_version.version_number).to eq 1

          expect(page).to have_current_path(resource_path(new_work_version.uuid))
          expect(SolrIndexingJob).to have_received(:perform_later).at_least(:once)
        end
      end

      context 'when saving and_continuing' do
        it 'creates a new work with all fields provided' do
          initial_work_count = Work.count

          visit dashboard_form_work_versions_path

          FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_scholarly_works_draft(metadata)
          FeatureHelpers::DashboardForm.save_and_continue
          FeatureHelpers::DashboardForm.fill_in_scholarly_works_work_details(metadata)
          FeatureHelpers::DashboardForm.save_and_continue

          expect(Work.count).to eq(initial_work_count + 1)
          new_work = Work.last
          expect(new_work.work_type).to eq 'article'
          expect(new_work.versions.length).to eq 1

          new_work_version = new_work.versions.last
          expect(new_work_version.version_number).to eq 1
          expect(new_work_version.title).to eq metadata[:title]
          expect(new_work_version.description).to eq metadata[:description]
          expect(new_work_version.published_date).to eq metadata[:published_date]
          expect(new_work_version.keyword).to eq [metadata[:keyword]]
          expect(new_work_version.subtitle).to eq metadata[:subtitle]
          expect(new_work_version.publisher).to eq [metadata[:publisher]]
          expect(new_work_version.subject).to eq [metadata[:subject]]
          expect(new_work_version.language).to eq [metadata[:language]]
          expect(new_work_version.related_url).to eq [metadata[:related_url]]

          expect(page).to have_current_path(dashboard_form_contributors_path('work_version', new_work_version))
          expect(SolrIndexingJob).to have_received(:perform_later).at_least(:twice)
        end

        context 'with invalid data' do
          it 'does not save the data and rerenders the form with errors' do
            visit dashboard_form_work_versions_path

            FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_scholarly_works_draft(metadata)
            FeatureHelpers::DashboardForm.save_and_continue
            FeatureHelpers::DashboardForm.fill_in_scholarly_works_work_details(metadata)
            fill_in 'work_version_description', with: ''
            FeatureHelpers::DashboardForm.save_and_continue

            new_work_version = Work.last.versions.last

            expect(page).to have_current_path(dashboard_form_work_version_details_path(new_work_version))
            expect(page).to have_content 'Description is required to publish the work'
            expect(SolrIndexingJob).to have_received(:perform_later).once

            expect(new_work_version.description).to be_nil
            expect(new_work_version.publisher_statement).to be_nil
            expect(new_work_version.published_date).to be_nil
            expect(new_work_version.keyword).to be_empty
            expect(new_work_version.subtitle).to be_nil
            expect(new_work_version.version_name).to be_nil
            expect(new_work_version.publisher).to be_empty
            expect(new_work_version.subject).to be_empty
            expect(new_work_version.language).to be_empty
            expect(new_work_version.related_url).to be_empty
            expect(new_work_version.identifier).to be_empty
            expect(new_work_version.based_near).to be_empty
            expect(new_work_version.source).to be_empty
          end
        end
      end

      context 'when saving-and-continuing, then hitting cancel' do
        it 'returns to the resource page' do
          visit dashboard_form_work_versions_path

          FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_scholarly_works_draft(metadata)
          FeatureHelpers::DashboardForm.save_and_continue
          FeatureHelpers::DashboardForm.fill_in_scholarly_works_work_details(metadata)
          FeatureHelpers::DashboardForm.save_and_continue

          FeatureHelpers::DashboardForm.cancel

          expect(page).to have_content metadata[:title]
        end
      end

      context 'when the work type is an open access scholarly work', :js do
        before do
          @original_secret = ENV['ENABLE_OPEN_ACCESS_FEATURE']
          ENV['ENABLE_OPEN_ACCESS_FEATURE'] = 'true'
        end

        after do
          ENV['ENABLE_OPEN_ACCESS_FEATURE'] = @original_secret
        end

        it 'shows the open access checkbox' do
          visit dashboard_form_work_versions_path

          FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_scholarly_works_draft(metadata)
          expect(page).to have_field('open_access_upload_checkbox', type: 'checkbox')
          check 'open_access_upload_checkbox'
          FeatureHelpers::DashboardForm.save_and_continue
          expect(Work.last.versions.last.open_access_upload).to eq true
        end
      end

      context 'when the work type is not an open access scholarly work', :js do
        before do
          @original_secret = ENV['ENABLE_OPEN_ACCESS_FEATURE']
          ENV['ENABLE_OPEN_ACCESS_FEATURE'] = 'true'
        end

        after do
          ENV['ENABLE_OPEN_ACCESS_FEATURE'] = @original_secret
        end

        it 'does not show the open access checkbox' do
          visit dashboard_form_work_versions_path

          fill_in 'work_version_title', with: metadata[:title]
          select Work::Types.display('research_paper'), from: 'work_version_work_attributes_work_type'
          expect(page).to have_no_field('open_access_upload_checkbox', type: 'checkbox')
        end
      end
    end

    context 'when selecting a work type that uses the data and code deposit pathway' do
      it 'shows only the fields for data and code works' do
        visit dashboard_form_work_versions_path

        FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_data_and_code_draft(metadata)
        FeatureHelpers::DashboardForm.save_and_continue

        expect(page).to have_no_field('publisher_statement')
        expect(page).to have_no_field('work_version_identifier')
      end

      context 'when selecting a dataset as the worktype', :js do
        it 'shows a checkbox for contains_human_subjects' do
          visit dashboard_form_work_versions_path
          FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_data_and_code_draft(metadata)
          expect(page).to have_field('contains_human_subjects_checkbox', type: 'checkbox')
          check 'contains_human_subjects_checkbox'
          FeatureHelpers::DashboardForm.save_and_continue
          expect(Work.last.contains_human_subjects).to eq true
        end
      end

      context 'when selecting code as the worktype', :js do
        it 'does not show a checkbox for contains_human_subjects' do
          visit dashboard_form_work_versions_path

          fill_in 'work_version_title', with: 'test'
          select Work::Types.display('software_or_program_code'), from: 'work_version_work_attributes_work_type'

          expect(page).to have_no_field('contains_human_subjects_checkbox', type: 'checkbox')
          FeatureHelpers::DashboardForm.save_and_continue
          expect(Work.last.contains_human_subjects).to eq false
        end
      end

      context 'when selecting a work type not in the data and code pathway', :js do
        it 'does not show a checkbox for contains_human_subjects' do
          visit dashboard_form_work_versions_path

          fill_in 'work_version_title', with: 'test'
          select Work::Types.display('article'), from: 'work_version_work_attributes_work_type'

          expect(page).to have_no_field('contains_human_subjects_checkbox', type: 'checkbox')
          FeatureHelpers::DashboardForm.save_and_continue
          expect(Work.last.contains_human_subjects).to eq false
        end
      end

      context 'when saving as draft and exiting' do
        it 'creates a new work with all fields provided' do
          initial_work_count = Work.count

          visit dashboard_form_work_versions_path

          FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_data_and_code_draft(metadata)
          FeatureHelpers::DashboardForm.save_as_draft_and_exit

          expect(Work.count).to eq(initial_work_count + 1)

          new_work = Work.last
          expect(new_work.work_type).to eq 'dataset'
          expect(new_work.versions.length).to eq 1

          new_work_version = new_work.versions.last
          expect(page).to have_content(metadata[:title])
          expect(new_work_version.title).to eq metadata[:title]
          expect(new_work_version.version_number).to eq 1

          expect(page).to have_current_path(resource_path(new_work_version.uuid))
          expect(SolrIndexingJob).to have_received(:perform_later).at_least(:once)
        end
      end

      context 'when saving and_continuing' do
        it 'creates a new work with all fields provided' do
          initial_work_count = Work.count

          visit dashboard_form_work_versions_path

          FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_data_and_code_draft(metadata)
          FeatureHelpers::DashboardForm.save_and_continue
          FeatureHelpers::DashboardForm.fill_in_data_and_code_work_details(metadata)
          FeatureHelpers::DashboardForm.save_and_continue

          expect(Work.count).to eq(initial_work_count + 1)
          new_work = Work.last
          expect(new_work.work_type).to eq 'dataset'
          expect(new_work.versions.length).to eq 1

          new_work_version = new_work.versions.last
          expect(new_work_version.version_number).to eq 1
          expect(new_work_version.title).to eq metadata[:title]
          expect(new_work_version.description).to eq metadata[:description]
          expect(new_work_version.published_date).to eq metadata[:published_date]
          expect(new_work_version.keyword).to eq [metadata[:keyword]]
          expect(new_work_version.subtitle).to eq metadata[:subtitle]
          expect(new_work_version.publisher).to eq [metadata[:publisher]]
          expect(new_work_version.subject).to eq [metadata[:subject]]
          expect(new_work_version.language).to eq [metadata[:language]]
          expect(new_work_version.related_url).to eq [metadata[:related_url]]

          expect(page).to have_current_path(dashboard_form_contributors_path('work_version', new_work_version))
          expect(SolrIndexingJob).to have_received(:perform_later).at_least(:twice)
        end

        context 'with invalid data' do
          it 'does not save the data and rerenders the form with errors' do
            visit dashboard_form_work_versions_path

            FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_data_and_code_draft(metadata)
            FeatureHelpers::DashboardForm.save_and_continue
            FeatureHelpers::DashboardForm.fill_in_data_and_code_work_details(metadata)
            fill_in 'work_version_description', with: ''
            FeatureHelpers::DashboardForm.save_and_continue

            new_work_version = Work.last.versions.last

            expect(page).to have_current_path(dashboard_form_work_version_details_path(new_work_version))
            expect(page).to have_content 'Description is required to publish the work'
            expect(SolrIndexingJob).to have_received(:perform_later).once

            expect(new_work_version.description).to be_nil
            expect(new_work_version.published_date).to be_nil
            expect(new_work_version.keyword).to be_empty
            expect(new_work_version.subtitle).to be_nil
            expect(new_work_version.version_name).to be_nil
            expect(new_work_version.publisher).to be_empty
            expect(new_work_version.subject).to be_empty
            expect(new_work_version.language).to be_empty
            expect(new_work_version.related_url).to be_empty
            expect(new_work_version.identifier).to be_empty
            expect(new_work_version.based_near).to be_empty
            expect(new_work_version.source).to be_empty
          end
        end
      end

      context 'when saving-and-continuing, then hitting cancel' do
        it 'returns to the resource page' do
          visit dashboard_form_work_versions_path

          FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_data_and_code_draft(metadata)
          FeatureHelpers::DashboardForm.save_and_continue
          FeatureHelpers::DashboardForm.fill_in_data_and_code_work_details(metadata)
          FeatureHelpers::DashboardForm.save_and_continue

          FeatureHelpers::DashboardForm.cancel

          expect(page).to have_content metadata[:title]
        end
      end
    end

    context 'when selecting a work type that uses the grad_culminating_experiences deposit pathway' do
      it 'shows only the fields for grad_culminating_experiences works' do
        visit dashboard_form_work_versions_path

        FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_grad_culminating_experiences_draft(metadata)
        FeatureHelpers::DashboardForm.save_and_continue

        expect(page).to have_no_field('publisher_statement')
        expect(page).to have_no_field('work_version_based_near')
        expect(page).to have_no_field('work_version_source')
        expect(page).to have_no_field('work_version_version_name')
        expect(page).to have_field('work_version_sub_work_type')
        expect(page).to have_field('work_version_program')
        expect(page).to have_field('work_version_degree')
        expect(page).to have_field('work_version_keyword')
        expect(page).to have_field('work_version_related_url')
        expect(page).to have_field('work_version_language')
      end

      context 'when saving as draft and exiting' do
        it 'creates a new work with all fields provided' do
          initial_work_count = Work.count

          visit dashboard_form_work_versions_path

          FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_grad_culminating_experiences_draft(metadata)
          FeatureHelpers::DashboardForm.save_as_draft_and_exit

          expect(Work.count).to eq(initial_work_count + 1)

          new_work = Work.last
          expect(new_work.work_type).to eq 'masters_culminating_experience'
          expect(new_work.versions.length).to eq 1

          new_work_version = new_work.versions.last
          expect(page).to have_content(metadata[:title])
          expect(new_work_version.title).to eq metadata[:title]
          expect(new_work_version.version_number).to eq 1

          expect(page).to have_current_path(resource_path(new_work_version.uuid))
          expect(SolrIndexingJob).to have_received(:perform_later).at_least(:once)
        end
      end

      context 'when saving and_continuing' do
        it 'creates a new work with all fields provided' do
          initial_work_count = Work.count

          visit dashboard_form_work_versions_path

          FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_grad_culminating_experiences_draft(metadata)
          FeatureHelpers::DashboardForm.save_and_continue
          FeatureHelpers::DashboardForm.fill_in_grad_culminating_experiences_work_details(metadata)
          FeatureHelpers::DashboardForm.save_and_continue

          expect(Work.count).to eq(initial_work_count + 1)
          new_work = Work.last
          expect(new_work.work_type).to eq 'masters_culminating_experience'
          expect(new_work.versions.length).to eq 1

          new_work_version = new_work.versions.last

          expect(new_work_version.version_number).to eq 1
          expect(new_work_version.title).to eq metadata[:title]
          expect(new_work_version.description).to eq metadata[:description]
          expect(new_work_version.published_date).to eq metadata[:published_date]
          expect(new_work_version.sub_work_type).to eq metadata[:sub_work_type]
          expect(new_work_version.program).to eq metadata[:program]
          expect(new_work_version.degree).to eq metadata[:degree]
          expect(new_work_version.keyword).to eq [metadata[:keyword]]

          expect(page).to have_current_path(dashboard_form_contributors_path('work_version', new_work_version))
          expect(SolrIndexingJob).to have_received(:perform_later).at_least(:twice)
        end

        context 'with invalid data' do
          it 'does not save the data and rerenders the form with errors' do
            visit dashboard_form_work_versions_path

            FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_grad_culminating_experiences_draft(metadata)
            FeatureHelpers::DashboardForm.save_and_continue
            FeatureHelpers::DashboardForm.fill_in_grad_culminating_experiences_work_details(metadata)
            fill_in 'work_version_description', with: ''
            FeatureHelpers::DashboardForm.save_and_continue

            new_work_version = Work.last.versions.last

            expect(page).to have_current_path(dashboard_form_work_version_details_path(new_work_version))
            expect(page).to have_content 'Description is required to publish the work'
            expect(SolrIndexingJob).to have_received(:perform_later).once

            expect(new_work_version.description).to be_nil
            expect(new_work_version.published_date).to be_nil
            expect(new_work_version.sub_work_type).to be_nil
            expect(new_work_version.program).to be_nil
            expect(new_work_version.degree).to be_nil
          end
        end
      end

      context 'when saving-and-continuing, then hitting cancel' do
        it 'returns to the resource page' do
          visit dashboard_form_work_versions_path

          FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_grad_culminating_experiences_draft(metadata)
          FeatureHelpers::DashboardForm.save_and_continue
          FeatureHelpers::DashboardForm.fill_in_grad_culminating_experiences_work_details(metadata)
          FeatureHelpers::DashboardForm.save_and_continue

          FeatureHelpers::DashboardForm.cancel

          expect(page).to have_content metadata[:title]
        end
      end
    end

    context 'when changing the work type to a different pathway' do
      it 'removes only values for fields specific to the former pathway' do
        visit dashboard_form_work_versions_path

        FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_grad_culminating_experiences_draft(metadata)
        FeatureHelpers::DashboardForm.save_and_continue
        FeatureHelpers::DashboardForm.fill_in_grad_culminating_experiences_work_details(metadata)
        FeatureHelpers::DashboardForm.save_and_continue

        new_work = Work.last
        expect(new_work.work_type).to eq 'masters_culminating_experience'
        expect(new_work.versions.length).to eq 1

        new_work_version = new_work.versions.last

        expect(new_work_version.version_number).to eq 1
        expect(new_work_version.title).to eq metadata[:title]
        expect(new_work_version.description).to eq metadata[:description]
        expect(new_work_version.published_date).to eq metadata[:published_date]
        expect(new_work_version.sub_work_type).to eq metadata[:sub_work_type]
        expect(new_work_version.program).to eq metadata[:program]
        expect(new_work_version.degree).to eq metadata[:degree]
        expect(new_work_version.keyword).to eq [metadata[:keyword]]

        click_on 'Work Type'

        FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_scholarly_works_draft(metadata)
        FeatureHelpers::DashboardForm.save_and_continue

        expect(new_work.reload.work_type).to eq 'article'
        expect(new_work.reload.versions.length).to eq 1
        expect(new_work_version.reload.version_number).to eq 1
        expect(new_work_version.reload.title).to eq metadata[:title]
        expect(new_work_version.reload.description).to eq metadata[:description]
        expect(new_work_version.reload.published_date).to eq metadata[:published_date]
        expect(new_work_version.reload.sub_work_type).to be_nil
        expect(new_work_version.reload.program).to be_nil
        expect(new_work_version.reload.degree).to be_nil
        expect(new_work_version.reload.keyword).to eq [metadata[:keyword]]
      end
    end

    context 'when selecting a work type that uses the instrument deposit pathway' do
      it 'shows only the fields for instrument works' do
        visit dashboard_form_work_versions_path

        FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_instrument_draft(metadata)
        FeatureHelpers::DashboardForm.save_and_continue

        expect(page).to have_no_field('publisher_statement')
        expect(page).to have_no_field('work_version_based_near')
        expect(page).to have_no_field('work_version_source')
        expect(page).to have_no_field('work_version_version_name')
        expect(page).to have_field('work_version_model')
      end

      it 'displays helper text about the instrument', :js do
        visit dashboard_form_work_versions_path

        FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_instrument_draft(metadata)
        expect(page).to have_content('Use the instrument name as the work title')
      end

      context 'when saving as draft and exiting' do
        it 'creates a new work with all fields provided' do
          initial_work_count = Work.count

          visit dashboard_form_work_versions_path

          FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_instrument_draft(metadata)
          FeatureHelpers::DashboardForm.save_as_draft_and_exit

          expect(Work.count).to eq(initial_work_count + 1)

          new_work = Work.last
          expect(new_work.work_type).to eq 'instrument'
          expect(new_work.versions.length).to eq 1

          new_work_version = new_work.versions.last
          expect(page).to have_content(metadata[:title])
          expect(new_work_version.title).to eq metadata[:title]
          expect(new_work_version.version_number).to eq 1

          expect(page).to have_current_path(resource_path(new_work_version.uuid))
          expect(SolrIndexingJob).to have_received(:perform_later).at_least(:once)
        end
      end

      context 'when saving and_continuing' do
        it 'creates a new work with all fields provided' do
          initial_work_count = Work.count

          visit dashboard_form_work_versions_path

          FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_instrument_draft(metadata)
          FeatureHelpers::DashboardForm.save_and_continue
          FeatureHelpers::DashboardForm.fill_in_instrument_work_details(metadata)
          FeatureHelpers::DashboardForm.save_and_continue
          FeatureHelpers::DashboardForm.fill_in_instrument_contributors(metadata)
          FeatureHelpers::DashboardForm.save_and_continue

          expect(Work.count).to eq(initial_work_count + 1)
          new_work = Work.last
          expect(new_work.work_type).to eq 'instrument'
          expect(new_work.versions.length).to eq 1

          new_work_version = new_work.versions.last

          expect(new_work_version.version_number).to eq 1
          expect(new_work_version.title).to eq metadata[:title]
          expect(new_work_version.owner).to eq metadata[:owner]
          expect(new_work_version.manufacturer).to eq metadata[:manufacturer]
          expect(new_work_version.model).to eq metadata[:model]

          expect(page).to have_current_path(dashboard_form_files_path(new_work_version))
          expect(SolrIndexingJob).to have_received(:perform_later).at_least(3).times
        end

        context 'with invalid data' do
          it 'does not save the data and rerenders the form with errors' do
            visit dashboard_form_work_versions_path

            FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_instrument_draft(metadata)
            FeatureHelpers::DashboardForm.save_and_continue
            FeatureHelpers::DashboardForm.fill_in_instrument_work_details(metadata)
            fill_in 'work_version_description', with: ''
            FeatureHelpers::DashboardForm.save_and_continue

            new_work_version = Work.last.versions.last

            expect(page).to have_current_path(dashboard_form_work_version_details_path(new_work_version))
            expect(page).to have_content 'Description is required to publish the work'
            expect(SolrIndexingJob).to have_received(:perform_later).once

            expect(new_work_version.description).to be_nil
            expect(new_work_version.published_date).to be_nil
            expect(new_work_version.subtitle).to be_nil
            expect(new_work_version.version_name).to be_nil
            expect(new_work_version.publisher).to be_empty
            expect(new_work_version.subject).to be_empty
            expect(new_work_version.language).to be_empty
            expect(new_work_version.related_url).to be_empty
            expect(new_work_version.identifier).to be_empty
            expect(new_work_version.based_near).to be_empty
            expect(new_work_version.source).to be_empty
          end
        end
      end

      context 'when saving-and-continuing, then hitting cancel' do
        it 'returns to the resource page' do
          visit dashboard_form_work_versions_path

          FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_instrument_draft(metadata)
          FeatureHelpers::DashboardForm.save_and_continue
          FeatureHelpers::DashboardForm.fill_in_instrument_work_details(metadata)
          FeatureHelpers::DashboardForm.save_and_continue

          FeatureHelpers::DashboardForm.cancel

          expect(page).to have_content metadata[:title]
        end
      end
    end
  end

  describe 'The Work Details tab for an existing draft work' do
    let(:work) { create(:work, work_type: 'article', versions_count: 1, has_draft: true) }
    let(:work_version) { work.versions.first }
    let(:user) { work_version.work.depositor.user }

    context 'when saving as draft and exiting' do
      it 'creates a new work with all fields provided' do
        initial_work_count = Work.count

        visit dashboard_form_work_version_type_path(work_version)

        FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_draft(metadata)
        FeatureHelpers::DashboardForm.save_as_draft_and_exit

        expect(page).to have_current_path(resource_path(work_version.uuid))
        expect(Work.count).to eq(initial_work_count)
        expect(page).to have_no_button('Request Curation')

        work_version.reload
        expect(work_version.title).to eq metadata[:title]
        expect(SolrIndexingJob).to have_received(:perform_later).once
      end
    end

    context 'when saving and_continuing' do
      it 'creates a new work with all fields provided' do
        visit dashboard_form_work_version_type_path(work_version)

        FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_draft(metadata)
        FeatureHelpers::DashboardForm.save_and_continue
        FeatureHelpers::DashboardForm.fill_in_work_details(metadata)
        FeatureHelpers::DashboardForm.save_and_continue

        work_version.reload
        expect(work_version.version_number).to eq 1
        expect(work_version.title).to eq metadata[:title]
        expect(work_version.description).to eq metadata[:description]
        expect(work_version.published_date).to eq metadata[:published_date]
        expect(work_version.keyword).to eq [metadata[:keyword]]
        expect(work_version.subtitle).to eq metadata[:subtitle]
        expect(work_version.version_name).to eq metadata[:version_name]
        expect(work_version.publisher).to eq [metadata[:publisher]]
        expect(work_version.subject).to eq [metadata[:subject]]
        expect(work_version.language).to eq [metadata[:language]]
        expect(work_version.related_url).to eq [metadata[:related_url]]
        expect(work_version.based_near).to eq [metadata[:based_near]]
        expect(work_version.source).to eq [metadata[:source]]

        expect(page).to have_current_path(dashboard_form_contributors_path('work_version', work_version))
        expect(SolrIndexingJob).to have_received(:perform_later).twice
      end
    end

    context 'when navigating away from unsaved changes', :js do
      it 'warns the user' do
        visit dashboard_form_work_version_type_path(work_version)

        fill_in 'work_version_title', with: "Changed #{metadata[:title]}"

        dismiss_confirm(I18n.t!('dashboard.form.unsaved_changes_prompt')) do
          click_on I18n.t!('dashboard.form.tabs.contributors')
        end

        expect(page).to have_current_path(dashboard_form_work_version_type_path(work_version))

        accept_confirm(I18n.t!('dashboard.form.unsaved_changes_prompt')) do
          click_on I18n.t!('dashboard.form.tabs.contributors')
        end

        expect(page).to have_current_path(dashboard_form_contributors_path('work_version', work_version))
        expect(SolrIndexingJob).not_to have_received(:perform_later)
      end
    end

    context 'when metadata has been imported', :js do
      before do
        @original_secret = ENV['ENABLE_OPEN_ACCESS_FEATURE']
        ENV['ENABLE_OPEN_ACCESS_FEATURE'] = 'true'
        work_version.update!(imported_metadata_from_rmd: true)
      end

      after do
        ENV['ENABLE_OPEN_ACCESS_FEATURE'] = @original_secret
      end

      it 'displays the open access checkbox in readonly' do
        visit dashboard_form_work_version_type_path(work_version)
        expect(page).to have_field('open_access_upload_checkbox', type: 'checkbox', disabled: true)
      end

      context 'when the user is an admin' do
        let(:user) { create(:user, :admin) }

        it 'displays the open access checkbox without disabling it' do
          visit dashboard_form_work_version_type_path(work_version)
          expect(page).to have_field('open_access_upload_checkbox', type: 'checkbox', disabled: false)
        end
      end
    end

    context 'when open access upload is already true', :js do
      before do
        @original_secret = ENV['ENABLE_OPEN_ACCESS_FEATURE']
        ENV['ENABLE_OPEN_ACCESS_FEATURE'] = 'true'
        work_version.update!(open_access_upload: true)
      end

      after do
        ENV['ENABLE_OPEN_ACCESS_FEATURE'] = @original_secret
      end

      it 'disables the open access checkbox' do
        visit dashboard_form_work_version_type_path(work_version)

        expect(page).to have_field('open_access_upload_checkbox', type: 'checkbox', disabled: true, checked: true)
      end

      context 'when the user is an admin' do
        let(:user) { create(:user, :admin) }

        it 'displays the open access checkbox without disabling it' do
          visit dashboard_form_work_version_type_path(work_version)

          expect(page).to have_field('open_access_upload_checkbox', type: 'checkbox', disabled: false, checked: true)
        end
      end
    end

    context 'when human subjects is already true', :js do
      before do
        work_version.work.update!(contains_human_subjects: true)
      end

      it 'disables the open access checkbox' do
        visit dashboard_form_work_version_type_path(work_version)
        FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_data_and_code_draft(metadata)

        expect(page).to have_field('contains_human_subjects_checkbox', type: 'checkbox', disabled: true, checked: true)
      end

      context 'when the user is an admin' do
        let(:user) { create(:user, :admin) }

        it 'displays the open access checkbox without disabling it' do
          visit dashboard_form_work_version_type_path(work_version)
          FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_data_and_code_draft(metadata)

          expect(page).to have_field('contains_human_subjects_checkbox', type: 'checkbox', disabled: false, checked: true)
        end
      end
    end

    context 'when editing a non-initial draft version', :js do
      let(:work) { create(:work, work_type: 'article', versions_count: 2, has_draft: true) }

      before do
        @original_secret = ENV['ENABLE_OPEN_ACCESS_FEATURE']
        ENV['ENABLE_OPEN_ACCESS_FEATURE'] = 'true'
      end

      after do
        ENV['ENABLE_OPEN_ACCESS_FEATURE'] = @original_secret
      end

      it 'does not display the open access checkbox' do
        expect(work_version).not_to be_initial_draft

        visit dashboard_form_work_version_type_path(work_version)

        expect(page).to have_no_field('open_access_upload_checkbox', type: 'checkbox')
      end
    end
  end

  describe 'The Contributors tab', :js do
    let(:work_version) { create(:work_version, :initial_draft) }
    let(:user) { work_version.work.depositor.user }
    let(:actor) { work_version.work.depositor }

    context 'with an initial draft version' do
      it 'includes the current user as a creator and adds additional contributors' do
        visit dashboard_form_contributors_path('work_version', work_version)

        expect(work_version.creators).to be_empty

        within('#creators') do
          expect(page).to have_content('Creator 1')
          expect(find_field('Display Name').value).to eq("#{actor.given_name} #{actor.surname}")
          expect(page).to have_field('Given Name')
          expect(page).to have_field('Family Name')
          expect(page).to have_field('Email')
          expect(page).to have_content("Access Account: #{actor.psu_id}")
          expect(page).to have_field('Affiliation', with: ResearchOrganization::PENN_STATE_NAME, readonly: true)
        end

        expect(page).to have_no_button('Request Curation')

        fill_in 'work_version_contributor', with: metadata[:contributor]

        FeatureHelpers::DashboardForm.save_and_continue

        work_version.reload
        expect(work_version.creators.map(&:actor)).to contain_exactly(actor)
        expect(work_version.creators.map(&:display_name)).to contain_exactly(actor.display_name)
        expect(work_version.creators.first.research_organizations).to contain_exactly(ResearchOrganization.penn_state)
        expect(work_version.contributor).to eq [metadata[:contributor]]

        expect(page).to have_current_path(dashboard_form_files_path(work_version))
        expect(SolrIndexingJob).to have_received(:perform_later).once
      end
    end

    context 'when adding additional users from Penn State', :vcr do
      it 'inserts the Penn State person as a creator into the form' do
        visit dashboard_form_contributors_path('work_version', work_version)

        expect(work_version.creators).to be_empty

        within('#creators') do
          expect(page).to have_content('Creator 1')
          expect(page).to have_field('Display Name', count: 1)
        end

        FeatureHelpers::DashboardForm.search_creators('kiessling')

        within('.algolia-autocomplete') do
          expect(page).to have_content('Alex Kiessling')
          expect(page).to have_content('Joli Kiessling')
          expect(page).to have_content('Benjamin Mathew Kiessling')
        end

        within('.aa-dataset-1') do
          all('*', text: 'Access Account: ajk5603')[2].click
        end

        within('#creators') do
          expect(page).to have_content('Creator 1')
          expect(page).to have_content('Creator 2')
          expect(page).to have_field('Display Name', count: 2)
          expect(page).to have_content('Access Account: ajk5603')
          expect(page).to have_field('Affiliation', with: ResearchOrganization::PENN_STATE_NAME, readonly: true, count: 2)
        end

        FeatureHelpers::DashboardForm.save_and_continue

        work_version.reload
        expect(work_version.creators[0].actor).to be_present
        expect(work_version.creators[0].display_name).to eq(actor.display_name)
        expect(work_version.creators[0].research_organizations).to contain_exactly(ResearchOrganization.penn_state)
        expect(work_version.creators[1].actor).to be_present
        expect(work_version.creators[1].display_name).to eq('Alex Kiessling')
        expect(work_version.creators[1].research_organizations).to contain_exactly(ResearchOrganization.penn_state)

        expect(page).to have_current_path(dashboard_form_files_path(work_version))
        expect(SolrIndexingJob).to have_received(:perform_later).once
      end
    end

    context 'when adding additional users with an orcid id', :vcr do
      it 'inserts the Orcid person as a creator into the form' do
        visit dashboard_form_contributors_path('work_version', work_version)

        expect(work_version.creators).to be_empty

        within('#creators') do
          expect(page).to have_content('Creator 1')
          expect(page).to have_field('Display Name', count: 1)
        end

        FeatureHelpers::DashboardForm.search_creators('0000-0001-8485-6532')

        within('.algolia-autocomplete') do
          expect(page).to have_content('Adam Wead')
        end

        find_all('.aa-suggestion').first.click

        within('#creators') do
          expect(page).to have_content('Creator 1')
          expect(page).to have_content('Creator 2')
          expect(page).to have_field('Display Name', count: 2)
          expect(page).to have_content('ORCiD: 0000-0001-8485-6532')
          expect(page).to have_field('Affiliation', count: 1)
        end

        within(page.find_all('.nested-fields').last) do
          expect(page).to have_no_field('Affiliation')
        end

        FeatureHelpers::DashboardForm.save_and_continue

        work_version.reload
        expect(work_version.creators[0].actor).to be_present
        expect(work_version.creators[0].display_name).to eq(actor.display_name)
        expect(work_version.creators[0].research_organizations).to contain_exactly(ResearchOrganization.penn_state)
        expect(work_version.creators[1].actor).to be_present
        expect(work_version.creators[1].display_name).to eq('Dr. Adam Wead')
        expect(work_version.creators[1].research_organizations).to be_empty

        expect(page).to have_current_path(dashboard_form_files_path(work_version))
        expect(SolrIndexingJob).to have_received(:perform_later).once
      end
    end

    context 'when adding existing actors from Scholarsphere', :vcr do
      # Use a fixed surname so we can record a consistent VCR response from Penn State's identity service
      let!(:existing_actor) { create(:actor, surname: 'Doofus') }

      it 'inserts the local Scholarsphere actor as a creator into the form' do
        visit dashboard_form_contributors_path('work_version', work_version)

        expect(work_version.creators).to be_empty
        within('#creators') do
          expect(page).to have_content('Creator 1')
          expect(page).to have_field('Display Name', count: 1)
        end

        FeatureHelpers::DashboardForm.search_creators(existing_actor.surname)

        within('.algolia-autocomplete') do
          expect(page).to have_content(existing_actor.display_name)
        end

        find_all('.aa-suggestion').first.click

        within('#creators') do
          expect(page).to have_content('Creator 1')
          expect(page).to have_content('Creator 2')
          expect(page).to have_field('Display Name', count: 2)
          expect(page).to have_content("Access Account: #{existing_actor.psu_id}")
        end

        FeatureHelpers::DashboardForm.save_and_continue

        work_version.reload
        expect(work_version.creators[0].actor).to be_present
        expect(work_version.creators[0].display_name).to eq(actor.display_name)
        expect(work_version.creators[1].actor).to be_present
        expect(work_version.creators[1].display_name).to eq(existing_actor.display_name)

        expect(page).to have_current_path(dashboard_form_files_path(work_version))
        expect(SolrIndexingJob).to have_received(:perform_later).once
      end
    end

    context 'when the creator is not found', :vcr do
      let(:metadata) { attributes_for(:actor) }

      it 'creates a new one and enters it into the form' do
        visit dashboard_form_contributors_path('work_version', work_version)

        expect(work_version.creators).to be_empty
        within('#creators') do
          expect(page).to have_content('Creator 1')
          expect(page).to have_field('Display Name', count: 1)
        end

        FeatureHelpers::DashboardForm.search_creators('nobody')

        within('.algolia-autocomplete') do
          expect(page).to have_content('No results')
        end

        find_all('.aa-suggestion').first.click

        within('#creators') do
          expect(page).to have_content('Creator 1')
          expect(page).to have_content('Creator 2')
          expect(page).to have_field('Display Name', count: 2)
          expect(page).to have_field('Display Name', with: 'nobody')
          expect(page).to have_content('Unidentified')
        end

        within(page.find_all('.nested-fields').last) do
          expect(page).to have_no_field('Affiliation')
          fill_in('Display Name', with: "#{metadata[:given_name]} #{metadata[:surname]}")
          fill_in('Given Name', with: metadata[:given_name])
          fill_in('Family Name', with: metadata[:surname])
          fill_in('Email', with: metadata[:email])
        end

        FeatureHelpers::DashboardForm.save_and_continue

        work_version.reload
        expect(work_version.creators[0].actor).to be_present
        expect(work_version.creators[0].display_name).to eq(actor.display_name)
        expect(work_version.creators[1].actor).not_to be_present
        expect(work_version.creators[1].given_name).to eq(metadata[:given_name])
        expect(work_version.creators[1].surname).to eq(metadata[:surname])
        expect(work_version.creators[1].research_organizations).to be_empty

        expect(page).to have_current_path(dashboard_form_files_path(work_version))
        expect(SolrIndexingJob).to have_received(:perform_later).once
      end
    end

    context 'when removing creators from an existing draft' do
      let(:work_version) { create(:work_version, :initial_draft, :with_creators, creator_count: 2) }
      let(:creators) { work_version.creators }

      it 'removes the creator from the work' do
        visit dashboard_form_contributors_path('work_version', work_version)

        expect(work_version.creators.map(&:surname)).to eq(creators.map(&:surname))
        within('#creators') do
          expect(page).to have_content('Creator 1')
          expect(page).to have_content('Creator 2')
          expect(page).to have_field('Display Name', count: 2)
        end

        page.find_all('.remove_fields').first.click
        within('#creators') do
          expect(page).to have_content('Creator 1')
          expect(page).to have_no_content('Creator 2')
          expect(page).to have_field('Display Name', count: 1)
        end

        FeatureHelpers::DashboardForm.save_and_continue

        expect(work_version.reload.creators.map(&:surname)).to contain_exactly(creators.last.surname)
        expect(page).to have_current_path(dashboard_form_files_path(work_version))
        expect(SolrIndexingJob).to have_received(:perform_later).once
      end
    end

    context 'when re-ordering creators' do
      let(:work_version) { create(:work_version, :initial_draft, :with_creators, creator_count: 2) }

      before do
        creator_a, creator_b = work_version.creators

        creator_a.update!(display_name: 'Creator A', position: 1)
        creator_b.update!(display_name: 'Creator B', position: 2)
      end

      it 'saves the creator ordering' do
        visit dashboard_form_contributors_path('work_version', work_version)

        # Sanity Check
        expect(work_version.reload.creators.map(&:display_name)).to eq(['Creator A', 'Creator B'])

        page.find_all('.js-move-down').first.click
        FeatureHelpers::DashboardForm.save_and_continue

        expect(work_version.reload.creators.map(&:display_name)).to eq(['Creator B', 'Creator A'])
        expect(SolrIndexingJob).to have_received(:perform_later).once
      end
    end

    context 'when re-saving a PSU creator that already has a Penn State affiliation' do
      let(:work_version) { create(:work_version, :initial_draft) }
      let!(:creator) { create(:authorship, resource: work_version, actor: actor) }

      before do
        create(:authorship_affiliation,
               authorship: creator,
               research_organization: ResearchOrganization.penn_state)
      end

      it 'saves without creating duplicate affiliations' do
        visit dashboard_form_contributors_path('work_version', work_version)

        expect {
          FeatureHelpers::DashboardForm.save_and_continue
        }.not_to change(AuthorshipAffiliation, :count)

        expect(creator.reload.research_organizations).to contain_exactly(ResearchOrganization.penn_state)
        expect(page).to have_current_path(dashboard_form_files_path(work_version))
      end
    end
  end

  describe 'The Files tab', :js do
    let(:work) { create(:work, versions_count: 1) }
    let(:work_version) { work.versions.first }
    let(:user) { work_version.work.depositor.user }

    describe 'external entry guidance' do
      it 'displays onboarding guidance when arriving from an external redirect' do
        visit dashboard_form_files_path(work_version, external_entry: true)

        expect(page).to have_content(I18n.t!('dashboard.form.files.edit.external_entry.heading'))
        expect(page).to have_content(I18n.t!('dashboard.form.files.edit.external_entry.message'))
      end

      it 'does not display onboarding guidance during normal navigation' do
        visit dashboard_form_files_path(work_version)

        expect(page).to have_no_content(I18n.t!('dashboard.form.files.edit.external_entry.heading'))
      end
    end

    describe 'accessibility privacy notice' do
      it 'expands to display full privacy notice' do
        visit dashboard_form_files_path(work_version)

        expect(page).to have_content(I18n.t!('dashboard.form.details.privacy_notice.header'))
        expect(page).to have_no_content(I18n.t!('dashboard.form.details.privacy_notice.description'))
        expect(page).to have_no_content(I18n.t!('dashboard.form.details.privacy_notice.adobe'))
        expect(page).to have_no_content(I18n.t!('dashboard.form.details.privacy_notice.aws'))
        expect(page).to have_no_content(I18n.t!('dashboard.form.details.privacy_notice.manual_review'))

        find('summary', text: I18n.t!('dashboard.form.details.privacy_notice.header')).click

        expect(page).to have_content(I18n.t!('dashboard.form.details.privacy_notice.description'))
        expect(page).to have_content(I18n.t!('dashboard.form.details.privacy_notice.adobe'))
        expect(page).to have_content(I18n.t!('dashboard.form.details.privacy_notice.aws'))
        expect(page).to have_content(I18n.t!('dashboard.form.details.privacy_notice.manual_review'))
      end
    end

    describe 'uploading an image' do
      it 'requires alt text to be submitted and works' do
        visit dashboard_form_files_path(work_version)

        expect(page).to have_css('.uppy-Dashboard-AddFiles', wait: 30)

        # @note For some reason there are two 'files[]' hidden inputs, but it's only happens in the test environment.
        page
          .first('.uppy-Dashboard-input', visible: false)
          .attach_file(Rails.root.join('spec', 'fixtures', 'image.png'))

        # Wait for alt text form
        expect(page).to have_css('#uppy-Dashboard-FileCard-input-alt_text', wait: 30)

        click_on 'Save changes'

        expect(page).to have_content('Please provide alt text for the image')

        fill_in 'uppy-Dashboard-FileCard-input-alt_text', with: 'Test alt text'

        click_on 'Save changes'

        # Wait for file to finish uploading
        expect(page).to have_css('.uppy-DashboardContent-title', text: 'Upload complete', wait: 30)

        within('.uppy-Dashboard-files') do
          expect(page).to have_content('image.png')
        end

        # Save, reload the page, and ensure that it's now in the files table
        FeatureHelpers::DashboardForm.save_as_draft_and_exit

        # test that the page count metadata was not set since it's not a pdf
        expect(work_version.file_resources.last.file_data.dig('metadata', 'page_count')).to be_nil

        # The save flow should enqueue indexing once for the work and once for the file.
        expect(SolrIndexingJob).to have_received(:perform_later).with(instance_of(WorkVersion)).once
        expect(SolrIndexingJob).to have_received(:perform_later).with(instance_of(FileResource)).once

        expect(FileResource.last.file.metadata['alt_text']).to eq('Test alt text')

        visit dashboard_form_files_path(work_version)

        within('.table') do
          expect(page).to have_content('image.png')
          expect(page).to have_content('Test alt text')
          expect(page).to have_content('62.5 KB')
          expect(page).to have_content('image/png')
          expect(page).to have_content('Needs manual review')
        end

        # Try to re-upload the same file again
        page
          .first('.uppy-Dashboard-input', visible: false)
          .attach_file(Rails.root.join('spec', 'fixtures', 'image.png'))

        within('.uppy-Informer') do
          expect(page).to have_content('Error: image.png already exists in this version', wait: 30)
        end

        expect(page).to have_no_button('Request Curation')
      end
    end

    describe 'uploading a PDF' do
      it 'works' do
        visit dashboard_form_files_path(work_version)

        # Upload a file
        FeatureHelpers::DashboardForm.upload_file(Rails.root.join('spec', 'fixtures', 'ipsum.pdf'))
        within('.uppy-Dashboard-files') do
          expect(page).to have_content('ipsum.pdf')
        end

        # Save, reload the page, and ensure that it's now in the files table
        FeatureHelpers::DashboardForm.save_as_draft_and_exit

        # test that the page count metadata was extracted and saved
        expect(work_version.file_resources.last.file_data.dig('metadata', 'page_count')).to eq 1

        # The save flow should enqueue indexing once for the work and once for the file.
        expect(SolrIndexingJob).to have_received(:perform_later).with(instance_of(WorkVersion)).once
        expect(SolrIndexingJob).to have_received(:perform_later).with(instance_of(FileResource)).once

        visit dashboard_form_files_path(work_version)

        within('.table') do
          expect(page).to have_no_content('Alt Text')
          expect(page).to have_content('ipsum.pdf')
          expect(page).to have_content('16.4 KB')
          expect(page).to have_content('application/pdf')
          expect(page).to have_no_content('Needs manual review')
        end

        # Try to re-upload the same file again
        page
          .first('.uppy-Dashboard-input', visible: false)
          .attach_file(Rails.root.join('spec', 'fixtures', 'ipsum.pdf'))

        within('.uppy-Informer') do
          until page.has_content?('Error: ipsum.pdf already exists in this version')
            sleep 0.1
          end
        end

        expect(page).to have_no_button('Request Curation')
      end
    end

    describe 'queuing an accessibility check' do
      before do
        allow(AccessibilityCheckJob).to receive(:perform_later)
        visit dashboard_form_files_path(work_version)
      end

      context 'when saving an uploaded pdf' do
        it 'kicks off an AccessibilityCheckJob' do
          FeatureHelpers::DashboardForm.upload_file(Rails.root.join('spec', 'fixtures', 'ipsum.pdf'))

          FeatureHelpers::DashboardForm.save_as_draft_and_exit
          while FileResource.last.nil?
            sleep 0.1
          end
          file_resource_id = FileResource.last.id
          expect(AccessibilityCheckJob).to have_received(:perform_later).with(file_resource_id)
        end
      end

      context 'when saving an uploaded non-pdf (png)' do
        it 'does not kick off an AccessibilityCheckJob' do
          FeatureHelpers::DashboardForm.upload_image(Rails.root.join('spec', 'fixtures', 'image.png'))

          FeatureHelpers::DashboardForm.save_as_draft_and_exit
          while FileResource.last.nil?
            sleep 0.1
          end
          file_resource_id = FileResource.last.id
          expect(AccessibilityCheckJob).not_to have_received(:perform_later).with(file_resource_id)
        end
      end
    end

    context 'when a work is in the data & code pathway' do
      let(:work) { create(:work, versions_count: 1) }
      let(:work_version) { work.versions.first }
      let(:user) { work.depositor.user }

      it 'displays helper text' do
        visit dashboard_form_files_path(work_version)

        expect(page).to have_content(I18n.t!('dashboard.form.details.readme.header'))
        expect(page).to have_content(I18n.t!('dashboard.form.details.readme.format'))
        expect(page).to have_content(I18n.t!('dashboard.form.details.readme.zip'))
        expect(page).to have_link('ScholarSphere README template', href: 'https://docs.scholarsphere.psu.edu/deposit-prepare-work/writing-readme/')
      end
    end

    context 'when a work is not in the data & code pathway' do
      let(:work) { create(:work, :article, versions_count: 1) }
      let(:work_version) { work.versions.first }
      let(:user) { work.depositor.user }

      it 'does not display helper text' do
        visit dashboard_form_files_path(work_version)

        expect(page).to have_no_content(I18n.t!('dashboard.form.details.readme.header'))
        expect(page).to have_no_content(I18n.t!('dashboard.form.details.readme.format'))
        expect(page).to have_no_content(I18n.t!('dashboard.form.details.readme.zip'))
        expect(page).to have_no_link(I18n.t!('dashboard.form.details.readme.documentation'), href: 'https://docs.scholarsphere.psu.edu/deposit-prepare-work/writing-readme/')
      end
    end
  end

  describe 'The Publish tab' do
    context 'when required contributor fields are blank', :js do
      let(:work_version) { create(:work_version, :article, :able_to_be_published) }
      let(:user) { work_version.work.depositor.user }

      it 'does not open the publish dialog and keeps focus on form validation' do
        visit dashboard_form_publish_path(work_version)

        fill_in 'work_version_creators_attributes_0_given_name', with: ''

        click_on I18n.t!('dashboard.form.actions.publish.button')

        expect(page).to have_no_css('dialog#hidden-publish-dialog[open]')

        fill_in 'work_version_creators_attributes_0_given_name', with: 'Firstname'
        fill_in 'work_version_creators_attributes_0_surname', with: 'Lastname'

        click_on I18n.t!('dashboard.form.actions.publish.button')

        expect(page).to have_css('dialog#hidden-publish-dialog[open]')
      end
    end

    context 'when submitting the form with publication errors' do
      let(:work) { create(:work) }
      let(:user) { work.depositor.user }
      let(:work_version) { create(:work_version, :draft) }

      before { work.versions = [work_version] }

      # RSpec mocks _cumulatively_ record the number of times they've been called,
      # we need a way to say "from this exact point, you should have been called
      # once." We accomplish this by tearing down the mock and setting it back up.
      def mock_solr_indexing_job
        RSpec::Mocks.space.proxy_for(SolrIndexingJob)&.reset

        allow(SolrIndexingJob).to receive(:perform_later).and_call_original
      end

      it 'does NOT publish the work, but DOES save the changes to the draft' do
        visit dashboard_form_publish_path(work_version)

        mock_solr_indexing_job

        fill_in 'work_version_published_date', with: 'this is not a valid date'
        FeatureHelpers::DashboardForm.publish

        expect(SolrIndexingJob).not_to have_received(:perform_later)

        expect(page).to have_current_path(dashboard_form_publish_path(work_version))

        within '#error_explanation' do
          expect(page).to have_content(I18n.t!('errors.messages.invalid_edtf'))
        end

        within '.footer--actions' do
          expect(page).to have_button(I18n.t!('dashboard.form.actions.publish.button'))
        end

        work_version.reload
        expect(work_version).not_to be_published
        expect(work_version.published_date).to eq 'this is not a valid date'
      end
    end

    context 'with a non v1 draft version' do
      let(:user) { work_version.work.depositor.user }
      let(:work_version) { create(:work_version) }

      it 'does not display visibility fields' do
        visit dashboard_form_publish_path(work_version)

        expect(page).to have_no_content('Penn State Only')
        expect(page).to have_no_content('Embargo')
      end
    end

    context 'with a v1 draft version' do
      let(:work) { create(:work, versions_count: 1, has_draft: true, work_type: 'article') }
      let(:work_version) { work.versions.first }
      let(:user) { work.depositor.user }

      it 'displays visibility fields' do
        visit dashboard_form_publish_path(work_version)

        expect(page).to have_content('Penn State Only')
        expect(page).to have_content('Embargo')
      end
    end

    context 'when viewing accessibility results', :js do
      let(:pdf) { create(:file_resource, :pdf) }
      let(:pdf_with_error) { create(:file_resource, :pdf) }
      let(:work_version) { create(:work_version, :article, :able_to_be_published) }
      let(:user) { work_version.work.depositor.user }
      let(:files) { work_version.file_resources }
      let(:accessibility_check_result) do
        create(:accessibility_check_result, file_resource_id: files.last.id, detailed_report: detailed_report)
      end
      let(:accessibility_check_result_with_error) do
        create(:accessibility_check_result, file_resource_id: files.last.id, detailed_report: detailed_report_with_error)
      end
      let(:detailed_report) {
        { 'Detailed Report' => {
          'Forms' =>
          [{ 'Rule' => 'Tagged form fields', 'Status' => 'Passed', 'Description' => 'All form fields are tagged' }],
          'Tables' =>
        [{ 'Rule' => 'Rows', 'Status' => 'Passed', 'Description' => 'TR must be a child of Table, THead, TBody, or TFoot' }],
          'Document' =>
        [{ 'Rule' => 'Accessibility permission flag', 'Status' => 'Failed', 'Description' => 'Accessibility permission flag must be set' },
         { 'Rule' => 'Image-only PDF', 'Status' => 'Passed', 'Description' => 'Document is not image-only PDF' }]
        } }}
      let(:detailed_report_with_error) { { 'error' => 'Authentication failed: 400 - {"error":{"code":"invalid_client","message":"invalid client_id parameter"}}' } }

      context 'when pdf files successfully go through the accessibility checker' do
        it 'renders a table with review status for each file' do
          visit dashboard_form_publish_path(work_version)
          expect(page).to have_content(I18n.t!('dashboard.file_list.edit.accessibility_score'))
          expect(page).to have_content(I18n.t!('dashboard.file_list.edit.accessibility_report'))
          within('tbody.work-files__file') do
            within('tr:nth-child(1)') do
              # initial file is a png and won't go through accessibility checking
              expect(page).to have_content('Needs manual review')
              expect(page).to have_no_link('View Report')
            end

            # add another file that is a pdf and will go through checking
            files << pdf
            refresh
            within('tr:nth-child(2)') do
              expect(page).to have_content('Processing')
              expect(page).to have_no_link('View Report')

              # create a check result manually to mimic the file completing auto check
              accessibility_check_result.save!
              refresh
              expect(page).to have_content('3 out of 4 passed')
              expect(page).to have_link('View Report')
            end
          end
        end
      end

      context 'when there is an error from the accessibility checker' do
        it 'does not render a score when there is an error' do
          visit dashboard_form_publish_path(work_version)
          within('tbody.work-files__file') do
            # add a file with an accessibility check error
            files << pdf_with_error
            refresh
            within('tr:nth-child(2)') do
              expect(page).to have_content('Processing')
              expect(page).to have_no_link('View Report')

              # create a check result manually to mimic the file completing auto check
              accessibility_check_result_with_error.save!
              refresh
              expect(page).to have_content('Needs manual review')
              expect(page).to have_no_link('View Report')
            end
          end
        end
      end
    end

    context 'with a work that uses the general deposit pathway' do
      let(:work) { create(:work, versions_count: 1, work_type: 'audio') }
      let(:work_version) { work.versions.first }
      let(:user) { work.depositor.user }

      it 'shows all of the work details fields' do
        visit dashboard_form_publish_path(work_version)

        expect(page).to have_field('work_version_based_near')
        expect(page).to have_field('work_version_source')
        expect(page).to have_field('work_version_version_name')
        expect(page).to have_field('work_version_work_attributes_visibility_open')
        expect(page).to have_field('work_version_work_attributes_visibility_authenticated')
      end
    end

    context 'with a work that uses the scholarly works deposit pathway' do
      let(:work) { create(:work, :article, versions_count: 1) }
      let(:work_version) { work.versions.first }
      let(:user) { work.depositor.user }

      it 'shows only the fields for a scholarly work' do
        visit dashboard_form_publish_path(work_version)

        expect(page).to have_no_field('work_version_based_near')
        expect(page).to have_no_field('work_version_source')
        expect(page).to have_no_field('work_version_version_name')
        expect(page).to have_field('work_version_publisher_statement')
        expect(page).to have_field('work_version_work_attributes_visibility_open')
        expect(page).to have_field('work_version_work_attributes_visibility_authenticated')
      end
    end

    context 'with a work that uses the data & code deposit pathway' do
      let(:work) { create(:work, versions_count: 1) }
      let(:work_version) { work.versions.first }
      let(:user) { work.depositor.user }

      it 'shows only the fields for a data & code work' do
        visit dashboard_form_publish_path(work_version)

        expect(page).to have_field('work_version_based_near')
        expect(page).to have_field('work_version_source')
        expect(page).to have_field('work_version_version_name')
        expect(page).to have_no_field('work_version_publisher_statement')
        expect(page).to have_no_field('work_version_identifier')
        expect(page).to have_no_field('work_version_work_attributes_visibility_open')
        expect(page).to have_no_field('work_version_work_attributes_visibility_authenticated')
      end
    end

    context 'with a work that uses the grad_culminating_experiences works deposit pathway' do
      let(:work) { create(:work, :masters_culminating_experience, versions_count: 1) }
      let(:work_version) { work.versions.first }
      let(:user) { work.depositor.user }

      it 'shows only the fields for a grad_culminating_experiences work' do
        visit dashboard_form_publish_path(work_version)

        expect(page).to have_no_field('work_version_based_near')
        expect(page).to have_no_field('work_version_source')
        expect(page).to have_no_field('work_version_version_name')
        expect(page).to have_no_field('work_version_publisher_statement')
        expect(page).to have_field('work_version_keyword')
        expect(page).to have_field('work_version_sub_work_type')
        expect(page).to have_field('work_version_program')
        expect(page).to have_field('work_version_degree')
      end
    end

    context 'with a work that uses the instrument works deposit pathway' do
      let(:work) { create(:work, :instrument, versions_count: 1) }
      let(:work_version) { work.versions.first }
      let(:user) { work.depositor.user }

      it 'shows only the fields for an instrument work' do
        visit dashboard_form_publish_path(work_version)

        expect(page).to have_no_field('work_version_based_near')
        expect(page).to have_no_field('work_version_source')
        expect(page).to have_no_field('work_version_version_name')
        expect(page).to have_no_field('work_version_publisher_statement')
        expect(page).to have_no_field('work_version_based_near')
        expect(page).to have_no_field('work_version_source')
        expect(page).to have_no_field('work_version_version_name')
        expect(page).to have_no_field('work_version_publisher_statement')
        expect(page).to have_field('work_version_keyword')
        expect(page).to have_field('work_version_owner')
        expect(page).to have_field('work_version_manufacturer')
        expect(page).to have_field('work_version_instrument_type')
        expect(page).to have_field('work_version_measured_variable')
        expect(page).to have_field('work_version_available_date')
        expect(page).to have_field('work_version_decommission_date')
        expect(page).to have_field('work_version_related_identifier')
        expect(page).to have_field('work_version_instrument_resource_type')
        expect(page).to have_field('work_version_funding_reference')
      end
    end

    context 'with a dataset work type that contains human subjects' do
      let(:work) { create(:work, versions_count: 1, work_type: 'dataset', contains_human_subjects: true) }
      let(:work_version) { work.versions.first }
      let(:user) { work.depositor.user }

      it 'has the option to request curation but not to publish' do
        visit dashboard_form_publish_path(work_version)

        expect(page).to have_button('Request Curation')
        expect(page).to have_no_button('Publish')
      end
    end
  end

  describe 'Publishing a new work from end-to-end', :js do
    let(:different_metadata) { attributes_for(:work_version, :with_complete_metadata) }

    it 'routes the user through the workflow' do
      visit dashboard_form_work_versions_path

      FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_draft(metadata)
      FeatureHelpers::DashboardForm.save_and_continue
      FeatureHelpers::DashboardForm.fill_in_work_details(metadata)
      FeatureHelpers::DashboardForm.save_and_continue

      # Ensure one creator is pre-filled with the User's Actor
      actor = user.reload.actor
      within('#creators') do
        expect(page).to have_content('Creator 1')
        expect(find_field('Display Name').value).to eq("#{actor.given_name} #{actor.surname}")
        expect(page).to have_field('Given Name')
        expect(page).to have_field('Family Name')
        expect(page).to have_field('Email')
        expect(page).to have_content("Access Account: #{actor.psu_id}")
      end

      FeatureHelpers::DashboardForm.save_and_continue

      FeatureHelpers::DashboardForm.upload_image(Rails.root.join('spec', 'fixtures', 'image.png'))
      within('.uppy-Dashboard-files') do
        expect(page).to have_content('image.png')
      end
      FeatureHelpers::DashboardForm.save_and_continue

      # Don't yell at them for something they haven't seen yet
      expect(page).to have_no_css('div#error_explanation')

      # On the review page, change all the details metadata to ensure the params
      # are submitted correctly
      expect_any_instance_of(WorkVersion).to receive(:set_thumbnail_selection).once
      fill_in 'work_version_title', with: different_metadata[:title]
      FeatureHelpers::DashboardForm.fill_in_work_details(different_metadata)
      FeatureHelpers::DashboardForm.fill_in_publishing_details(metadata)
      # Non-admins do not see the remediated version checkbox
      expect(page).to have_no_field('work_version_remediated_version', type: 'checkbox', visible: :all)
      FeatureHelpers::DashboardForm.publish

      #
      # Load out the new published work and ensure that all is well
      #
      work = Work.last
      version = work.versions.first

      expect(page).to have_current_path(resource_path(work.uuid))
      expect(page).to have_css('h1', text: version.title)

      expect(version).to be_published
      expect(version.published_at).to be_present.and be_within(2.seconds).of(Time.zone.now)
      expect(work.visibility).to eq(Permissions::Visibility::OPEN)
      expect(version.version_number).to eq 1
      expect(version.title).to eq different_metadata[:title]
      expect(version.description).to eq different_metadata[:description]
      expect(version.published_date).to eq different_metadata[:published_date]
      expect(version.keyword).to eq [different_metadata[:keyword]]
      expect(version.publisher).to eq [different_metadata[:publisher]]
      expect(version.subject).to eq [different_metadata[:subject]]
      expect(version.language).to eq [different_metadata[:language]]
      expect(version.related_url).to eq [different_metadata[:related_url]]
      expect(version.rights).to eq metadata[:rights]

      expect(version.creators.length).to eq 1
      expect(version.creators.first.display_name).to eq user.actor.display_name
    end

    context 'when the work has a large pdf file resource' do
      let(:work_version) { create(:work_version, :article, :able_to_be_published_with_large_pdf) }
      let(:user) { work_version.work.depositor.user }

      let(:accessibility_check_result) do
        create(:accessibility_check_result, file_resource_id: work_version.file_resources.last.id)
      end

      before { accessibility_check_result.save! }

      it 'updates under_manual_review to true upon publish' do
        visit dashboard_form_publish_path(work_version)

        FeatureHelpers::DashboardForm.publish

        work_version = Work.last.versions.first

        expect(work_version.work.under_manual_review).to be true
      end
    end

    context 'when the work has a pdf file resource under the page limit' do
      let(:work_version) { create(:work_version, :article, :able_to_be_published_with_pdf) }
      let(:user) { work_version.work.depositor.user }

      let(:accessibility_check_result) do
        create(:accessibility_check_result, file_resource_id: work_version.file_resources.last.id)
      end

      before { accessibility_check_result.save! }

      it 'does not update under_manual_review upon publish' do
        visit dashboard_form_publish_path(work_version)

        FeatureHelpers::DashboardForm.publish

        work_version = Work.last.versions.first

        expect(work_version.work.under_manual_review).to be_nil
      end
    end
  end

  describe 'Publishing a Penn State only work', :js do
    let(:different_metadata) { attributes_for(:work_version, :with_complete_metadata) }
    let(:correct_rights) { WorkVersion::Licenses::ids_for_authorized_visibility.first }
    let(:incorrect_rights) { (WorkVersion::Licenses.ids - WorkVersion::Licenses::ids_for_authorized_visibility).first }

    it 'routes the user through the workflow' do
      visit dashboard_form_work_versions_path

      FeatureHelpers::DashboardForm.fill_in_minimal_work_details_for_draft(metadata)
      FeatureHelpers::DashboardForm.save_and_continue
      FeatureHelpers::DashboardForm.fill_in_work_details(metadata)
      FeatureHelpers::DashboardForm.save_and_continue

      FeatureHelpers::DashboardForm.save_and_continue

      FeatureHelpers::DashboardForm.upload_image(Rails.root.join('spec', 'fixtures', 'image.png'))
      within('.uppy-Dashboard-files') do
        expect(page).to have_content('image.png')
      end
      FeatureHelpers::DashboardForm.save_and_continue

      # Don't yell at them for something they haven't seen yet
      expect(page).to have_no_css('div#error_explanation')

      # On the review page, change all the details metadata to ensure the params
      # are submitted correctly
      fill_in 'work_version_title', with: different_metadata[:title]
      FeatureHelpers::DashboardForm.fill_in_work_details(different_metadata)

      # Pick the wrong license
      FeatureHelpers::DashboardForm.fill_in_publishing_details(
        metadata.merge(rights: incorrect_rights),
        visibility: Permissions::Visibility::AUTHORIZED
      )
      FeatureHelpers::DashboardForm.publish

      # Ensure that there is an error on the rights
      within 'div#error_explanation' do
        expect(page).to have_content(
          I18n.t!(
            'activerecord.errors.models.work_version.attributes.rights.incompatible_license_for_authorized_visibility'
          )
        )
      end

      # Pick the correct license
      FeatureHelpers::DashboardForm.fill_in_publishing_details(
        metadata.merge(rights: correct_rights),
        visibility: Permissions::Visibility::AUTHORIZED
      )
      FeatureHelpers::DashboardForm.publish

      #
      # Load out the new published work and ensure that all is well
      #
      work = Work.last
      version = work.versions.first

      expect(page).to have_current_path(resource_path(work.uuid))
      expect(page).to have_css('h1', text: version.title)

      expect(version).to be_published
      expect(work.visibility).to eq(Permissions::Visibility::AUTHORIZED)
      expect(version.version_number).to eq 1
      expect(version.title).to eq different_metadata[:title]
      expect(version.description).to eq different_metadata[:description]
      expect(version.published_date).to eq different_metadata[:published_date]
      expect(version.keyword).to eq [different_metadata[:keyword]]
      expect(version.publisher).to eq [different_metadata[:publisher]]
      expect(version.subject).to eq [different_metadata[:subject]]
      expect(version.language).to eq [different_metadata[:language]]
      expect(version.related_url).to eq [different_metadata[:related_url]]
      expect(version.rights).to eq correct_rights

      expect(version.creators.length).to eq 1
      expect(version.creators.first.display_name).to eq user.actor.display_name
    end
  end

  describe 'Editing a published work' do
    let(:work) { create(:work, work_type: 'audio') }
    let(:work_version) { create(:work_version, :published) }
    let(:invalid_metadata) { attributes_for(:work_version, :with_complete_metadata, description: '') }
    let(:different_metadata) { attributes_for(:work_version, :with_complete_metadata) }
    let(:incorrect_rights) { (WorkVersion::Licenses.ids - WorkVersion::Licenses::ids_for_authorized_visibility).first }
    let(:user) { create(:user, :admin) }

    # RSpec mocks _cumulatively_ record the number of times they've been called,
    # we need a way to say "from this exact point, you should have been called
    # once." We accomplish this by tearing down the mock and setting it back up.
    def mock_solr_indexing_job
      RSpec::Mocks.space.proxy_for(SolrIndexingJob)&.reset

      allow(SolrIndexingJob).to receive(:perform_later).and_call_original
    end

    before { work.versions = [work_version] }

    it 'allows an administrator to update the metadata' do
      visit dashboard_form_publish_path(work_version)

      mock_solr_indexing_job

      # Fill out form with errors to check error handling
      FeatureHelpers::DashboardForm.fill_in_work_details(invalid_metadata)
      FeatureHelpers::DashboardForm.finish

      within '#error_explanation' do
        expect(page).to have_content(I18n.t!('activerecord.errors.models.work_version.attributes.description.blank'))
      end

      within '.footer--actions' do
        expect(page).to have_button(I18n.t!('dashboard.form.actions.finish.button'))
      end

      # Fill out form properly
      FeatureHelpers::DashboardForm.fill_in_work_details(different_metadata)
      # Note that visibility fields are not editable for published work
      # Pick a license
      FeatureHelpers::DashboardForm.fill_in_publishing_details_published(
        different_metadata.merge(rights: incorrect_rights)
      )

      # This checkbox only shows for admins
      check I18n.t('dashboard.form.publish.remediated_version.label')

      FeatureHelpers::DashboardForm.finish
      expect(SolrIndexingJob).to have_received(:perform_later).with(work_version).once

      work_version.reload
      expect(work_version.rights).to eq(incorrect_rights)
      expect(work_version.visibility).to eq(Permissions::Visibility::OPEN)
    end

    it 'allows an administrator to update the given name, surname, email and display name of a creator' do
      visit dashboard_form_publish_path(work_version)

      # Make sure that the old information should be random Faker values
      expect(find_by_id('work_version_creators_attributes_0_display_name').value).not_to eq('Grant Allen')
      expect(find_by_id('work_version_creators_attributes_0_given_name').value).not_to eq('Grant')
      expect(find_by_id('work_version_creators_attributes_0_surname').value).not_to eq('Allen')
      expect(find_by_id('work_version_creators_attributes_0_email').value).not_to eq('grant@test.com')

      # Fill in new information
      fill_in id: 'work_version_creators_attributes_0_display_name', with: 'Grant Allen'
      fill_in id: 'work_version_creators_attributes_0_given_name', with: 'Grant'
      fill_in id: 'work_version_creators_attributes_0_surname', with: 'Allen'
      fill_in id: 'work_version_creators_attributes_0_email', with: 'grant@test.com'
      FeatureHelpers::DashboardForm.finish

      # Go back to see if changes saved
      visit dashboard_form_publish_path(work_version)
      expect(find_by_id('work_version_creators_attributes_0_display_name').value).to eq('Grant Allen')
      expect(find_by_id('work_version_creators_attributes_0_given_name').value).to eq('Grant')
      expect(find_by_id('work_version_creators_attributes_0_surname').value).to eq('Allen')
      expect(find_by_id('work_version_creators_attributes_0_email').value).to eq('grant@test.com')
    end
  end

  describe 'Deleting a version' do
    context 'when logged in as a regular user' do
      let(:work) { create(:work, versions_count: 1) }
      let(:work_version) { work.versions.first }
      let(:user) { work_version.work.depositor.user }

      it 'allows a user to delete a draft' do
        visit dashboard_form_work_version_details_path(work_version)
        FeatureHelpers::DashboardForm.delete

        expect { work_version.reload }.to raise_error(ActiveRecord::RecordNotFound)
      end
    end

    context 'when logged in as an admin' do
      let(:work_version) { create(:work_version, :published) }
      let(:user) { create(:user, :admin) }

      it 'hides the delete button on published versions' do
        visit dashboard_form_work_version_details_path(work_version)
        expect {
          FeatureHelpers::DashboardForm.delete
        }.to raise_error(Capybara::ElementNotFound)
      end
    end
  end

  describe 'Requesting curation', :js do
    let(:user) { work_version.work.depositor.user }
    let(:request_description) { 'Recommended: Select ‘Request Curation’ below to have the ScholarSphere Curation Team review your work ensuring its findability, interoperability, accessibility, and reusability prior to publication. The curatorial review will focus on enhancing metadata quality, recommending improvements for deposit interoperability and reusability, and remediating files as necessary for accessibility. While under review, your work will remain saved as a draft. Once approved by the curator, the work will be published, and if applicable, a DOI will be minted.' }
    let(:mandatory_curation_header) { I18n.t('dashboard.form.publish.human_subjects_curation.header') }
    let(:publish_description) { "Select 'Publish' if you would like to self-submit your deposit to Scholarsphere and make it immediately public. ScholarSphere curators will review your work after publication. Note, because curatorial review occurs after publication, any changes or updates may result in a versioned work." }

    context 'with a draft eligible for curation request' do
      let(:work_version) { create(:work_version, :draft, draft_curation_requested: nil) }

      it 'renders buttons for requesting curation and publish and shows helper text explaing requesting curation' do
        visit dashboard_form_publish_path(work_version)

        expect(page).to have_button('Request Curation')
        expect(page).to have_button('Publish')

        expect(page).to have_content(request_description)
        expect(page).to have_content(publish_description)
      end
    end

    context 'with a draft not eligible for curation request' do
      let(:work) { create(:work, :article, versions_count: 1, has_draft: true) }
      let(:work_version) { work.versions.first }

      it 'does not render a button for requesting curation but does render publish and does not show helper text about requesting curation' do
        visit dashboard_form_publish_path(work_version)

        expect(page).to have_no_button('Request Curation')
        expect(page).to have_button('Publish')
        expect(page).to have_no_content(request_description)
      end
    end

    context 'with a draft eligible for curation request but not publishing' do
      let(:work) { create(:work, :dataset, versions_count: 1, contains_human_subjects: true) }
      let(:work_version) { work.versions.first }

      it 'does not render a button for publish and shows different helper text' do
        visit dashboard_form_publish_path(work_version)
        expect(page).to have_content(mandatory_curation_header)
        expect(page).to have_no_content(request_description)
        expect(page).to have_no_content(publish_description)

        expect(page).to have_button('Request Curation')
        expect(page).to have_no_button('Publish')
      end
    end

    context 'with a draft that already has curation requested' do
      let(:work_version) { create(:work_version, :dataset_able_to_be_published, draft_curation_requested: true) }
      let(:curation_requested) { 'Curation has been requested. We will notify you when curation is complete and your work is ready to be published. If you have any questions in the meantime, please contact ScholarSphere curators via our ' }

      context 'when user is an admin' do
        let(:user) { create(:user, :admin) }

        it 'allows admin to publish' do
          visit dashboard_form_publish_path(work_version)

          expect(page).to have_button('Publish')

          FeatureHelpers::DashboardForm.publish

          expect(work_version.reload.aasm_state).to eq 'published'
        end
      end

      context 'when user is not an admin' do
        it 'does not render buttons for requesting curation or publish & shows text that curation has been requested' do
          visit dashboard_form_publish_path(work_version)

          expect(page).to have_no_button('Request Curation')
          expect(page).to have_no_button('Publish')
          expect(page).to have_content(curation_requested)
          expect(page).to have_link('contact form')
        end
      end
    end

    context 'when curation is successfully requested' do
      let(:work_version) { create(:work_version, :dataset_able_to_be_published, draft_curation_requested: nil) }

      before do
        allow(CurationTaskClient).to receive(:send_curation).with(work_version.id, requested: true, remediation_requested: false, human_subjects: false)
      end

      it 'creates a Submission' do
        visit dashboard_form_publish_path(work_version)
        FeatureHelpers::DashboardForm.request_curation
        work_version.reload

        expect(CurationTaskClient).to have_received(:send_curation).with(work_version.id, requested: true, remediation_requested: false, human_subjects: false)
        expect(work_version.draft_curation_requested).to be true
      end
    end

    context 'when an error occurs within the curation exporter' do
      let(:work_version) { create(:work_version, :dataset_able_to_be_published, draft_curation_requested: nil) }

      before { allow(CurationTaskClient).to receive(:send_curation).with(work_version.id, requested: true, remediation_requested: false, human_subjects: false).and_raise(CurationTaskClient::CurationError) }

      it 'saves changes to the work version and displays an error flash message' do
        visit dashboard_form_publish_path(work_version)

        fill_in 'work_version_title', with: ''
        fill_in 'work_version_title', with: 'Changed Title'

        FeatureHelpers::DashboardForm.request_curation

        within('.alert-danger') do
          expect(page).to have_content('There was an error with your curation request')
        end

        work_version.reload
        expect(work_version.title).to eq('Changed Title')
        expect(work_version.draft_curation_requested).not_to be true
      end
    end

    context 'when there is a validation error' do
      let(:work_version) { create(:work_version, :dataset_able_to_be_published, draft_curation_requested: nil) }

      before { allow(CurationTaskClient).to receive(:send_curation).with(work_version.id, requested: true, remediation_requested: false) }

      it 'does not call the curation task exporter' do
        visit dashboard_form_publish_path(work_version)

        fill_in 'work_version_published_date', with: 'this is not a valid date'

        FeatureHelpers::DashboardForm.request_curation

        expect(CurationTaskClient).not_to have_received(:send_curation).with(work_version.id, requested: true, remediation_requested: false)

        within '#error_explanation' do
          expect(page).to have_content(I18n.t!('errors.messages.invalid_edtf'))
        end

        within '.footer--actions' do
          expect(page).to have_button(I18n.t!('dashboard.form.actions.request_curation.button'))
        end

        work_version.reload
        expect(work_version).not_to be_published
        expect(work_version.published_date).to eq 'this is not a valid date'
        expect(work_version.draft_curation_requested).to eq false
      end
    end
  end

  describe 'Requesting accessibility remediation', :js, skip: 'Until request accessibility remediation is available again' do
    let(:user) { work_version.work.depositor.user }
    let(:request_description) { 'Recommended: Select ‘Request Accessibility Remediation’ below to have the Adaptive Technologies Team review and improve the accessibility of your work before publication. While your work is being remediated it will remain saved as a draft and will be published upon completion of this work.' }
    let(:publish_description) { "Select 'Publish' if you would like to self-submit your deposit to Scholarsphere and make it immediately public. ScholarSphere curators will review your work after publication. Note, because curatorial review occurs after publication, any changes or updates may result in a versioned work." }

    context 'with a draft eligible for remediation request' do
      let(:work_version) { create(:work_version, :article, :draft, :able_to_be_published, accessibility_remediation_requested: nil) }

      it 'renders buttons for requesting remediation and publish and shows helper text explaing requesting curation' do
        visit dashboard_form_publish_path(work_version)

        expect(page).to have_button('Request Accessibility Remediation')
        expect(page).to have_button('Publish')

        expect(page).to have_content(request_description)
        expect(page).to have_content(publish_description)
      end
    end

    context 'with a draft that already has remediation request' do
      let(:work_version) { create(:work_version, :draft, draft_curation_requested: true) }

      it 'does not render a button for requesting remediation does not show helper text about requesting remediation' do
        visit dashboard_form_publish_path(work_version)

        expect(page).to have_no_button('Request Accessibility Remediation')
        expect(page).to have_no_content(request_description)
      end
    end

    context 'with a draft work type that is not eligible for remediation request' do
      let(:work_version) { create(:work_version, :dataset_able_to_be_published) }

      it 'does not render a button for requesting remediation does not show helper text about requesting remediation' do
        visit dashboard_form_publish_path(work_version)

        expect(page).to have_no_button('Request Accessibility Remediation')
        expect(page).to have_no_content(request_description)
      end
    end

    context 'with a draft that passes all accessibility checks' do
      let(:work_version) { create(:work_version, :article, :draft, accessibility_remediation_requested: nil) }

      it 'does not render a button for requesting remediation does not show helper text about requesting remediation' do
        visit dashboard_form_publish_path(work_version)

        expect(page).to have_no_button('Request Accessibility Remediation')
        expect(page).to have_no_content(request_description)
      end
    end

    context 'with a draft that already has remediation requested' do
      let(:work_version) { create(:work_version, :article, :able_to_be_published, accessibility_remediation_requested: true) }
      let(:remediation_requested) { 'Remediation has been requested. We will notify you when accessibility remediation is complete and your work is ready to be published. If you have any questions in the meantime, please contact ScholarSphere curators via our ' }

      context 'when user is an admin' do
        let(:user) { create(:user, :admin) }

        it 'allows admin to publish' do
          visit dashboard_form_publish_path(work_version)

          expect(page).to have_button('Publish')

          FeatureHelpers::DashboardForm.publish

          expect(work_version.reload.aasm_state).to eq 'published'
        end
      end

      context 'when user is not an admin' do
        it 'does not render buttons for requesting remediation, requesting curation, or publish & shows text that remediation has been requested' do
          visit dashboard_form_publish_path(work_version)

          expect(page).to have_no_button('Request Accessibility Remediation')
          expect(page).to have_no_button('Request Curation')
          expect(page).to have_no_button('Publish')
          expect(page).to have_content(remediation_requested)
          expect(page).to have_link('contact form')
        end
      end
    end

    context 'when remediation is successfully requested' do
      let(:work_version) { create(:work_version, :article, :able_to_be_published, accessibility_remediation_requested: nil) }

      before do
        allow(CurationTaskClient).to receive(:send_curation).with(work_version.id, remediation_requested: true, requested: false)
      end

      it 'creates a Submission' do
        visit dashboard_form_publish_path(work_version)

        FeatureHelpers::DashboardForm.request_remediation

        work_version.reload

        expect(CurationTaskClient).to have_received(:send_curation).with(work_version.id, remediation_requested: true, requested: false)
        expect(work_version.accessibility_remediation_requested).to be true
      end
    end

    context 'when an error occurs within the curation task exporter' do
      let(:work_version) { create(:work_version, :article, :able_to_be_published, accessibility_remediation_requested: nil) }

      before { allow(CurationTaskClient).to receive(:send_curation).with(work_version.id, remediation_requested: true, requested: false).and_raise(CurationTaskClient::CurationError) }

      it 'saves changes to the work version and displays an error flash message' do
        visit dashboard_form_publish_path(work_version)

        fill_in 'work_version_title', with: ''
        fill_in 'work_version_title', with: 'Changed Title'
        FeatureHelpers::DashboardForm.request_remediation

        within('.alert-danger') do
          expect(page).to have_content('There was an error with your accessibility remediation request.')
        end

        work_version.reload
        expect(work_version.title).to eq('Changed Title')
        expect(work_version.accessibility_remediation_requested).not_to be true
      end
    end

    context 'when there is a validation error' do
      let(:work_version) { create(:work_version, :article, :able_to_be_published, accessibility_remediation_requested: nil) }

      before { allow(CurationTaskClient).to receive(:send_curation).with(work_version.id, remediation_requested: true, requested: false) }

      it 'does not call the curation task exporter' do
        visit dashboard_form_publish_path(work_version)

        fill_in 'work_version_published_date', with: 'this is not a valid date'
        FeatureHelpers::DashboardForm.request_remediation

        expect(CurationTaskClient).not_to have_received(:send_curation).with(work_version.id, remediation_requested: true, requested: false)

        within '#error_explanation' do
          expect(page).to have_content(I18n.t!('errors.messages.invalid_edtf'))
        end

        within '.footer--actions' do
          expect(page).to have_button(I18n.t!('dashboard.form.actions.request_remediation.button'))
        end

        work_version.reload
        expect(work_version).not_to be_published
        expect(work_version.published_date).to eq 'this is not a valid date'
        expect(work_version.accessibility_remediation_requested).to eq false
      end
    end
  end

  describe 'blocking publication during accessibility checking', :js do
    context 'when the user is an admin' do
      let(:work_version) { create(:work_version, :able_to_be_published) }
      let(:user) { create(:user, :admin) }

      it 'allows admin to publish' do
        visit dashboard_form_publish_path(work_version)

        expect(page).to have_button('Publish')

        FeatureHelpers::DashboardForm.publish

        expect(work_version.reload.aasm_state).to eq 'published'
      end
    end

    context 'when the user is not an admin' do
      let(:user) { work_version.work.depositor.user }

      context 'when none of the files are pdfs' do
        let(:work_version) { create(:work_version, :able_to_be_published) }

        it 'allows the user to publish' do
          visit dashboard_form_publish_path(work_version)

          expect(page).to have_button('Publish')

          FeatureHelpers::DashboardForm.publish

          expect(work_version.reload.aasm_state).to eq 'published'
        end
      end

      context 'when there is a pdf file' do
        let(:work_version) { create(:work_version, :able_to_be_published_with_pdf) }

        context 'when the file has an accessibility check result' do
          let(:accessibility_check_result) do
            create(:accessibility_check_result, file_resource_id: work_version.file_resources.last.id)
          end

          before { accessibility_check_result.save! }

          it 'allows the user to publish' do
            visit dashboard_form_publish_path(work_version)

            expect(page).to have_button('Publish')

            FeatureHelpers::DashboardForm.publish

            expect(work_version.reload.aasm_state).to eq 'published'
          end
        end
      end
    end
  end

  describe 'minting a doi', :js do
    let(:user) { work_version.work.depositor.user }

    context 'with an instrument draft eligible for doi minting' do
      let(:work) { create(:work, work_type: 'instrument', versions_count: 1, has_draft: true, doi: nil) }
      let(:work_version) { work.versions.first }

      it 'does not render a checkbox requesting a doi be minted upon publish' do
        visit dashboard_form_publish_path(work_version)

        expect(page).to have_no_content(I18n.t('dashboard.form.publish.doi.label'))
      end

      it 'shows a message explaining that a DOI will be automatically minted upon publish' do
        visit dashboard_form_publish_path(work_version)

        expect(page).to have_content(I18n.t('dashboard.form.publish.auto_doi.message'))
      end
    end

    context 'with a data and code draft eligible for doi minting' do
      let(:work) { create(:work, work_type: 'dataset', versions_count: 1, has_draft: true, doi: nil) }
      let(:work_version) { work.versions.first }

      it 'renders a checkbox requesting a doi be minted upon publish' do
        visit dashboard_form_publish_path(work_version)

        expect(page).to have_content(I18n.t('dashboard.form.publish.doi.label'))
      end
    end

    context 'when grad culminating experiences pathway' do
      let(:work) { create(:work, work_type: 'masters_culminating_experience', versions_count: 1, has_draft: true, doi: nil) }
      let(:work_version) { work.versions.first }

      it 'renders a checkbox requesting a doi be minted upon publish' do
        visit dashboard_form_publish_path(work_version)

        expect(page).to have_content(I18n.t('dashboard.form.publish.doi.label'))
      end
    end

    context 'with a draft not eligible for doi minting' do
      let(:work) { create(:work, work_type: 'dataset', versions_count: 1, has_draft: true, doi: '10.26207/x8qe-xp35') }
      let(:work_version) { work.versions.first }

      it 'does not render a checkbox requesting a doi be minted upon publish' do
        visit dashboard_form_publish_path(work_version)

        expect(page).to have_no_content(I18n.t('dashboard.form.publish.doi.label'))
      end
    end

    context 'when minting doi is successfully requested' do
      let(:work_version) { create(:work_version, :dataset_able_to_be_published) }
      let(:work) { create(:work, work_type: 'dataset', versions_count: 1, has_draft: true, doi: nil, versions: [work_version]) }

      before do
        allow(MintDoiAsync).to receive(:call).with(work_version.work)
      end

      it 'calls the MintDoi job' do
        visit dashboard_form_publish_path(work_version)

        check I18n.t('dashboard.form.publish.doi.label')
        FeatureHelpers::DashboardForm.publish

        expect(MintDoiAsync).to have_received(:call).with(work_version.work)
      end
    end

    context 'when publishing an instrument work' do
      let(:work_version) { create(:work_version, :instrument_able_to_be_published) }
      let(:work) { create(:work, work_type: 'instrument', versions_count: 1, has_draft: true, doi: nil, versions: [work_version]) }

      before do
        allow(MintDoiAsync).to receive(:call).with(work_version.work)
      end

      it 'calls the MintDoi job' do
        visit dashboard_form_publish_path(work_version)
        FeatureHelpers::DashboardForm.publish

        expect(MintDoiAsync).to have_received(:call).with(work_version.work)
      end
    end

    context 'when an error occurs and the work version does not publish' do
      let(:work_version) { create(:work_version, :dataset_able_to_be_published) }
      let(:work) { create(:work, work_type: 'dataset', versions_count: 1, has_draft: true, doi: nil, versions: [work_version]) }

      before do
        work_version.work.doi = nil
        allow(MintDoiAsync).to receive(:call).with(work_version.work)
      end

      it 'does not mint a doi' do
        visit dashboard_form_publish_path(work_version)

        check I18n.t('dashboard.form.publish.doi.label')

        click_on 'Publish'
        click_on 'Confirm'

        expect(MintDoiAsync).not_to have_received(:call).with(work_version.work)
      end
    end
  end

  describe 'open access scholarly works', :js do
    let(:work) { create(:work, work_type: 'article', versions_count: 1, has_draft: true) }
    let(:work_version) { work.versions.first }
    let(:user) { work_version.work.depositor.user }
    let(:permissions) {
      [{
        'version' => 'acceptedVersion',
        'deposit_statement' => 'Accepted version statement',
        'embargo_end' => '2011-08-31',
        'licence' => 'cc-by-nc-nd'
      },
       {
         'version' => 'publishedVersion',
         'deposit_statement' => 'Published version statement',
         'embargo_end' => '2012-08-31',
         'licence' => 'cc-by'
       }]}

    before do
      work_version.update(open_access_upload: true, identifier: ['10.1234/abc123'], file_resources: [build(:file_resource)])

      @original_secret = ENV['ENABLE_OPEN_ACCESS_FEATURE']
      ENV['ENABLE_OPEN_ACCESS_FEATURE'] = 'true'

      response_body = {
        all_permissions: permissions
      }.to_json

      faraday_response = instance_double(Faraday::Response, body: response_body)

      allow(Faraday).to receive(:get).and_return(faraday_response)
    end

    after do
      ENV['ENABLE_OPEN_ACCESS_FEATURE'] = @original_secret
    end

    context 'when work type is open access scholarly work' do
      it 'autopopulates permissions fields once a open access version is selected' do
        visit dashboard_form_publish_path(work_version)

        expect(page).to have_field('open_access_upload_checkbox', type: 'checkbox', disabled: true)
        expect(page).to have_field('work_version_publisher_statement')
        expect(page).to have_field('work_version_rights')
        expect(page).to have_field('work_version_work_attributes_embargoed_until')
        expect(page).to have_content(I18n.t('dashboard.form.publish.edit.determining_open_access_version'))

        FeatureHelpers::DashboardForm.simulate_open_access_version_broadcast(work_version)

        expect(page).to have_field('work_version_open_access_version_acceptedversion')
        expect(page).to have_field('work_version_open_access_version_publishedversion')
        choose 'Published Version'

        expect(page).to have_field('work_version_publisher_statement', with: 'Published version statement')
        expect(page).to have_select('work_version_rights', selected: 'CC BY 4.0 (Attribution)')
        expect(page).to have_field('work_version_work_attributes_embargoed_until', with: '2012-08-31')
        expect(page).to have_button('Publish')

        choose 'Accepted Version'
        expect(page).to have_field('work_version_publisher_statement', with: 'Accepted version statement')
        expect(page).to have_select('work_version_rights', selected: 'CC BY-NC-ND 4.0 (Attribution-NonCommercial-NoDerivatives)')
        expect(page).to have_field('work_version_work_attributes_embargoed_until', with: '2011-08-31')
        expect(page).to have_button('Publish')
        click_on 'Save Draft & Exit'
        expect(work_version.reload.open_access_version).to eq 'acceptedVersion'
        expect(work_version.publisher_statement).to eq 'Accepted version statement'
        expect(work_version.rights).to eq 'https://creativecommons.org/licenses/by-nc-nd/4.0/'
        expect(work_version.embargoed_until).to eq Time.zone.local(2011, 8, 31)
      end

      context 'when only one version of permissions is available' do
        let(:permissions) {
          [{
            'version' => 'publishedVersion',
            'deposit_statement' => 'Published version statement',
            'embargo_end' => '2012-08-31',
            'licence' => 'cc-by'
          }]
        }

        it 'allows the user to publish when the other version is selected' do
          visit dashboard_form_publish_path(work_version)

          FeatureHelpers::DashboardForm.simulate_open_access_version_broadcast(work_version)

          choose 'Accepted Version'

          expect(page).to have_content(I18n.t('dashboard.works.edit.open_access_version.other_version_preferred', this_version: 'accepted version', other_version: 'published version'))
          expect(page).to have_field('work_version_publisher_statement', with: nil)
          expect(page).to have_select('work_version_rights', selected: '')
          expect(page).to have_field('work_version_work_attributes_embargoed_until', with: nil)
          expect(page).to have_button('Publish')

          page.scroll_to(find_by_id('work_version_rights'), align: :center)
          select 'MIT License', from: 'work_version_rights'

          FeatureHelpers::DashboardForm.publish

          expect(work_version.reload.aasm_state).to eq 'published'
        end
      end

      context 'when no permissions are found' do
        let(:permissions) { [] }

        it 'displays no permissions found message and allows publish' do
          visit dashboard_form_publish_path(work_version)

          FeatureHelpers::DashboardForm.simulate_open_access_version_broadcast(work_version)

          choose 'Accepted Version'

          expect(page).to have_content(I18n.t('dashboard.works.edit.open_access_version.permissions_not_found'))
          expect(page).to have_field('work_version_publisher_statement', with: nil)
          expect(page).to have_no_css("input#work_version_rights_hidden[value='']")
          expect(page).to have_field('work_version_work_attributes_embargoed_until', with: nil)
          expect(page).to have_button('Publish')
          expect(page).to have_no_content(I18n.t('dashboard.form.actions.publish.blocked_version'))
        end
      end

      context 'when the user makes changes to an autopopulated field' do
        it 'retains the user changes' do
          visit dashboard_form_publish_path(work_version)

          FeatureHelpers::DashboardForm.simulate_open_access_version_broadcast(work_version)

          choose 'Accepted Version'

          fill_in 'work_version_publisher_statement', with: 'Custom statement'
          page.scroll_to(find_by_id('work_version_rights'), align: :center)
          select 'MIT License', from: 'work_version_rights'
          fill_in 'work_version_work_attributes_embargoed_until', with: '2025-12-31'

          click_button 'Save Draft & Exit'

          visit dashboard_form_publish_path(work_version)

          expect(page).to have_field('work_version_publisher_statement', with: 'Custom statement')
          expect(page).to have_select('work_version_rights', selected: 'MIT License')
          expect(page).to have_field('work_version_work_attributes_embargoed_until', with: '2025-12-31')
        end
      end
    end

    context 'when user is an admin' do
      let(:user) { create(:user, :admin) }

      it 'enables autopopulated fields' do
        visit dashboard_form_publish_path(work_version)

        FeatureHelpers::DashboardForm.simulate_open_access_version_broadcast(work_version)

        expect(page).to have_field('open_access_upload_checkbox', type: 'checkbox')
        expect(page).to have_field('work_version_publisher_statement')
        expect(page).to have_field('work_version_rights')
        expect(page).to have_field('work_version_work_attributes_embargoed_until')
        expect(page).to have_field('work_version_open_access_version_acceptedversion')
        expect(page).to have_field('work_version_open_access_version_publishedversion')
      end
    end

    context 'when the work is not open access' do
      before { work_version.update(open_access_upload: nil) }

      it 'enables autopopulated fields and does not display open access version' do
        visit dashboard_form_publish_path(work_version)
        expect(page).to have_field('open_access_upload_checkbox', type: 'checkbox', disabled: true)
        expect(page).to have_field('work_version_publisher_statement')
        expect(page).to have_field('work_version_rights')
        expect(page).to have_field('work_version_work_attributes_embargoed_until')
        expect(page).to have_no_field('work_version_open_access_version_acceptedversion')
        expect(page).to have_no_field('work_version_open_access_version_publishedversion')
        expect(page).to have_button('Publish')
      end
    end
  end
end
