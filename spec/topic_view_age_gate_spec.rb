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

  it "keeps a relation-backed first post so TopicView#read_posts_set can pluck" do
    view = TopicView.new(topic.id, user)

    expect(view.posts).to respond_to(:pluck)
    expect(view.posts.pluck(:post_number)).to eq([1])
    expect(view.filtered_post_ids).to eq([post.id])
    expect(view.age_gate_redact_posts?).to eq(true)
    # DB content stays intact; serializer blanks cooked/raw for the client.
    expect(view.posts.first.raw).to include("secret")
  end

  it "does not raise when building read state for a logged-in gated viewer" do
    view = TopicView.new(topic.id, user)
    expect { view.send(:read_posts_set) }.not_to raise_error
  end

  it "redacts cooked/raw through PostSerializer while gated" do
    view = TopicView.new(topic.id, user)
    serializer = PostSerializer.new(view.posts.first, scope: Guardian.new(user), root: false)
    serializer.topic_view = view

    expect(serializer.cooked).to eq("")
    expect(serializer.raw).to eq("")
  end

  it "does not strip posts for compliant users" do
    user.custom_fields[DiscourseAgeConfirmGate::USER_AGE_FIELD] = 18
    user.save_custom_fields

    view = TopicView.new(topic.id, user)

    expect(view.posts.length).to be >= 2
    expect(view.age_gate_redact_posts?).to eq(false)
    expect(view.posts.first.raw).to include("secret")
  end
end
