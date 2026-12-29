import {bind} from './dom.js'

export class SmartIban extends HTMLElement {
  connectedCallback() {
    this.input ??= document.createElement('input')
    this.input.name = this.getAttribute('name') || 'iban'
    this.input.defaultValue = this.getAttribute('value') || ''
    this.input.setAttribute('aria-label', this.getAttribute('aria-label') || 'IBAN')
    this.append(this.input)
    this.stop = bind(this.input, detail => {
      this.compact = detail.value
      this.dispatchEvent(new CustomEvent('ibanchange',{detail,bubbles:true}))
    })
  }
  disconnectedCallback() { this.stop?.() }
  get value() { return this.compact ?? '' }
}
if (!customElements.get('smart-iban')) customElements.define('smart-iban',SmartIban)
