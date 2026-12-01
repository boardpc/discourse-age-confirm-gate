# frozen_string_literal: true

module DiscourseAgeConfirmGate
  module PostRevisorExtension
    def revise!(editor, fields, opts = {})
      guard_age_gate_nsfw_field!(editor, fields)
      super
    end

    private

    def guard_age_gate_nsfw_field!(editor, fields)
      return unless fields.is_a?(Hash)
      return if editor&.staff?

      new_value = nsfw_value_from_fields(fields)
      return if new_value.nil?
      return if new_value == @topic.age_gate_nsfw

      raise Discourse::InvalidAccess.new("age_gate_nsfw is locked after create for non-staff")
    end

    def nsfw_value_from_fields(fields)
      if fields.key?(NSFW_FIELD) || fields.key?(NSFW_FIELD.to_sym)
        key = fields.key?(NSFW_FIELD) ? NSFW_FIELD : NSFW_FIELD.to_sym
        return ActiveModel::Type::Boolean.new.cast(fields[key])
      end

      custom_fields = fields[:custom_fields] || fields["custom_fields"]
      return nil if custom_fields.blank?
      return nil unless custom_fields.key?(NSFW_FIELD) || custom_fields.key?(NSFW_FIELD.to_sym)

      key = custom_fields.key?(NSFW_FIELD) ? NSFW_FIELD : NSFW_FIELD.to_sym
      ActiveModel::Type::Boolean.new.cast(custom_fields[key])
    end
  end
end
