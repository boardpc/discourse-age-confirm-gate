import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { i18n } from "discourse-i18n";

const NSFW_FIELD = "age_gate_nsfw";

function readNsfwFlag(object) {
  if (!object) {
    return false;
  }
  return !!(object.age_gate_nsfw ?? object.custom_fields?.[NSFW_FIELD]);
}

export default class AgeGateNsfwComposer extends Component {
  static shouldRender(_args, context) {
    return context.siteSettings.age_confirm_gate_enabled;
  }

  @service siteSettings;
  @service currentUser;

  @tracked checked = false;

  constructor() {
    super(...arguments);
    this.checked = this.hydrateComposerFromTopic();
  }

  get minAge() {
    return this.siteSettings.age_confirm_gate_min_age;
  }

  get isEditing() {
    return !!this.args.outletArgs?.model?.topic;
  }

  get canEdit() {
    if (!this.isEditing) {
      return true;
    }
    return !!this.currentUser?.staff;
  }

  get categoryAlreadyNsfw() {
    const category = this.args.outletArgs?.model?.category;
    return readNsfwFlag(category);
  }

  hydrateComposerFromTopic() {
    const model = this.args.outletArgs?.model;
    if (!model) {
      return false;
    }

    const topic = model.topic;
    let value = readNsfwFlag(model);

    // When editing the first post, copy the persisted topic flag onto the composer
    // so the checkbox and serializeToTopic both see the DB value.
    if (topic) {
      value = readNsfwFlag(topic);
      this.writeComposerValue(model, value);
    }

    return value;
  }

  writeComposerValue(model, value) {
    model.set?.(NSFW_FIELD, value);
    model.age_gate_nsfw = value;
  }

  @action
  onToggle(event) {
    const value = event.target.checked;
    this.checked = value;
    const model = this.args.outletArgs?.model;
    if (!model) {
      return;
    }
    this.writeComposerValue(model, value);
  }

  <template>
    {{#if this.canEdit}}
      <div class="age-confirm-gate-composer-nsfw">
        <label class="checkbox-label">
          <input
            type="checkbox"
            checked={{this.checked}}
            {{on "change" this.onToggle}}
          />
          {{i18n "age_confirm_gate.composer.nsfw_label" minAge=this.minAge}}
        </label>
        {{#if this.categoryAlreadyNsfw}}
          <p class="age-confirm-gate-composer-nsfw__note">
            {{i18n "age_confirm_gate.composer.category_already_nsfw"}}
          </p>
        {{/if}}
      </div>
    {{/if}}
  </template>
}
