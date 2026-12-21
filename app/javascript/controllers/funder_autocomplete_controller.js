import { Controller } from 'stimulus'

export default class extends Controller {
  static targets = ['input', 'results', 'selectedList']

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

    if (!Array.isArray(funders) || funders.length === 0) {
      this.renderMessage(this.emptyMessage, 'funder-autocomplete__message--empty')
      return
    }

    funders.forEach((funder, index) => {
      const item = document.createElement('li')
      item.setAttribute('role', 'option')
      item.setAttribute('aria-selected', 'false')
      item.className = 'funder-autocomplete__option'
      item.dataset.rorId = funder.ror_id
      item.dataset.name = funder.name
      item.dataset.index = index
      item.textContent = funder.name
      this.resultsTarget.appendChild(item)
    })

    this.showResults()
  }

  renderMessage (message, modifierClass) {
    this.resultsTarget.innerHTML = ''
    this.activeIndex = -1

    const item = document.createElement('li')
    item.className = `funder-autocomplete__message ${modifierClass}`
    item.setAttribute('role', 'status')
    item.textContent = message
    this.resultsTarget.appendChild(item)

    this.showResults()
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
  }

  addFunder (rorId, name) {
    const existing = Array.from(this.selectedListTarget.querySelectorAll('[data-ror-id]'))
      .some((item) => item.dataset.rorId.toLowerCase() === rorId.toLowerCase())
    if (existing) return

    const item = document.createElement('li')
    item.className = 'funder-autocomplete__selected-item'
    item.dataset.rorId = rorId

    const label = document.createElement('span')
    label.textContent = name

    const removeButton = document.createElement('button')
    removeButton.type = 'button'
    removeButton.className = 'funder-autocomplete__remove'
    removeButton.setAttribute('aria-label', `Remove ${name}`)
    removeButton.textContent = '\u00D7'

    const rorIdInput = document.createElement('input')
    rorIdInput.type = 'hidden'
    rorIdInput.name = 'work_version[funders][][ror_id]'
    rorIdInput.value = rorId

    const nameInput = document.createElement('input')
    nameInput.type = 'hidden'
    nameInput.name = 'work_version[funders][][name]'
    nameInput.value = name

    item.appendChild(label)
    item.appendChild(removeButton)
    item.appendChild(rorIdInput)
    item.appendChild(nameInput)
    this.selectedListTarget.appendChild(item)
  }

  remove (event) {
    const button = event.target.closest('.funder-autocomplete__remove')
    if (!button) return

    const item = button.closest('.funder-autocomplete__selected-item')
    if (item) item.remove()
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
