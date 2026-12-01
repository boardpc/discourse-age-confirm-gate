# frozen_string_literal: true

RSpec.describe DiscourseAgeConfirmGate do
  fab!(:user)
  fab!(:admin)
  fab!(:category)
  fab!(:topic) { Fabricate(:topic, category: category, user: user) }
  fab!(:post) { Fabricate(:post, topic: topic, user: user) }

  before { SiteSetting.age_confirm_gate_enabled = true }

  describe "age_gate_nsfw persistence on topic_created" do
    it "persists age_gate_nsfw from create opts into topic custom fields" do
      created = Fabricate(:topic, category: category, user: user)

      DiscourseEvent.trigger(:topic_created, created, { age_gate_nsfw: true }, user)

      created.reload
      expect(created.custom_fields[DiscourseAgeConfirmGate::NSFW_FIELD]).to eq(true)
      expect(created.age_gate_nsfw).to eq(true)
    end

    it "persists false when explicitly sent" do
      created = Fabricate(:topic, category: category, user: user)
      created.age_gate_nsfw = true
      created.save_custom_fields

      DiscourseEvent.trigger(:topic_created, created, { age_gate_nsfw: false }, user)

      created.reload
      expect(created.age_gate_nsfw).to eq(false)
    end

    it "does not change the field when opts omit age_gate_nsfw" do
      created = Fabricate(:topic, category: category, user: user)
      created.age_gate_nsfw = true
      created.save_custom_fields

      DiscourseEvent.trigger(:topic_created, created, { title: "x" }, user)

      created.reload
      expect(created.age_gate_nsfw).to eq(true)
    end
  end

  describe "age_gate_nsfw persistence via PostRevisor" do
    it "allows staff to set age_gate_nsfw on revise" do
      expect(topic.age_gate_nsfw).to eq(false)

      PostRevisor.new(post, topic).revise!(admin, { age_gate_nsfw: true })

      expect(topic.reload.age_gate_nsfw).to eq(true)
      expect(topic.custom_fields[DiscourseAgeConfirmGate::NSFW_FIELD]).to eq(true)
    end

    it "allows staff to clear age_gate_nsfw on revise" do
      topic.age_gate_nsfw = true
      topic.save_custom_fields

      PostRevisor.new(post, topic).revise!(admin, { age_gate_nsfw: false })

      expect(topic.reload.age_gate_nsfw).to eq(false)
    end

    it "rejects non-staff changes after create" do
      expect { PostRevisor.new(post, topic).revise!(user, { age_gate_nsfw: true }) }.to raise_error(
        Discourse::InvalidAccess,
      )

      expect(topic.reload.age_gate_nsfw).to eq(false)
    end

    it "allows non-staff revise when the value is unchanged" do
      expect {
        PostRevisor.new(post, topic).revise!(
          user,
          { age_gate_nsfw: false, raw: "#{post.raw} edited" },
        )
      }.not_to raise_error
    end
  end
end
