# frozen_string_literal: true

RSpec.describe "Whodis" do
  fab!(:inviter, :user)
  fab!(:member, :user)
  fab!(:post) { Fabricate(:post, user: member) }

  before do
    SiteSetting.whodis_enabled = true
    SiteSetting.hide_new_user_profiles = false
    Fabricate(
      :invited_user,
      invite: Fabricate(:invite, invited_by: inviter),
      user: member,
      redeemed_at: member.created_at,
    )
    sign_in(member)
  end

  it "shows the inviter next to a post's author and on the author's card" do
    visit "/t/#{post.topic.slug}/#{post.topic_id}"

    expect(page).to have_css(
      ".whodis-post-inviter a[data-user-card='#{inviter.username}']",
      text: "@#{inviter.username}",
    )

    find(".topic-post .names a[data-user-card='#{member.username}']", match: :first).click
    expect(page).to have_css(".user-card .whodis-card-inviter", text: inviter.username)
  end

  it "lists who a member has invited on their profile" do
    visit "/u/#{inviter.username}/summary"

    expect(page).to have_css(".whodis-invitees dd a", text: member.username)
  end
end
