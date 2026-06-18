import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["button"]

  show() {
    if (this.hasButtonTarget) {
      this.buttonTarget.disabled = true
      this.buttonTarget.value = "Uploading..."
    }
  }
}
