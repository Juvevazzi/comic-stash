import { Controller } from "@hotwired/stimulus";

// Re-runs a filter form as soon as one of its fields changes, so there is no "Apply" button to press.
export default class extends Controller {
  submit(event) {
    event.target.form?.requestSubmit();
  }
}
