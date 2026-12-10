# frozen_string_literal: true

module Types
  # Defines fields for a plant
  class PlantType < Types::BaseObject # rubocop:disable Metrics/ClassLength
    global_id_field :id
    implements GraphQL::Types::Relay::Node

    include Types::Concerns::CapabilityFields
    include Types::Concerns::DraftFields
    include Types::Concerns::RangeLiteralFields

    description 'A plant is a crop species available through the Plant API.'

    field :primary_common_name, String,
          description: 'A common name for the plant in the current language requested (if available).',
          null: true
    field :common_names, Types::CommonNameType.connection_type,
          description: 'Language specific names for a plant, primary names first, then by name and id.',
          null: true do
      argument :language, String,
               required: false,
               description: 'Only names stored under this language code, compared case-insensitively ' \
                            '(e.g. "EN" or "UND").'
    end
    field :tolerances, Types::ToleranceType::ToleranceConnectionWithTotalCountType,
          description: 'A list of tolerances related to a plant',
          null: true,
          connection: true
    field :antinutrients, Types::AntinutrientType::AntinutrientConnectionWithTotalCountType,
          description: 'A list of antinutrients related to a plant',
          null: true,
          connection: true
    field :growth_habits, Types::GrowthHabitType::GrowthHabitConnectionWithTotalCountType,
          description: 'A list of growth habits related to a plant',
          null: true,
          connection: true
    field :categories, Types::CategoryType::CategoryConnectionWithTotalCountType,
          description: 'A list of categories to which a plant belongs',
          null: true,
          connection: true
    field :koppen_zones, Types::KoppenZoneType::KoppenZoneConnectionWithTotalCountType,
          description: 'The Köppen-Geiger climate zones a plant is suited to. Most ' \
                       'assignments sit at the subgroup level (Cf, BS) rather than a ' \
                       'full class, which records what is known without asserting a ' \
                       'summer-temperature class.',
          null: true,
          connection: true
    field :varieties, Types::VarietyType::VarietyConnectionWithTotalCountType,
          null: true,
          connection: true
    field :uuid, ID,
          description: 'The internal database ID for a plant',
          null: false,
          method: :id
    field :scientific_name, String,
          description: 'The scientific name for a plant (always render italicized)',
          null: true
    field :scientific_name_authority, String,
          description: 'The taxonomic authority of the scientific name, e.g. "L." or "(L.) Merr."; ' \
                       'not part of the name itself',
          null: true
    field :safety_level, Types::SafetyLevelEnum,
          description: 'The safety warning recorded against this plant. NONE means no warning ' \
                       'recorded, not that the plant is safe',
          null: false
    field :safety_warning, Boolean,
          description: 'True when a safety warning of any level is recorded',
          null: false
    field :edibility_uncertain, Boolean,
          description: 'True when the source is unsure that this plant, or one of its parts, is ' \
                       'edible at all',
          null: false
    field :meets_quality_bar, Boolean,
          description: "True when the plant meets its data source's publication rule (the quality " \
                       'bar for publishing waves and indexing). Always true for plants of a source ' \
                       'without a rule, such as ECHO.',
          null: false,
          resolver_method: :meets_quality_bar?
    field :family_names, String,
          description: 'The family names for a plant',
          null: true
    field :family, Types::FamilyType,
          description: 'The botanical family this plant belongs to',
          null: true
    field :genus, String,
          description: 'The genus of a plant',
          null: true
    field :has_edible_green_leaves, Boolean,
          description: 'Indicates whether or not a plant has edible green leaves',
          null: true
    field :has_edible_immature_fruit, Boolean,
          description: 'Indicates whether or not a plant has edible immature fruit',
          null: true
    field :has_edible_mature_fruit, Boolean,
          description: 'Indicates whether or not a plant has edible mature fruit',
          null: true
    field :can_be_used_for_fodder, Boolean,
          description: 'Indicates whether or not a plant can be used for fodder',
          null: true
    field :early_growth_phase, Types::EarlyGrowthPhaseEnum,
          description: 'Describes how vigorously a plant grows during early growth stages',
          null: true
    field :life_cycle, Types::LifeCycleEnum,
          description: 'Describes how long a plant takes to complete their entire life cycle',
          null: true
    field :n_accumulation_range, String,
          description: 'Describes how much nitrogren a plant may accumulate in tonnes per hectare',
          null: true
    field :biomass_production_range, String,
          description: 'Describes how much biomass a plant may produce in kilograms of nitrogen per hectare',
          null: true
    field :optimal_temperature_range, String,
          description: 'Describes the optimal range of temperatures for a plant in degrees celsius',
          null: true
    field :optimal_rainfall_range, String,
          description: 'Describes the optimal range of rainfall needed for a plant in mm',
          null: true
    field :seasonality_days_range, String,
          description: 'Describes a range of the number of days to maturity or havest',
          null: true
    field :optimal_altitude_range, String,
          description: 'Describes the optimal range of altitudes for a plant in meters',
          null: true
    field :ph_range, String,
          description: 'Describes the optimal range of soil pH for a plant',
          null: true
    # Translated Fields
    field :description, String,
          description: 'A translated description of a plant',
          null: true
    field :safety_note, String,
          description: 'A translated note on the safety warning: which part, preparation or ' \
                       'quantity is harmful',
          null: true
    field :edible_parts_text, String,
          description: 'A translated, comma-separated list of the edible parts of a plant, ' \
                       'e.g. "Nuts, Fruit"',
          null: true
    field :habitat, String,
          description: 'A translated description of the climate, soils and altitudes the plant ' \
                       'grows in',
          null: true
    field :notes, String,
          description: 'Translated free-form curator notes on the plant',
          null: true
    field :created_by, String,
          description: "The user ID of a plant's creator",
          null: true,
          deprecation_reason: 'Use createdByPrincipal; email-based ownership is being retired.'
    field :owned_by, String,
          description: "The user ID of a plant's owner",
          null: true,
          deprecation_reason: 'Use ownerOrganization; email-based ownership is being retired.'
    field :images, Types::ImageType.connection_type,
          description: 'A list of images related to a plant',
          null: true do
      argument :include_deleted, Boolean,
               required: false,
               default_value: false,
               description: 'Also list soft-deleted images (deleteImage), e.g. to offer restoring them. Default false.'
    end
    field :translations, [Types::PlantType::PlantTranslationType],
          description: 'Translations of translatable plant fields',
          null: false,
          method: :translations_array
    field :visibility, Types::VisibilityEnum,
          description: 'The visibility of the plant. Can be: PUBLIC, PRIVATE, DRAFT, DELETED',
          null: false,
          deprecation_reason: 'Use publicationState/accessLevel/deletedAt.'

    # New ownership/provenance fields (design.md section 4 and 8).
    field :owner_organization, Types::OrganizationType, null: true,
                                                        description: 'The organization that owns this plant.'
    field :source_organization, Types::OrganizationType, null: true,
                                                         description: 'The organization that originally sourced this plant.'
    field :created_by_principal, Types::PrincipalType, null: true,
                                                       description: 'The principal that created this plant.'
    field :publication_state, Types::PublicationStateEnum, null: true,
                                                           description: 'Whether this plant is a draft or published.'
    field :access_level, Types::AccessLevelEnum, null: true,
                                                 description: 'Whether this plant is visible to the owning organization only or publicly.'
    field :deleted_at, GraphQL::Types::ISO8601DateTime, null: true,
                                                        description: 'When this plant was soft-deleted, or null if not deleted.'
    field :info_sheet_description, String,
          description: 'A translated description suitable for an ECHO Plant information sheet',
          null: true
    field :origin, String,
          description: 'A translated description of the origin of a plant',
          null: true
    field :uses, String,
          description: 'A translated description of the uses for a plant',
          null: true
    field :cultivation, String,
          description: 'A translated set of instructions for the cultivation of a plant',
          null: true
    field :harvesting_and_seed_production, String,
          description: 'A translated descripion on the harvesting and seed production of a plant',
          null: true
    field :pests_and_diseases, String,
          description: 'A translated description of common pests and diseases of a plant',
          null: true
    field :cooking_and_nutrition, String,
          description: 'A translated description of cooking and nutrition data for a plant',
          null: true
    # field :varieties, String,
    #       description: 'A translated description of the varieties of a plant',
    #       null: true
    field :attribution, String,
          description: 'A translated attribution statement for the data stored for a plant',
          null: true
    field :edible_green_leaves_note, String,
          description: 'Translated full text description of whther or not a plant has edible green leaves',
          null: true
    field :edible_immature_fruit_note, String,
          description: 'Translated full text description of whether or not a plant has edible immature fruit',
          null: true
    field :edible_mature_fruit_note, String,
          description: 'Translated full text description of whether or not a plant has edible mature fruit',
          null: true
    field :used_for_fodder_note, String,
          description: 'Translated full text description of whether or not the plant can be used for fodder',
          null: true
    field :tolerance_note, String,
          description: 'Translated full text description of tolerances related to a plant',
          null: true
    field :antinutrient_note, String,
          description: 'Translated full text description of antinutrients related to a plant',
          null: true
    field :seeding_rate, String,
          description: 'Translated information about the seeding rate for a plant',
          null: true
    field :planting_instructions, String,
          description: 'Translated planting instructions for a plant',
          null: true
    field :asia_regional_info, String,
          description: 'Translated information about a plant that is specifically relevant to Asia',
          null: true
    field :life_cycle_note, String,
          description: "Translated full text description of the plant's life cycle",
          null: true
    field :n_accumulation_note, String,
          description: 'Translated full text description of the capacity for nitrogen accumulation for plant',
          null: true
    field :biomass_production_note, String,
          description: 'Translated full text description of the data held in the biomass production attribute',
          null: true
    field :optimal_temperature_note, String,
          description: "Translated full text description of a plan's optimal temperature range",
          null: true
    field :optimal_rainfall_note, String,
          description: "Translated full text description of a plant's rainfall needs",
          null: true
    field :seasonality_note, String,
          description: "Translated full text description of a plant's seasonal cycle",
          null: true
    field :early_growth_phase_note, String,
          description: 'Translated full text description of the early growth phase of a plant',
          null: true
    field :altitude_note, String,
          description: 'Translated full text description of the altitude attributes of a plant',
          null: true
    field :ph_note, String,
          description: 'Translated full text description of the ph attributes of a plant',
          null: true
    field :growth_habits_note, String,
          description: 'Translated full text description of the growth habits for a plant',
          null: true
    field :created_at, GraphQL::Types::ISO8601DateTime,
          description: 'The date and time that the record was created',
          null: false
    field :updated_at, GraphQL::Types::ISO8601DateTime,
          description: 'The date and time that the record was last updated',
          null: false
    field :record_history, Types::ChangeEntryType::ChangeEntryConnectionWithTotalCountType,
          description: 'Audit timeline for this plant and its common names, relation links and images, newest first. Visible only to users who may edit the plant.',
          null: true,
          connection: true,
          max_page_size: 50
    # field :versions, Types::PlantType::PlantVersionConnectionWithTotalCountType, null: false, connection: true

    # Children are loaded for a whole page of plants at once (Loaders::Batch):
    # the same SQL as the per-plant association, with plant_id IN (...), then
    # split by plant in the order the query returned.
    def images(include_deleted: false)
      user = context[:current_user]
      key = include_deleted ? :plant_images_with_deleted : :plant_images
      Loaders::Batch.for(context, key, default: []) do |ids|
        Pundit.policy_scope(user, Image.where(imageable_type: 'Plant', imageable_id: ids))
              .listable(include_deleted: include_deleted)
              .display_ordered.to_a.group_by(&:imageable_id)
      end.load(@object.id)
    end

    # Actor identity is sensitive, so history is gated by the same policy that
    # gates editing. Raising here lets the schema-level rescue render the
    # standard 401/403.
    def record_history
      raise Pundit::NotAuthorizedError.new(query: :update?, record: @object, policy: nil) unless resolved_policy.update?

      ChangeHistory::Query.new(@object).relation
    end

    def visibility
      @object.visibility.to_sym
    end

    # No ORDER BY, as before: one plant's rows come back in the order the
    # per-plant join returned them.
    def categories
      user = context[:current_user]
      Loaders::Batch.for(context, :plant_categories, default: []) do |ids|
        relation = Category.joins(:categories_plants).where(categories_plants: { plant_id: ids })
                           .select('categories.*, categories_plants.plant_id AS batch_plant_id')
        Pundit.policy_scope(user, relation).to_a.group_by { |category| category['batch_plant_id'] }
      end.load(@object.id)
    end

    def varieties
      user = context[:current_user]
      # When the plants list resolver has eager-loaded :varieties, filter the
      # in-memory records with the same rules Pundit's policy_scope would apply
      # (OwnedResourcePolicy::Scope) instead of issuing a fresh per-plant query.
      # This preserves the exact visible set while eliminating the N+1. When the
      # association is not loaded (single-plant contexts) fall back to the SQL
      # policy_scope so we don't force-load the association.
      if @object.association(:varieties).loaded?
        policy_scope_loaded(user, @object.varieties.to_a)
      else
        Pundit.policy_scope(user, @object.varieties)
      end
    end

    # In-Ruby mirror of OwnedResourcePolicy::Scope#resolve for a loaded array.
    # Must track that scope exactly: public, or readable through an
    # organization. Email ownership stopped granting reads in S7, and trust 9
    # stopped being a global override; trust >= 10 still sees everything.
    def policy_scope_loaded(user, records)
      return records.select(&:visibility_public?) unless user
      return records if user.super_admin?

      records.select { |r| r.visibility_public? || user.reads_owned_record?(r) }
    end

    # A fixed order (FPI plan API-8) so pages are stable. Ordered in SQL (the
    # collation decides name order), so it does not use the plants resolver's
    # includes(:common_names) preload; one query per page of plants instead.
    # One stored row has a lower-case language, hence the upper() comparison.
    def common_names(language: nil)
      key = [:plant_common_names, language.presence&.upcase]
      Loaders::Batch.for(context, key, default: []) do |ids|
        names = CommonName.where(plant_id: ids).reorder(primary: :desc, name: :asc, id: :asc)
        names = names.where('upper(common_names.language) = upper(?)', language) if language.present?
        names.to_a.group_by(&:plant_id)
      end.load(@object.id)
    end

    # The data sources' rules are read once per GraphQL request.
    # Whether a plant has a non-deleted image is read for the whole page at once.
    def meets_quality_bar?
      rules = publication_rules
      rule = rules[@object.data_source_id] if @object.data_source_id
      return @object.meets_quality_bar?(rules) unless rule&.image_suffices?

      quality_image_loader.load(@object.id).then do |has_image|
        @object.meets_quality_bar?(rules, has_image: has_image)
      end
    end

    # Resolvers for new ownership/provenance fields.
    def owner_organization
      organization(@object.owner_organization_id)
    end

    def source_organization
      organization(@object.source_organization_id)
    end

    def created_by_principal
      return nil unless @object.created_by_principal_id

      Principal.find_by(id: @object.created_by_principal_id)
    end

    # CapabilityFields overrides: Plant supports soft-delete and restore.
    def delete_policy_method
      :soft_delete?
    end

    def restore_policy_method
      :restore?
    end

    # def versions
    # @object.translation.versions.where(event: "update").reorder('created_at DESC')
    # end

    private

    def publication_rules
      context[:publication_rules] ||=
        DataSource.where.not(publication_rule: nil).to_h { |source| [source.id, source.quality_rule] }
    end

    def quality_image_loader
      Loaders::Batch.for(context, :plant_has_quality_image, default: false) do |ids|
        Image.where(imageable_type: 'Plant', imageable_id: ids)
             .where.not(visibility: PublicationRule::DELETED_VISIBILITY)
             .distinct.pluck(:imageable_id).index_with(true)
      end
    end

    # Owner and source organizations of a page of plants, in one query.
    def organization(id)
      return nil unless id

      Loaders::Batch.for(context, :organizations) do |ids|
        Organization.where(id: ids).index_by(&:id)
      end.load(id)
    end
  end
end
