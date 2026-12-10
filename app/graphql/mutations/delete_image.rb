# frozen_string_literal: true

module Mutations
  # Soft deletes an Image: it is marked DELETED (and so drops out of images
  # connections unless includeDeleted is asked for) but kept, so restoreImage
  # can bring it back. hardDeleteImage removes it for good.
  #
  # The payload is unchanged from when this was a hard delete -- the frozen
  # mobile app (SeedTrialReports deleteImageFromServer) reads imageId and
  # errors only -- so that client keeps working and simply stops being able to
  # destroy images irreversibly.
  class DeleteImage < BaseMutation
    argument :image_id, ID,
             description: 'The image to be soft deleted',
             required: true,
             loads: Types::ImageType

    field :image_id, ID, null: true
    field :errors, [Types::MutationError], null: false

    def authorized?(image:, **_attributes)
      authorize image, :soft_delete?
    end

    def resolve(image:, **_attributes)
      id = PlantApiSchema.id_from_object(image, Image, {})
      # Deleting an already-deleted image is a no-op success, so a client retry
      # does not surface as an error.
      result = image.visibility_deleted? || image.update(visibility: :deleted)
      {
        image_id: result ? id : nil,
        errors: errors_from_active_record(image.errors)
      }
    end
  end
end
