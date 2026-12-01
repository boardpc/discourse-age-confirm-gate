# frozen_string_literal: true

module DiscourseAgeConfirmGate
  module TopicViewExtension
    def initialize(topic_or_topic_id, user = nil, options = {})
      super
      strip_posts_for_age_gate! if should_strip_age_gate_posts?
    end

    # Used by PostSerializerExtension to blank cooked/raw without mutating AR rows.
    def age_gate_redact_posts?
      !!@age_gate_redact_posts
    end

    private

    def should_strip_age_gate_posts?
      return false if @skip_post_loading
      Access.should_strip_posts?(@guardian, @topic)
    end

    # Keep an ActiveRecord relation for @posts. Replacing it with an Array breaks
    # TopicView#read_posts_set (@posts.pluck) and 500s the topic route for logged-in users.
    def strip_posts_for_age_gate!
      @age_gate_redact_posts = true
      first_post = age_gate_first_post

      if first_post
        scope = Post.where(id: first_post.id)
        scope = apply_default_scope(scope) if respond_to?(:apply_default_scope, true)
        @filtered_posts = scope
        @posts = scope
      else
        @filtered_posts = @topic.posts.none
        @posts = @filtered_posts
      end

      # Drop memoized stream data computed before stripping.
      @filtered_post_stream = nil
      @filtered_post_ids = nil
      @highest_post_number = nil
      @contains_gaps = false
      remove_instance_variable(:@read_posts_set) if instance_variable_defined?(:@read_posts_set)
    end

    def age_gate_first_post
      loaded = Array(@posts)
      loaded.find { |post| post.post_number == 1 } || loaded.min_by(&:post_number) ||
        @topic.ordered_posts.first
    end
  end
end
