# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_18_161000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"
  enable_extension "pg_stat_statements"
  enable_extension "uuid-ossp"

  create_table "access_controls", force: :cascade do |t|
    t.string "access_level"
    t.bigint "agent_id"
    t.string "agent_type"
    t.datetime "created_at", null: false
    t.bigint "resource_id"
    t.string "resource_type"
    t.datetime "updated_at", null: false
    t.index ["access_level", "agent_type", "resource_type", "agent_id", "resource_id"], name: "index_access_controls_on_access_level_agent_and_resource", unique: true
    t.index ["agent_type", "agent_id"], name: "index_access_controls_on_agent_type_and_agent_id"
    t.index ["resource_type", "resource_id"], name: "index_access_controls_on_resource_type_and_resource_id"
  end

  create_table "accessibility_check_results", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.jsonb "detailed_report", null: false
    t.bigint "file_resource_id", null: false
    t.datetime "updated_at", null: false
    t.index ["file_resource_id"], name: "index_accessibility_check_results_on_file_resource_id"
  end

  create_table "actors", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "display_name"
    t.string "email"
    t.string "given_name"
    t.string "orcid"
    t.string "psu_id"
    t.string "surname"
    t.datetime "updated_at", null: false
    t.index ["orcid"], name: "index_actors_on_orcid", unique: true
    t.index ["psu_id"], name: "index_actors_on_psu_id", unique: true
  end

  create_table "api_tokens", force: :cascade do |t|
    t.integer "application_id"
    t.datetime "created_at", null: false
    t.datetime "last_used_at", precision: nil
    t.string "token"
    t.datetime "updated_at", null: false
    t.index ["application_id"], name: "index_api_tokens_on_application_id"
    t.index ["token"], name: "index_api_tokens_on_token", unique: true
  end

  create_table "application_settings", force: :cascade do |t|
    t.text "announcement"
    t.datetime "created_at", null: false
    t.string "read_only_message"
    t.datetime "updated_at", null: false
  end

  create_table "authorship_affiliations", force: :cascade do |t|
    t.bigint "authorship_id", null: false
    t.bigint "research_organization_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["authorship_id", "research_organization_id"], name: "index_authorship_affiliations_on_authorship_and_organization", unique: true
    t.index ["authorship_id"], name: "index_authorship_affiliations_on_authorship_id"
    t.index ["research_organization_id"], name: "index_authorship_affiliations_on_research_organization_id"
  end

  create_table "authorships", force: :cascade do |t|
    t.bigint "actor_id"
    t.datetime "created_at", null: false
    t.string "display_name"
    t.string "email"
    t.string "given_name"
    t.string "instance_token"
    t.integer "position", null: false
    t.bigint "resource_id"
    t.string "resource_type"
    t.string "surname"
    t.datetime "updated_at", null: false
    t.index ["actor_id"], name: "index_authorships_on_actor_id"
    t.index ["instance_token"], name: "index_authorships_on_instance_token"
    t.index ["resource_type", "resource_id"], name: "index_authorships_on_resource_type_and_resource_id"
  end

  create_table "bookmarks", id: :serial, force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.string "document_id"
    t.string "document_type"
    t.binary "title"
    t.datetime "updated_at", precision: nil, null: false
    t.integer "user_id", null: false
    t.string "user_type"
    t.index ["document_id"], name: "index_bookmarks_on_document_id"
    t.index ["user_id"], name: "index_bookmarks_on_user_id"
  end

  create_table "collection_work_memberships", force: :cascade do |t|
    t.bigint "collection_id", null: false
    t.datetime "created_at", null: false
    t.integer "position"
    t.datetime "updated_at", null: false
    t.bigint "work_id", null: false
    t.index ["collection_id", "work_id"], name: "index_collection_work_memberships_on_collection_id_and_work_id", unique: true
    t.index ["collection_id"], name: "index_collection_work_memberships_on_collection_id"
    t.index ["work_id"], name: "index_collection_work_memberships_on_work_id"
  end

  create_table "collections", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "deposited_at", precision: nil
    t.bigint "depositor_id", null: false
    t.string "doi"
    t.jsonb "metadata"
    t.boolean "notify_editors", default: false
    t.string "thumbnail_selection", default: "default_icon"
    t.datetime "updated_at", null: false
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }
    t.index ["depositor_id"], name: "index_collections_on_depositor_id"
  end

  create_table "curatorships", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id"
    t.bigint "work_id"
    t.index ["user_id"], name: "index_curatorships_on_user_id"
    t.index ["work_id"], name: "index_curatorships_on_work_id"
  end

  create_table "external_apps", force: :cascade do |t|
    t.string "contact_email"
    t.datetime "created_at", null: false
    t.string "name"
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_external_apps_on_name", unique: true
  end

  create_table "featured_resources", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "resource_id"
    t.string "resource_type"
    t.uuid "resource_uuid"
    t.datetime "updated_at", null: false
    t.index ["resource_type", "resource_id"], name: "index_featured_resources_on_resource_type_and_resource_id"
    t.index ["resource_uuid", "resource_type", "resource_id"], name: "index_featured_resources_on_uuid_and_resource", unique: true
  end

  create_table "file_resources", force: :cascade do |t|
    t.boolean "auto_remediated_version", default: false, null: false
    t.datetime "auto_remediation_failed_at"
    t.datetime "created_at", null: false
    t.datetime "deposited_at", precision: nil
    t.jsonb "file_data"
    t.boolean "remediated_version", default: false, null: false
    t.string "remediation_job_uuid"
    t.datetime "updated_at", null: false
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }
  end

  create_table "file_version_memberships", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "file_resource_id", null: false
    t.string "title"
    t.datetime "updated_at", null: false
    t.bigint "work_version_id", null: false
    t.index ["file_resource_id"], name: "index_file_version_memberships_on_file_resource_id"
    t.index ["work_version_id", "title"], name: "index_file_version_memberships_on_work_version_id_and_title", unique: true
    t.index ["work_version_id"], name: "index_file_version_memberships_on_work_version_id"
  end

  create_table "funding_references", force: :cascade do |t|
    t.bigint "work_version_id", null: false
    t.bigint "research_organization_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["research_organization_id"], name: "index_funding_references_on_research_organization_id"
    t.index ["work_version_id", "research_organization_id"], name: "index_funding_references_on_work_version_and_organization", unique: true
    t.index ["work_version_id"], name: "index_funding_references_on_work_version_id"
  end

  create_table "groups", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "name"
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_groups_on_name", unique: true
  end

  create_table "legacy_identifiers", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.string "old_id"
    t.bigint "resource_id", null: false
    t.string "resource_type", null: false
    t.datetime "updated_at", null: false
    t.integer "version"
    t.index ["resource_type", "resource_id"], name: "index_legacy_identifiers_on_resource_type_and_resource_id"
    t.index ["version", "old_id"], name: "index_legacy_identifiers_on_version_and_old_id", unique: true
  end

  create_table "research_organizations", force: :cascade do |t|
    t.string "ror_id", null: false
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["ror_id"], name: "index_research_organizations_on_ror_id", unique: true
  end

  create_table "searches", id: :serial, force: :cascade do |t|
    t.datetime "created_at", precision: nil, null: false
    t.binary "query_params"
    t.datetime "updated_at", precision: nil, null: false
    t.integer "user_id"
    t.string "user_type"
    t.index ["user_id"], name: "index_searches_on_user_id"
  end

  create_table "thumbnail_uploads", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "file_resource_id", null: false
    t.bigint "resource_id", null: false
    t.string "resource_type", null: false
    t.datetime "updated_at", null: false
    t.index ["file_resource_id"], name: "index_thumbnail_uploads_on_file_resource_id", unique: true
    t.index ["resource_type", "resource_id"], name: "index_thumbnail_uploads_on_resource", unique: true
  end

  create_table "user_group_memberships", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.bigint "group_id", null: false
    t.datetime "updated_at", null: false
    t.bigint "user_id", null: false
    t.index ["group_id"], name: "index_user_group_memberships_on_group_id"
    t.index ["user_id"], name: "index_user_group_memberships_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.string "access_id"
    t.boolean "active", default: true
    t.bigint "actor_id", null: false
    t.boolean "admin_enabled", default: false
    t.datetime "created_at", null: false
    t.string "email"
    t.boolean "opt_in_stats_email", default: true
    t.string "provider"
    t.string "uid"
    t.datetime "updated_at", null: false
    t.index ["access_id"], name: "index_users_on_access_id", unique: true
    t.index ["actor_id"], name: "index_users_on_actor_id"
  end

  create_table "versions", force: :cascade do |t|
    t.boolean "changed_by_system", default: false, null: false
    t.datetime "created_at", precision: nil
    t.string "event", null: false
    t.bigint "item_id", null: false
    t.string "item_type", null: false
    t.jsonb "object"
    t.jsonb "object_changes"
    t.integer "resource_id"
    t.string "resource_type"
    t.string "whodunnit"
    t.integer "work_version_id"
    t.index ["item_type", "item_id"], name: "index_versions_on_item_type_and_item_id"
    t.index ["resource_type", "resource_id"], name: "index_versions_on_resource_type_and_resource_id"
    t.index ["work_version_id"], name: "index_versions_on_work_version_id"
  end

  create_table "view_statistics", force: :cascade do |t|
    t.integer "count", default: 0
    t.datetime "created_at", null: false
    t.date "date", null: false
    t.bigint "resource_id", null: false
    t.string "resource_type", null: false
    t.datetime "updated_at", null: false
    t.index ["resource_type", "resource_id", "date"], name: "index_view_statistics_on_resource_type_and_resource_id_and_date"
    t.index ["resource_type", "resource_id"], name: "index_view_statistics_on_resource_type_and_resource_id"
  end

  create_table "work_versions", force: :cascade do |t|
    t.string "aasm_state"
    t.boolean "accessibility_remediation_requested"
    t.datetime "auto_remediation_started_at"
    t.datetime "created_at", null: false
    t.string "doi"
    t.boolean "draft_curation_requested"
    t.bigint "external_app_id"
    t.boolean "imported_metadata_from_rmd"
    t.jsonb "metadata"
    t.boolean "mint_doi_requested"
    t.boolean "open_access_upload"
    t.string "open_access_version"
    t.datetime "published_at", precision: nil
    t.boolean "remediated_version", default: false, null: false
    t.datetime "removed_at", precision: nil
    t.datetime "sent_for_curation_at", precision: nil
    t.datetime "updated_at", null: false
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }
    t.integer "version_number", null: false
    t.datetime "withdrawn_at", precision: nil
    t.bigint "work_id"
    t.index ["external_app_id"], name: "index_work_versions_on_external_app_id"
    t.index ["work_id", "version_number"], name: "index_work_versions_on_work_id_and_version_number", unique: true
    t.index ["work_id"], name: "index_work_versions_on_work_id"
  end

  create_table "works", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.datetime "deposit_agreed_at", precision: nil
    t.string "deposit_agreement_version"
    t.datetime "deposited_at", precision: nil
    t.bigint "depositor_id", null: false
    t.string "doi"
    t.datetime "embargoed_until", precision: nil
    t.boolean "notify_editors", default: false
    t.bigint "proxy_id"
    t.string "thumbnail_selection", default: "default_icon"
    t.boolean "under_manual_review"
    t.datetime "updated_at", null: false
    t.uuid "uuid", default: -> { "uuid_generate_v4()" }
    t.string "work_type"
    t.boolean "contains_human_subjects"
    t.index ["depositor_id"], name: "index_works_on_depositor_id"
    t.index ["proxy_id"], name: "index_works_on_proxy_id"
  end

  add_foreign_key "accessibility_check_results", "file_resources", on_delete: :cascade
  add_foreign_key "api_tokens", "external_apps", column: "application_id"
  add_foreign_key "authorship_affiliations", "authorships"
  add_foreign_key "authorship_affiliations", "research_organizations"
  add_foreign_key "authorships", "actors"
  add_foreign_key "collection_work_memberships", "collections"
  add_foreign_key "collection_work_memberships", "works"
  add_foreign_key "collections", "actors", column: "depositor_id"
  add_foreign_key "curatorships", "users"
  add_foreign_key "curatorships", "works"
  add_foreign_key "file_version_memberships", "file_resources"
  add_foreign_key "file_version_memberships", "work_versions"
  add_foreign_key "funding_references", "research_organizations"
  add_foreign_key "funding_references", "work_versions"
  add_foreign_key "thumbnail_uploads", "file_resources"
  add_foreign_key "user_group_memberships", "groups"
  add_foreign_key "user_group_memberships", "users"
  add_foreign_key "users", "actors"
  add_foreign_key "work_versions", "external_apps"
  add_foreign_key "work_versions", "works"
  add_foreign_key "works", "actors", column: "depositor_id"
  add_foreign_key "works", "actors", column: "proxy_id"
end
