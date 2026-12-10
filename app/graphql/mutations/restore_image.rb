# frozen_string_literal: true

module Mutations
  # Restores a soft-deleted Image. Images keep no record of their visibility
  # before deletion, so a restored image comes back PRIVATE (the legacy restore
  # outcome); publish it again with updateImage if it should be public.
  class RestoreImage < BaseMutation
    argument :image_id, ID,
             description: 'The soft-deleted image to be restored.',
             required: true,
             loads: Types::ImageType

    field :image, Types::ImageType, null: true
    field :errors, [Types::MutationError], null: false

    def authorized?(image:, **_attributes)
      authorize image, :restore?
    end

    def resolve(image:, **_attributes)
      unless image.visibility_deleted?
        return {
          image: image,
          errors: [{ field: 'imageId', message: 'image is not deleted', code: 400 }]
        }
      end

      image.update(visibility: :private)
      {
        image: image,
        errors: errors_from_active_record(image.errors)
      }
    end
  end
end
