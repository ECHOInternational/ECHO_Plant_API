# frozen_string_literal: true

# Defines the unique security policy for Image objects.
#
# Images are inherited children in the new model: rights flow through the
# imageable record's own policy, which is organization membership.
#
#   update? / soft_delete? / restore?  -- whoever may update the parent record.
#     No separate trust-level gate: creating an image (CreateImage) only asks
#     the parent's update?, so anyone who can add an image can also correct
#     and remove it. A can_write? gate here used to strand trust-1 organization
#     editors with images they could upload but never edit or delete.
#   destroy? (hard delete, irreversible) -- org_admin of the organization that
#     owns the parent record, or a system superuser.
class ImagePolicy < OwnedResourcePolicy
  def show?
    return true if user && imageable_readable?

    super
  end

  def update?
    imageable_manageable? || super
  end

  # Soft delete and restore are reversible, so they are granted with editing.
  def soft_delete?
    imageable_manageable?
  end

  def restore?
    imageable_manageable?
  end

  # Hard delete. Images have no owner_organization_id column of their own; the
  # owning organization is the parent's (a life-cycle event's is its
  # specimen's). :manage_org is the capability only org_admin holds.
  def destroy?
    return false unless user
    return true if user.super_admin?

    org_id = imageable_owner_organization_id
    return false if org_id.nil?

    user.organization_capability?(org_id, :manage_org)
  end

  def create?
    # Images cannot be created directly they must be created through an imageable object.
    false
  end

  # Images have no owner_organization_id column; list visibility follows the
  # legacy image rules plus "images attached to records my organizations own",
  # expressed per imageable table (life-cycle events resolve through their
  # specimen).
  class Scope < OwnedResourcePolicy::Scope
    DIRECT_IMAGEABLES = {
      'Plant' => 'plants', 'Variety' => 'varieties', 'Specimen' => 'specimens',
      'Location' => 'locations', 'Category' => 'categories'
    }.freeze

    def resolve
      return public_scope unless user
      return scope.all if user.super_admin?

      org_ids = user.readable_organization_ids
      return public_scope if org_ids.empty?

      public_scope.or(scope.where(org_imageable_condition, org_ids: org_ids))
    end

    private

    def public_scope
      scope.where(visibility: :public)
    end

    def org_imageable_condition
      direct = DIRECT_IMAGEABLES.map do |type, table|
        <<~SQL.squish
          (images.imageable_type = '#{type}' AND EXISTS (
            SELECT 1 FROM #{table} t
            WHERE t.id = images.imageable_id
              AND t.owner_organization_id IN (:org_ids)))
        SQL
      end
      via_event = <<~SQL.squish
        (images.imageable_type = 'LifeCycleEvent' AND EXISTS (
          SELECT 1 FROM life_cycle_events lce
          JOIN specimens s ON s.id = lce.specimen_id
          WHERE lce.id = images.imageable_id
            AND s.owner_organization_id IN (:org_ids)))
      SQL
      (direct + [via_event]).join(' OR ')
    end
  end

  private

  # True when the actor may manage (update) the record this image hangs off,
  # per that record's own policy -- the organization capabilities, in one place.
  def imageable_manageable?
    return false unless user

    imageable = record.imageable
    return false if imageable.nil?

    Pundit.policy(user, imageable).update?
  end

  # Reading an image is gated on reading its parent, not on managing it.
  # show? used to accept the manage test because the legacy uploader-email rule
  # covered the read case separately; with that rule gone, a read-tier member of
  # the owning organization would have been unable to see a private image on a
  # record they can plainly read.
  def imageable_readable?
    imageable = record.imageable
    return false if imageable.nil?

    Pundit.policy(user, imageable).show?
  end

  def imageable_owner_organization_id
    imageable = record.imageable
    imageable = imageable.specimen if imageable.is_a?(LifeCycleEvent)
    return nil unless imageable.respond_to?(:owner_organization_id)

    imageable.owner_organization_id
  end
end
