# frozen_string_literal: true

module DiscourseAgeConfirmGate
  module UserUpdaterExtension
    def update(attributes = {})
      clear_age = age_gate_clear_requested?(attributes)
      normalize_age_gate_user_field!(attributes)
      guard_age_gate_user_field!(attributes)

      # Guard may strip non-staff self-updates when staff verification is required.
      staff_actor = guardian&.is_staff?
      clear_allowed = !Access.staff_verification_required? || staff_actor
      should_clear = clear_age && clear_allowed

      result = super

      if should_clear
        user.custom_fields.delete(USER_AGE_FIELD)
        user.save_custom_fields
      end

      result
    end

    private

    def age_gate_clear_requested?(attributes)
      custom_fields = attributes[:custom_fields] || attributes["custom_fields"]
      return false if custom_fields.blank?

      key =
        if custom_fields.key?(USER_AGE_FIELD)
          USER_AGE_FIELD
        elsif custom_fields.key?(USER_AGE_FIELD.to_sym)
          USER_AGE_FIELD.to_sym
        end
      return false unless key

      value = custom_fields[key]
      value.nil? || value == "" || value == "null"
    end

    def normalize_age_gate_user_field!(attributes)
      custom_fields = attributes[:custom_fields] || attributes["custom_fields"]
      return if custom_fields.blank?

      key =
        if custom_fields.key?(USER_AGE_FIELD)
          USER_AGE_FIELD
        elsif custom_fields.key?(USER_AGE_FIELD.to_sym)
          USER_AGE_FIELD.to_sym
        end
      return unless key

      value = custom_fields[key]
      if value.nil? || value == "" || value == "null"
        custom_fields[key] = nil
      else
        custom_fields[key] = value.to_i
      end
    end

    def guard_age_gate_user_field!(attributes)
      return unless Access.staff_verification_required?
      return if guardian&.is_staff? || @guardian&.is_staff?

      custom_fields = attributes[:custom_fields] || attributes["custom_fields"]
      return if custom_fields.blank?

      custom_fields.delete(USER_AGE_FIELD)
      custom_fields.delete(USER_AGE_FIELD.to_sym)
    end
  end
end
