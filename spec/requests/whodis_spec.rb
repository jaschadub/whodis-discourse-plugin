# frozen_string_literal: true

RSpec.describe "Whodis" do
  fab!(:inviter, :user)
  fab!(:member, :user)
  fab!(:admin)
  fab!(:post) { Fabricate(:post, user: member) }
  fab!(:invite) { Fabricate(:invite, invited_by: inviter) }

  before do
    SiteSetting.whodis_enabled = true
    # Discourse hides the profiles of new members who have not posted yet. Switch that off
    # so these users' cards are served in full; one example below turns it back on.
    SiteSetting.hide_new_user_profiles = false
    Fabricate(:invited_user, invite: invite, user: member, redeemed_at: member.created_at)
  end

  def card(user)
    get "/u/#{user.username}/card.json"
    response.parsed_body["user"]
  end

  def profile(user)
    get "/u/#{user.username}.json"
    response.parsed_body["user"]
  end

  def first_post
    get "/t/#{post.topic_id}.json"
    response.parsed_body["post_stream"]["posts"].first
  end

  it "shows a member who invited them and who they have invited" do
    sign_in(member)

    expect(card(member)["whodis_invited_by"]["username"]).to eq(inviter.username)
    expect(card(member)["whodis_invitees"]).to eq([])
    expect(card(inviter)["whodis_invited_by"]).to be_nil
    expect(card(inviter)["whodis_invitees"].map { |u| u["username"] }).to eq([member.username])
    expect(profile(inviter)["whodis_invitees"].map { |u| u["username"] }).to eq([member.username])
  end

  it "adds nothing to a profile that Discourse itself hides" do
    SiteSetting.hide_new_user_profiles = true
    sign_in(member)

    expect(card(inviter)).not_to have_key("whodis_invitees")
    expect(card(inviter)).not_to have_key("whodis_invited_by")
  end

  it "adds the inviter to posts, and stops when whodis_show_on_posts is off" do
    sign_in(member)
    expect(first_post["whodis_invited_by"]).to eq(inviter.username)

    SiteSetting.whodis_show_on_posts = false
    expect(first_post).not_to have_key("whodis_invited_by")
  end

  it "ignores an invite accepted by someone who was already a member" do
    old_timer = Fabricate(:user, created_at: 1.year.ago)
    later_invite = Fabricate(:invite, invited_by: inviter, email: "later@example.com")
    Fabricate(:invited_user, invite: later_invite, user: old_timer, redeemed_at: Time.zone.now)

    expect(Whodis.inviters_for([old_timer.id])).to eq({})
    expect(Whodis.invitees_of(inviter)).to contain_exactly(member)
  end

  it "still counts an invite that was deleted after it was used" do
    invite.trash!(admin)

    expect(Whodis.inviters_for([member.id])).to eq(member.id => inviter)
    expect(Whodis.invitees_of(inviter)).to contain_exactly(member)
  end

  it "is hidden from visitors who are not logged in unless set to everyone" do
    expect(card(member)).not_to have_key("whodis_invited_by")
    expect(profile(member)).not_to have_key("invited_by")

    SiteSetting.whodis_visible_to = "everyone"
    expect(card(member)["whodis_invited_by"]["username"]).to eq(inviter.username)
    expect(profile(member)["invited_by"]["username"]).to eq(inviter.username)
  end

  context "when visible to staff only" do
    before { SiteSetting.whodis_visible_to = "staff" }

    it "hides everything from members, including core's Invited By" do
      sign_in(member)

      expect(card(member)).not_to have_key("whodis_invited_by")
      expect(card(inviter)).not_to have_key("whodis_invitees")
      expect(profile(member)).not_to have_key("invited_by")
      expect(first_post).not_to have_key("whodis_invited_by")
    end

    it "shows everything to staff" do
      sign_in(admin)

      expect(card(member)["whodis_invited_by"]["username"]).to eq(inviter.username)
      expect(profile(member)["invited_by"]["username"]).to eq(inviter.username)
      expect(first_post["whodis_invited_by"]).to eq(inviter.username)
    end
  end

  it "leaves core's Invited By alone while the plugin is switched off" do
    SiteSetting.whodis_enabled = false
    SiteSetting.whodis_visible_to = "staff"
    sign_in(member)

    expect(profile(member)["invited_by"]["username"]).to eq(inviter.username)
    expect(profile(member)).not_to have_key("whodis_invitees")
    expect(first_post).not_to have_key("whodis_invited_by")
  end
end
