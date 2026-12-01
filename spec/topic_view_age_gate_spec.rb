# frozen_string_literal: true

RSpec.describe DiscourseAgeConfirmGate::TopicViewExtension do
  fab!(:user)
  fab!(:category)
  fab!(:topic) { Fabricate(:topic, category: category) }
  fab!(:post) { Fabricate(:post, topic: topic, user: topic.user, raw: "secret NSFW body") }
  fab!(:reply) { Fabricate(:post, topic: topic, user: topic.user, raw: "secret reply") }

  before do
    SiteSetting.age_confirm_gate_enabled = true
    SiteSetting.age_confirm_gate_topic_visibility = "show_with_banner"
    SiteSetting.age_confirm_gate_block_guests = true
    SiteSetting.age_confirm_gate_guests_see_titles = true
    topic.custom_fields[DiscourseAgeConfirmGate::NSFW_FIELD] = true
    topic.save_custom_fields
  end

  it "keeps a redacted first post so the client has a closestPost" do
    view = TopicView.new(topic.id, user)

    expect(view.posts.length).to eq(1)
    expect(view.posts.first.post_number).to eq(1)
    expect(view.posts.first.cooked).to eq("")
    expect(view.posts.first.raw).to eq("")
    expect(view.filtered_post_ids).to eq([post.id])
  end

  it "does not strip posts for compliant users" do
    user.custom_fields[DiscourseAgeConfirmGate::USER_AGE_FIELD] = 18
    user.save_custom_fields

    view = TopicView.new(topic.id, user)

    expect(view.posts.length).to be >= 2
    expect(view.posts.first.raw).to include("secret")
  end
end
