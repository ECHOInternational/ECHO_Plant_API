# frozen_string_literal: true

module Types
  # Defines the Life Cycle Event Interface
  module LifeCycleEventType
    include Types::BaseInterface

    description 'Notation of Plant Lifecycle Events from planting to end-of-life'

    field :id, ID,
          null: false

    field :uuid, ID,
          description: 'The internal database ID for all life cycle events',
          null: false,
          method: :id

    field :images, Types::ImageType.connection_type,
          description: 'A list of images related to a life cycle event',
          null: true do
      argument :include_deleted, Boolean,
               required: false,
               default_value: false,
               description: 'Also list soft-deleted images (deleteImage), e.g. to offer restoring them. Default false.'
    end

    field :notes, String,
          description: 'Full text notes for a life cycle event',
          null: true

    field :specimen, Types::SpecimenType,
          description: 'The Specimen to which this life cycle event belongs',
          null: false

    field :datetime, GraphQL::Types::ISO8601DateTime,
          description: 'The date and time that the life cycle event took place',
          null: false

    field :deleted, Boolean,
          description: 'Indicates if the lifecycle event has been soft-deleted.',
          null: false

    field :can_edit, Boolean,
          null: false,
          description: 'True when the current user may update this life cycle event.'

    # Default implementation: delegates to LifeCycleEventPolicy#update? via Pundit.
    # Concrete event types inherit this through the interface module.
    def can_edit
      Pundit.policy(context[:current_user], @object).update?
    end

    field :created_at, GraphQL::Types::ISO8601DateTime,
          description: 'The date and time that the record was created',
          null: false

    field :updated_at, GraphQL::Types::ISO8601DateTime,
          description: 'The date and time that the record was last updated',
          null: false

    definition_methods do # rubocop:disable all
      def resolve_type(object, _context) #rubocop:disable all
        case object
        when AcquireEvent
          Types::AcquireEventType
        when ThinningEvent
          Types::ThinningEventType
        when NutrientDeficiencyEvent
          Types::NutrientDeficiencyEventType
        when StakingEvent
          Types::StakingEventType
        when TrellisingEvent
          Types::TrellisingEventType
        when DiseaseEvent
          Types::DiseaseEventType
        when PestEvent
          Types::PestEventType
        when PruningEvent
          Types::PruningEventType
        when WeedManagementEvent
          Types::WeedManagementEventType
        when CultivatingEvent
          Types::CultivatingEventType
        when CompostingEvent
          Types::CompostingEventType
        when MulchingEvent
          Types::MulchingEventType
        when FertilizingEvent
          Types::FertilizingEventType
        when OtherEvent
          Types::OtherEventType
        when EndOfLifeEvent
          Types::EndOfLifeEventType
        when FloweringEvent
          Types::FloweringEventType
        when GerminationEvent
          Types::GerminationEventType
        when WeatherEvent
          Types::WeatherEventType
        when SoilPreparationEvent
          Types::SoilPreparationEventType
        when HarvestEvent
          Types::HarvestEventType
        when PlantingEvent
          Types::PlantingEventType
        when MovementEvent
          Types::MovementEventType
        else
          raise("Unexpected object: #{obj}")
        end
      end
    end
  end
end
