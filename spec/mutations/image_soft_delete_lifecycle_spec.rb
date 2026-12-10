# frozen_string_literal: true

require 'rails_helper'

# Edit, soft delete, restore and hard delete of images, for organization
# members. The regression this pins: ImagePolicy used to require trust > 1 on
# top of the parent's update?, so a trust-1 organization editor could add an
# image (CreateImage only asks the parent) but never edit or delete it.
RSpec.describe 'Image edit / soft delete / restore / hard delete', type: :graphql_mutation do
  let(:org) { create(:organization, :real) }
  let(:other_org) { create(:organization, :real) }
  let(:plant) { create(:plant, :private, owner_organization_id: org.id, source_organization_id: org.id) }
  let(:image) { create(:image, :public, imageable: plant) }
  let(:image_gid) { PlantApiSchema.id_from_object(image, Image, {}) }

  def org_actor(role, trust: 1, organization: org)
    principal = create(:principal)
    User.new(
      'uid' => principal.external_uid,
      'email' => principal.email,
      'trust_levels' => { 'plant' => trust },
      'organizations' => [{ 'id' => organization.id, 'name' => organization.name,
                            'roles' => { 'plant' => role } }]
    ).tap do |u|
      u.principal = principal
      u.personal_organization = Organization.personal_for!(principal)
    end
  end

  def run(document, user, input)
    PlantApiSchema.execute(document, context: { current_user: user }, variables: { input: input })
  end

  let(:update_doc) do
    <<~GRAPHQL
      mutation($input: UpdateImageInput!) { updateImage(input: $input) { image { name } errors { message } } }
    GRAPHQL
  end
  let(:delete_doc) do
    <<~GRAPHQL
      mutation($input: DeleteImageInput!) { deleteImage(input: $input) { imageId errors { message } } }
    GRAPHQL
  end
  let(:restore_doc) do
    <<~GRAPHQL
      mutation($input: RestoreImageInput!) { restoreImage(input: $input) { image { visibility } errors { message code } } }
    GRAPHQL
  end
  let(:hard_delete_doc) do
    <<~GRAPHQL
      mutation($input: HardDeleteImageInput!) { hardDeleteImage(input: $input) { imageId errors { field message code } } }
    GRAPHQL
  end

  describe 'a trust-1 organization editor (the reported bug)' do
    let(:user) { org_actor('editor') }

    it 'can edit the metadata of an image on the organization record' do
      result = run(update_doc, user, { imageId: image_gid, name: 'renamed' })
      expect(result['errors']).to be_nil
      expect(result.dig('data', 'updateImage', 'image', 'name')).to eq 'renamed'
    end

    it 'can soft delete and restore it, and it comes back private' do
      expect(run(delete_doc, user, { imageId: image_gid })['errors']).to be_nil
      expect(image.reload).to be_visibility_deleted

      result = run(restore_doc, user, { imageId: image_gid })
      expect(result['errors']).to be_nil
      expect(result.dig('data', 'restoreImage', 'image', 'visibility')).to eq 'PRIVATE'
      expect(image.reload).to be_visibility_private
    end

    it 'cannot hard delete it' do
      image.update!(visibility: :deleted)
      result = run(hard_delete_doc, user, { imageId: image_gid })
      expect(result.dig('errors', 0, 'extensions', 'code')).to eq 403
      expect(Image.exists?(image.id)).to be true
    end
  end

  describe 'a steward (can soft delete records, is not org admin)' do
    it 'cannot hard delete' do
      image.update!(visibility: :deleted)
      result = run(hard_delete_doc, org_actor('steward', trust: 2), { imageId: image_gid })
      expect(result.dig('errors', 0, 'extensions', 'code')).to eq 403
    end
  end

  describe 'an org admin of the owning organization' do
    let(:user) { org_actor('org_admin') }

    it 'must soft delete first' do
      result = run(hard_delete_doc, user, { imageId: image_gid })
      expect(result['errors']).to be_nil
      expect(result.dig('data', 'hardDeleteImage', 'imageId')).to be_nil
      expect(result.dig('data', 'hardDeleteImage', 'errors', 0, 'code')).to eq 400
      expect(Image.exists?(image.id)).to be true
    end

    it 'can hard delete a soft-deleted image' do
      run(delete_doc, user, { imageId: image_gid })
      result = run(hard_delete_doc, user, { imageId: image_gid })
      expect(result['errors']).to be_nil
      expect(result.dig('data', 'hardDeleteImage', 'imageId')).to eq image_gid
      expect(Image.exists?(image.id)).to be false
    end

    it 'can hard delete a soft-deleted image on a life-cycle event of an organization specimen' do
      specimen = create(:specimen, :private, owner_organization_id: org.id, source_organization_id: org.id)
      event = create(:acquire_event, specimen: specimen)
      event_image = create(:image, :deleted, imageable: event)
      result = run(hard_delete_doc, user, { imageId: PlantApiSchema.id_from_object(event_image, Image, {}) })
      expect(result['errors']).to be_nil
      expect(Image.exists?(event_image.id)).to be false
    end
  end

  describe 'an org admin of a different organization' do
    it 'cannot soft delete or hard delete' do
      user = org_actor('org_admin', organization: other_org)
      expect(run(delete_doc, user, { imageId: image_gid }).dig('errors', 0, 'extensions', 'code')).to eq 403
      image.update!(visibility: :deleted)
      expect(run(hard_delete_doc, user, { imageId: image_gid }).dig('errors', 0, 'extensions', 'code')).to eq 403
    end
  end

  describe 'a read-only organization member' do
    it 'cannot edit, soft delete or restore' do
      user = org_actor('member', trust: 2)
      expect(run(update_doc, user, { imageId: image_gid, name: 'x' }).dig('errors', 0, 'extensions', 'code')).to eq 403
      expect(run(delete_doc, user, { imageId: image_gid }).dig('errors', 0, 'extensions', 'code')).to eq 403
      image.update!(visibility: :deleted)
      expect(run(restore_doc, user, { imageId: image_gid }).dig('errors', 0, 'extensions', 'code')).to eq 403
    end
  end

  describe 'a system superuser' do
    it 'can hard delete a soft-deleted image' do
      image.update!(visibility: :deleted)
      result = run(hard_delete_doc, build(:user, :superadmin), { imageId: image_gid })
      expect(result['errors']).to be_nil
      expect(Image.exists?(image.id)).to be false
    end
  end

  describe 'restoring an image that is not deleted' do
    it 'returns a 400 payload error' do
      result = run(restore_doc, org_actor('editor'), { imageId: image_gid })
      expect(result.dig('data', 'restoreImage', 'errors', 0, 'code')).to eq 400
    end
  end

  describe 'images connections and capability flags' do
    let!(:live) { image }
    let!(:gone) { create(:image, :deleted, imageable: plant) }
    let(:plant_doc) do
      <<~GRAPHQL
        query($id: ID!, $inc: Boolean) {
          plant(id: $id) {
            images(includeDeleted: $inc) { edges { node { uuid visibility canEdit canDelete canRestore canHardDelete } } }
          }
        }
      GRAPHQL
    end

    def nodes(user, inc)
      result = PlantApiSchema.execute(plant_doc, context: { current_user: user },
                                                 variables: { id: PlantApiSchema.id_from_object(plant, Plant, {}), inc: inc })
      expect(result['errors']).to be_nil
      result.dig('data', 'plant', 'images', 'edges').map { |e| e['node'] }
    end

    it 'leaves soft-deleted images out by default' do
      expect(nodes(org_actor('editor'), nil).map { |n| n['uuid'] }).to eq [live.id]
    end

    it 'lists them with includeDeleted' do
      expect(nodes(org_actor('editor'), true).map { |n| n['uuid'] }).to contain_exactly(live.id, gone.id)
    end

    it 'reports edit/soft-delete/restore for an editor and hard delete only for an org admin' do
      editor_flags = nodes(org_actor('editor'), true).to_h { |n| [n['uuid'], n] }
      expect(editor_flags[live.id]).to include('canEdit' => true, 'canDelete' => true, 'canHardDelete' => false)
      expect(editor_flags[gone.id]).to include('canRestore' => true, 'canHardDelete' => false)

      admin_flags = nodes(org_actor('org_admin'), true).to_h { |n| [n['uuid'], n] }
      expect(admin_flags[gone.id]).to include('canHardDelete' => true)
    end
  end
end
