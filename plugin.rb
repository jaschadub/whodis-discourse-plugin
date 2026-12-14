# frozen_string_literal: true

# name: whodis-discourse-plugin
# about: Shows who invited each member, and who each member has invited.
# version: 0.1.0
# authors: Jascha
# url: https://github.com/jaschadub/whodis-discourse-plugin

enabled_site_setting :whodis_enabled

register_asset "stylesheets/whodis.scss"

module ::Whodis
  # ponytail: the list of invitees is capped and not paged. Add paging if a member ever invites more than this.
  MAX_INVITEES = 200

  # Only the invite a member signed up with counts, the same rule as core's User#invited_by.
  # The invites table is joined by hand so that an invite deleted after it was used still counts.
  SIGNUP_INVITES = <<~SQL
    FROM invited_users iu
    JOIN invites i ON i.id = iu.invite_id
    JOIN users u ON u.id = iu.user_id
    WHERE iu.redeemed_at <= u.created_at + interval '5 seconds'
  SQL

  def self.visible_to?(guardian)
    case SiteSetting.whodis_visible_to
    when "everyone"
      true
    when "members"
      guardian.authenticated?
    else
      guardian.is_staff?
    end
  end

  # { member id => inviter (User) } in two queries, however many members are asked for.
  def self.inviters_for(user_ids)
    ids = user_ids.compact.uniq
    return {} if ids.empty?

    pairs =
      DB.query_array(
        "SELECT iu.user_id, i.invited_by_id #{SIGNUP_INVITES} AND iu.user_id IN (:ids) ORDER BY iu.redeemed_at DESC",
        ids: ids,
      ).to_h
    inviters = User.where(id: pairs.values.uniq).index_by(&:id)
    pairs.transform_values { |inviter_id| inviters[inviter_id] }.compact
  end

  def self.invitees_of(user)
    User
      .where(active: true, staged: false)
      .where("users.id IN (SELECT iu.user_id #{SIGNUP_INVITES} AND i.invited_by_id = ?)", user.id)
      .order(:created_at)
      .limit(MAX_INVITEES)
  end

  def self.basic(user, scope)
    BasicUserSerializer.new(user, scope: scope, root: false).as_json
  end

  # Core shows "Invited By" on every profile. This keeps that line in step with the setting,
  # and leaves it exactly as core has it while the plugin is switched off.
  module UserSerializerExtension
    def include_invited_by?
      super && (!SiteSetting.whodis_enabled || Whodis.visible_to?(scope))
    end
  end
end

after_initialize do
  visible = -> { Whodis.visible_to?(scope) }

  # User cards and profiles (UserSerializer inherits from the card serializer).
  add_to_serializer(:user_card, :whodis_invited_by, include_condition: visible) do
    inviter = Whodis.inviters_for([object.id])[object.id]
    Whodis.basic(inviter, scope) if inviter
  end

  add_to_serializer(:user_card, :whodis_invitees, include_condition: visible) do
    Whodis.invitees_of(object).map { |invitee| Whodis.basic(invitee, scope) }
  end

  reloadable_patch { UserSerializer.prepend(Whodis::UserSerializerExtension) }

  # Posts: look up the inviters of everyone in the topic once, not once per post.
  TopicView.on_preload do |topic_view|
    if SiteSetting.whodis_enabled && SiteSetting.whodis_show_on_posts &&
         Whodis.visible_to?(topic_view.guardian)
      topic_view.set_preloaded_post_data(
        :whodis,
        Whodis.inviters_for(topic_view.posts.pluck(:user_id)),
      )
    end
  end

  add_to_serializer(
    :post,
    :whodis_invited_by,
    include_condition: -> { SiteSetting.whodis_show_on_posts && Whodis.visible_to?(scope) },
  ) do
    inviters = topic_view&.preloaded_post_data(:whodis) || Whodis.inviters_for([object.user_id])
    inviters[object.user_id]&.username
  end
end
