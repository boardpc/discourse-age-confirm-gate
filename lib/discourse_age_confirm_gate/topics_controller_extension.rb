# frozen_string_literal: true

module DiscourseAgeConfirmGate
  module TopicsControllerExtension
    def update
      guard_age_gate_nsfw_update!
      super
    end

    private

    def guard_age_gate_nsfw_update!
      return if guardian.is_staff?

      new_value = nsfw_value_from_params
      return if new_value.nil?

      topic = Topic.find_by(id: params[:topic_id] || params[:id])
      return if topic.blank?
      return if new_value == topic.age_gate_nsfw

      raise Discourse::InvalidAccess.new("age_gate_nsfw is locked after create for non-staff")
    end

    def nsfw_value_from_params
      if params.key?(:age_gate_nsfw) || params.key?(NSFW_FIELD)
        raw = params.key?(:age_gate_nsfw) ? params[:age_gate_nsfw] : params[NSFW_FIELD]
        return ActiveModel::Type::Boolean.new.cast(raw)
      end

      topic_hash = params[:topic]
      if topic_hash.present? && (topic_hash.key?(:age_gate_nsfw) || topic_hash.key?(NSFW_FIELD))
        raw =
          (
            if topic_hash.key?(:age_gate_nsfw)
              topic_hash[:age_gate_nsfw]
            else
              topic_hash[NSFW_FIELD]
            end
          )
        return ActiveModel::Type::Boolean.new.cast(raw)
      end

      custom_fields = params[:custom_fields].presence || params.dig(:topic, :custom_fields).presence
      return nil if custom_fields.blank?
      return nil unless custom_fields.key?(NSFW_FIELD) || custom_fields.key?(NSFW_FIELD.to_sym)

      key = custom_fields.key?(NSFW_FIELD) ? NSFW_FIELD : NSFW_FIELD.to_sym
      ActiveModel::Type::Boolean.new.cast(custom_fields[key])
    end
  end
end
