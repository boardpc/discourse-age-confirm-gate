# frozen_string_literal: true

module DiscourseAgeConfirmGate
  module PostSerializerExtension
    def cooked
      return "" if redact_for_age_gate?
      super
    end

    def raw
      return "" if redact_for_age_gate?
      super
    end

    def excerpt
      return "" if redact_for_age_gate?
      super
    end

    private

    def redact_for_age_gate?
      topic_view = @topic_view
      topic_view.respond_to?(:age_gate_redact_posts?) && topic_view.age_gate_redact_posts?
    end
  end
end
