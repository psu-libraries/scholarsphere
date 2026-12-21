import { Controller } from 'stimulus'

export default class extends Controller {
  static targets = ['input', 'results', 'message', 'status', 'selectedList', 'chipTemplate']

  connect () {
    this.debounceTimer = null
    this.abortController = null
    this.activeIndex = -1
  }

  disconnect () {
    this.cancelPending()
  }

  search () {
    this.cancelPending()

    const query = this.inputTarget.value.trim()
    const minLength = parseInt(this.data.get('min-length'), 10) || 3

    if (query.length < minLength) {
      this.hideResults()
      return
    }

    this.debounceTimer = setTimeout(() => {
      this.fetchResults(query)
    }, 250)
  }

  async fetchResults (query) {
    const url = `${this.data.get('url')}?q=${encodeURIComponent(query)}`
    this.abortController = new AbortController()

    try {
      const response = await fetch(url, {
        headers: { Accept: 'application/json' },
        signal: this.abortController.signal
      })

      if (!response.ok) {
        this.renderMessage(this.errorMessage, 'funder-autocomplete__message--error')
        return
      }

      const funders = await response.json()
      this.renderFunders(funders)
    } catch (error) {
      if (error.name === 'AbortError') return

      this.renderMessage(this.errorMessage, 'funder-autocomplete__message--error')
    }
  }

  renderFunders (funders) {
    this.resultsTarget.innerHTML = ''
    this.activeIndex = -1
    this.inputTarget.removeAttribute('aria-activedescendant')
    this.hideMessage()

    if (!Array.isArray(funders) || funders.length === 0) {
      this.renderMessage(this.emptyMessage, 'funder-autocomplete__message--empty')
      return
    }

    funders.forEach((funder, index) => {
      const item = document.createElement('li')
      item.id = `${this.inputTarget.id}_option_${index}`
      item.setAttribute('role', 'option')
      item.setAttribute('aria-selected', 'false')
      item.className = 'funder-autocomplete__option'
      item.dataset.rorId = funder.ror_id
      item.dataset.name = funder.name
      item.textContent = funder.name
      this.resultsTarget.appendChild(item)
    })

    this.showResults()
    this.announce(`${funders.length} ${funders.length === 1 ? 'funder' : 'funders'} available. Use arrow keys to navigate.`)
  }

  renderMessage (message, modifierClass) {
    this.hideResults()
    this.messageTarget.className = `funder-autocomplete__message ${modifierClass}`
    this.messageTarget.textContent = message
    this.announce(message)
  }

  hideMessage () {
    if (!this.hasMessageTarget) return

    this.messageTarget.className = 'funder-autocomplete__message d-none'
    this.messageTarget.textContent = ''
  }

  select (event) {
    const option = event.target.closest('[role="option"]')
    if (!option) return

    event.preventDefault()
    this.selectOption(option)
  }

  selectOption (optionElement) {
    if (!optionElement) return

    const { rorId, name } = optionElement.dataset
    this.addFunder(rorId, name)
    this.inputTarget.value = ''
    this.hideResults()
    this.hideMessage()
  }

  addFunder (rorId, name) {
    const existing = Array.from(this.selectedListTarget.querySelectorAll('[data-ror-id]'))
      .some((item) => item.dataset.rorId.toLowerCase() === rorId.toLowerCase())
    if (existing) return

    const fragment = this.chipTemplateTarget.content.cloneNode(true)
    const item = fragment.querySelector('.funder-autocomplete__selected-item')
    item.dataset.rorId = rorId
    item.querySelector('[data-funder-label]').textContent = name
    item.querySelector('.funder-autocomplete__remove').setAttribute('aria-label', `Remove ${name}`)
    item.querySelector('input[name="work_version[funders][][ror_id]"]').value = rorId
    item.querySelector('input[name="work_version[funders][][name]"]').value = name
    this.selectedListTarget.appendChild(fragment)
    this.announce(`Added ${name}`)
  }

  remove (event) {
    const button = event.target.closest('.funder-autocomplete__remove')
    if (!button) return

    const item = button.closest('.funder-autocomplete__selected-item')
    if (!item) return

    const name = item.querySelector('[data-funder-label]')?.textContent
    const nextFocusTarget =
      item.nextElementSibling?.querySelector('.funder-autocomplete__remove') ||
      item.previousElementSibling?.querySelector('.funder-autocomplete__remove') ||
      this.inputTarget

    item.remove()
    nextFocusTarget.focus()
    if (name) this.announce(`Removed ${name}`)
  }

  handleKeydown (event) {
    const options = this.optionElements
    if (options.length === 0) return

    if (event.key === 'ArrowDown') {
      event.preventDefault()
      this.setActiveIndex((this.activeIndex + 1) % options.length)
    } else if (event.key === 'ArrowUp') {
      event.preventDefault()
      const nextIndex = this.activeIndex <= 0 ? options.length - 1 : this.activeIndex - 1
      this.setActiveIndex(nextIndex)
    } else if (event.key === 'Enter' && this.activeIndex >= 0) {
      event.preventDefault()
      this.selectOption(options[this.activeIndex])
    } else if (event.key === 'Escape') {
      this.hideResults()
    }
  }

  setActiveIndex (index) {
    const options = this.optionElements
    options.forEach((option, i) => {
      const isActive = i === index
      option.classList.toggle('funder-autocomplete__option--active', isActive)
      option.setAttribute('aria-selected', isActive ? 'true' : 'false')
    })
    this.activeIndex = index

    if (options[index]) {
      this.inputTarget.setAttribute('aria-activedescendant', options[index].id)
      options[index].scrollIntoView?.({ block: 'nearest' })
    } else {
      this.inputTarget.removeAttribute('aria-activedescendant')
    }
  }

  showResults () {
    this.resultsTarget.classList.remove('d-none')
    this.inputTarget.setAttribute('aria-expanded', 'true')
  }

  hideResults () {
    this.resultsTarget.classList.add('d-none')
    this.resultsTarget.innerHTML = ''
    this.activeIndex = -1
    this.inputTarget.setAttribute('aria-expanded', 'false')
    this.inputTarget.removeAttribute('aria-activedescendant')
    this.hideMessage()
  }

  announce (text) {
    if (!this.hasStatusTarget) return

    this.statusTarget.textContent = ''
    this.statusTarget.textContent = text
  }

  cancelPending () {
    if (this.debounceTimer) {
      clearTimeout(this.debounceTimer)
      this.debounceTimer = null
    }
    if (this.abortController) {
      this.abortController.abort()
      this.abortController = null
    }
  }

  get optionElements () {
    return Array.from(this.resultsTarget.querySelectorAll('[role="option"]'))
  }

  get emptyMessage () {
    return this.data.get('empty-message') || 'No matching funders found'
  }

  get errorMessage () {
    return this.data.get('error-message') || 'Unable to search funders at this time.'
  }
}
