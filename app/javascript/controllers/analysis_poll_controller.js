import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["processing", "results"]
  static values = {
    statusUrl: String,
    inProgress: Boolean,
    interval: { type: Number, default: 3000 }
  }

  connect() {
    if (this.inProgressValue) {
      this.startPolling()
    }
  }

  disconnect() {
    this.stopPolling()
  }

  startPolling() {
    this.pollTimer = setInterval(() => this.checkStatus(), this.intervalValue)
  }

  stopPolling() {
    if (this.pollTimer) {
      clearInterval(this.pollTimer)
      this.pollTimer = null
    }
  }

  async checkStatus() {
    try {
      const response = await fetch(this.statusUrlValue, {
        headers: { Accept: "application/json" }
      })

      if (!response.ok) return

      const data = await response.json()

      if (data.status === "completed" || data.status === "failed") {
        this.stopPolling()
        window.Turbo.visit(window.location.href)
      }
    } catch (error) {
      // Keep polling if the request fails temporarily
    }
  }
}
