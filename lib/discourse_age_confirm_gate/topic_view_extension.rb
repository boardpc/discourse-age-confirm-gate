# frozen_string_literal: true

module DiscourseAgeConfirmGate
  module TopicViewExtension
    def initialize(topic_or_topic_id, user = nil, options = {})
      super
      strip_posts_for_age_gate! if should_strip_age_gate_posts?
    end

    private

    def should_strip_age_gate_posts?
      return false if @skip_post_loading
      Access.should_strip_posts?(@guardian, @topic)
    end

    # Keep a single redacted OP so Ember topic.fromParams can resolve closestPost.
    # Empty @posts crashes older Discourse (closestPost.post_number on undefined).
    def strip_posts_for_age_gate!
      first_post = age_gate_first_post
      if first_post
        redact_age_gate_post!(first_post)
        @posts = [first_post]
        @filtered_posts = Post.where(id: first_post.id)
      else
        @posts = []
        @filtered_posts = @topic.posts.none
      end

      # Drop memoized stream data computed before stripping.
      @filtered_post_stream = nil
      @filtered_post_ids = nil
      @highest_post_number = nil
      @contains_gaps = false
    end

    def age_gate_first_post
      loaded = Array(@posts)
      loaded.find { |post| post.post_number == 1 } || loaded.min_by(&:post_number) ||
        @topic.ordered_posts.first
    end

    def redact_age_gate_post!(post)
      # Request-scoped in-memory only — never save these blanks.
      post.cooked = ""
      post.raw = ""
    end
  end
end
