import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  connect() {
    this.timer = window.setInterval(() => {
      const inspecting = this.element.contains(document.activeElement) || this.element.querySelector("details[open]")
      if (!inspecting && !document.hidden && !this.element.hasAttribute("busy")) this.element.reload()
    }, 5000)
  }

  disconnect() {
    window.clearInterval(this.timer)
  }
}
