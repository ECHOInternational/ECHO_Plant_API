# frozen_string_literal: true

module Mutations
  # Permanently deletes an Image record. Irreversible, so it is limited to an
  # org_admin of the organization owning the image's parent record (or a system
  # superuser), and only accepts an image that has already been soft deleted
  # with deleteImage: removing an image always takes two deliberate steps.
  class HardDeleteImage < BaseMutation
    argument :image_id, ID,
             description: 'The soft-deleted image to be permanently deleted.',
             required: true,
             loads: Types::ImageType

    field :image_id, ID, null: true
    field :errors, [Types::MutationError], null: false

    def authorized?(image:, **_attributes)
      authorize image, :destroy?
    end

    def resolve(image:, **_attributes)
      id = PlantApiSchema.id_from_object(image, Image, {})
      unless image.visibility_deleted?
        return {
          image_id: nil,
          errors: [{ field: 'imageId',
                     message: 'image must be soft deleted (deleteImage) before it can be permanently deleted',
                     code: 400 }]
        }
      end

      result = image.destroy
      {
        image_id: result ? id : nil,
        errors: errors_from_active_record(image.errors)
      }
    end
  end
end
