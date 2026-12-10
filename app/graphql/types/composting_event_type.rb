# frozen_string_literal: true

module Types
  # Defines fields for a Composting event
  class CompostingEventType < Types::BaseObject
    global_id_field :id
    implements GraphQL::Types::Relay::Node
    implements Types::LifeCycleEventType

    description 'Actions taken to add organic material to soil'

    def images(include_deleted: false)
      Pundit.policy_scope(context[:current_user], @object.images).listable(include_deleted: include_deleted).display_ordered
    end
  end
end
