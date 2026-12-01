import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { ajax } from "discourse/lib/ajax";
import { popupAjaxError } from "discourse/lib/ajax-error";
import { i18n } from "discourse-i18n";

const USER_AGE_FIELD = "age_gate_confirmed_min_age";

function readAgeFromModel(model) {
  if (!model) {
    return "";
  }
  const value = model[USER_AGE_FIELD] ?? model.custom_fields?.[USER_AGE_FIELD];
  if (value === null || value === undefined || value === "") {
    return "";
  }
  return String(value);
}

export default class AgeGateStaffStatus extends Component {
  static shouldRender(_args, context) {
    return (
      context.siteSettings.age_confirm_gate_enabled &&
      !!context.currentUser?.staff
    );
  }

  @service siteSettings;

  @tracked saving = false;
  @tracked draftAge = null;

  get minAge() {
    return this.siteSettings.age_confirm_gate_min_age;
  }

  get model() {
    return this.args.outletArgs?.model;
  }

  get confirmedAge() {
    if (this.draftAge !== null) {
      return this.draftAge;
    }
    return readAgeFromModel(this.model);
  }

  @action
  async setToSiteMin() {
    await this.#save(Number(this.minAge));
  }

  @action
  async clearConfirmation() {
    await this.#save(null);
  }

  @action
  onInput(event) {
    this.draftAge = event.target.value;
  }

  @action
  async saveInput() {
    const raw = this.confirmedAge;
    if (raw === "" || raw === null || raw === undefined) {
      await this.#save(null);
      return;
    }
    await this.#save(Number(raw));
  }

  async #save(value) {
    const model = this.model;
    const username = model?.username || model?.get?.("username");
    if (!username) {
      return;
    }
    this.saving = true;
    try {
      // Form-encoded PUT omits null; send "" so UserUpdater can clear the field.
      const payloadValue = value === null || value === undefined ? "" : value;
      await ajax(`/u/${username}.json`, {
        type: "PUT",
        data: {
          custom_fields: {
            [USER_AGE_FIELD]: payloadValue,
          },
        },
      });

      const stored = value === null || value === undefined ? null : value;
      if (typeof model.set === "function") {
        model.set(USER_AGE_FIELD, stored);
        model.set("custom_fields", {
          ...(model.custom_fields || {}),
          [USER_AGE_FIELD]: stored,
        });
      } else {
        model[USER_AGE_FIELD] = stored;
        model.custom_fields = {
          ...(model.custom_fields || {}),
          [USER_AGE_FIELD]: stored,
        };
      }
      this.draftAge = null;
    } catch (error) {
      popupAjaxError(error);
    } finally {
      this.saving = false;
    }
  }

  <template>
    <div class="age-confirm-gate-admin-user">
      <label>
        {{i18n "age_confirm_gate.admin_user.confirmed_min_age"}}
        <input
          type="number"
          min="0"
          value={{this.confirmedAge}}
          disabled={{this.saving}}
          {{on "input" this.onInput}}
          {{on "change" this.saveInput}}
        />
      </label>
      <button
        type="button"
        class="btn btn-default"
        disabled={{this.saving}}
        {{on "click" this.setToSiteMin}}
      >
        {{i18n
          "age_confirm_gate.admin_user.set_to_site_min"
          minAge=this.minAge
        }}
      </button>
      <button
        type="button"
        class="btn btn-danger"
        disabled={{this.saving}}
        {{on "click" this.clearConfirmation}}
      >
        {{i18n "age_confirm_gate.admin_user.clear"}}
      </button>
    </div>
  </template>
}
