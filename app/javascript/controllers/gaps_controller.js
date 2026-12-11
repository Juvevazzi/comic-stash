import { Controller } from "@hotwired/stimulus";

// Find the gaps: Expand all / Collapse all for the series.
export default class extends Controller {
  static targets = ["group", "toggle", "apply"];

  connect() {
    this.toggleTargets.forEach((button) => (button.hidden = false));
    if (this.hasApplyTarget) this.applyTarget.classList.add("visually-hidden");
  }

  expandAll() {
    this.groupTargets.forEach((group) => (group.open = true));
  }

  collapseAll() {
    this.groupTargets.forEach((group) => (group.open = false));
  }
}
