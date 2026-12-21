import { Application } from 'stimulus'
import FunderAutocompleteController from 'funder_autocomplete_controller'

describe('FunderAutocompleteController', () => {
  let application

  const connectController = async () => {
    application = new Application()
    application.register('funder-autocomplete', FunderAutocompleteController)
    await application.start()
  }

  beforeEach(() => {
    jest.useFakeTimers()

    document.body.innerHTML = `
      <div
        data-controller="funder-autocomplete"
        data-funder-autocomplete-url="/dashboard/funder_search"
        data-funder-autocomplete-min-length="3"
        data-funder-autocomplete-empty-message="No matching funders found"
        data-funder-autocomplete-error-message="Unable to search funders"
      >
        <input
          type="text"
          id="work_version_funder"
          aria-expanded="false"
          data-target="funder-autocomplete.input"
          data-action="input->funder-autocomplete#search keydown->funder-autocomplete#handleKeydown blur->funder-autocomplete#hideResults"
        >
        <ul id="work_version_funder_results" class="d-none" role="listbox" data-target="funder-autocomplete.results" data-action="mousedown->funder-autocomplete#select"></ul>
        <div id="work_version_funder_message" class="funder-autocomplete__message d-none" data-target="funder-autocomplete.message"></div>
        <div id="work_version_funder_status" class="visually-hidden" role="status" aria-live="polite" aria-atomic="true" data-target="funder-autocomplete.status"></div>
        <ul id="work_version_funder_selected" data-target="funder-autocomplete.selectedList" data-action="click->funder-autocomplete#remove"></ul>
        <template data-target="funder-autocomplete.chipTemplate">
          <li class="funder-autocomplete__selected-item" data-ror-id="">
            <span data-funder-label></span>
            <button type="button" class="funder-autocomplete__remove" aria-label="">&times;</button>
            <input type="hidden" name="work_version[funders][][ror_id]" value="">
            <input type="hidden" name="work_version[funders][][name]" value="">
          </li>
        </template>
      </div>
    `

    globalThis.fetch = jest.fn()
  })

  afterEach(() => {
    if (application) application.stop()
    jest.useRealTimers()
    jest.restoreAllMocks()
  })

  test('does not query endpoint when fewer than 3 characters are typed', async () => {
    await connectController()

    const input = document.getElementById('work_version_funder')
    input.value = 'Pe'
    input.dispatchEvent(new Event('input'))

    jest.advanceTimersByTime(300)
    expect(globalThis.fetch).not.toHaveBeenCalled()
  })

  test('queries endpoint after 3 characters and populates dropdown options', async () => {
    globalThis.fetch.mockResolvedValue({
      ok: true,
      json: () => Promise.resolve([
        { ror_id: '04p491231', name: 'Pennsylvania State University' },
        { ror_id: '021nxhr62', name: 'National Science Foundation' }
      ])
    })

    await connectController()

    const input = document.getElementById('work_version_funder')
    input.value = 'Pen'
    input.dispatchEvent(new Event('input'))

    jest.advanceTimersByTime(250)
    await Promise.resolve()
    await Promise.resolve()

    expect(globalThis.fetch).toHaveBeenCalledWith(
      '/dashboard/funder_search?q=Pen',
      expect.objectContaining({ headers: { Accept: 'application/json' } })
    )

    const options = document.querySelectorAll('[role="option"]')
    expect(options).toHaveLength(2)
    expect(options[0].textContent).toBe('Pennsylvania State University')
    expect(options[0].dataset.rorId).toBe('04p491231')
  })

  test('adds selected funders with hidden inputs, deduplicates, and clears the search input', async () => {
    globalThis.fetch.mockResolvedValue({
      ok: true,
      json: () => Promise.resolve([
        { ror_id: '04p491231', name: 'Pennsylvania State University' },
        { ror_id: '021nxhr62', name: 'National Science Foundation' }
      ])
    })

    await connectController()

    const input = document.getElementById('work_version_funder')
    input.value = 'Penn'
    input.dispatchEvent(new Event('input'))

    jest.advanceTimersByTime(250)
    await Promise.resolve()
    await Promise.resolve()

    const firstOption = document.querySelectorAll('[role="option"]')[0]
    firstOption.dispatchEvent(new MouseEvent('mousedown', { bubbles: true, cancelable: true }))

    expect(input.value).toBe('')
    expect(document.getElementById('work_version_funder_results').classList.contains('d-none')).toBe(true)

    // Search again and select both duplicate and second funder
    input.value = 'Nat'
    input.dispatchEvent(new Event('input'))
    jest.advanceTimersByTime(250)
    await Promise.resolve()
    await Promise.resolve()

    document.querySelectorAll('[role="option"]')[0]
      .dispatchEvent(new MouseEvent('mousedown', { bubbles: true, cancelable: true }))

    input.value = 'Nat'
    input.dispatchEvent(new Event('input'))
    jest.advanceTimersByTime(250)
    await Promise.resolve()
    await Promise.resolve()

    document.querySelectorAll('[role="option"]')[1]
      .dispatchEvent(new MouseEvent('mousedown', { bubbles: true, cancelable: true }))

    const selectedItems = document.querySelectorAll('.funder-autocomplete__selected-item')
    expect(selectedItems).toHaveLength(2)

    const rorIdInputs = Array.from(document.querySelectorAll('input[name="work_version[funders][][ror_id]"]'))
    const nameInputs = Array.from(document.querySelectorAll('input[name="work_version[funders][][name]"]'))
    expect(rorIdInputs.map((el) => el.value)).toEqual(['04p491231', '021nxhr62'])
    expect(nameInputs.map((el) => el.value)).toEqual(['Pennsylvania State University', 'National Science Foundation'])
  })

  test('removes a selected funder when its remove button is clicked', async () => {
    globalThis.fetch.mockResolvedValue({
      ok: true,
      json: () => Promise.resolve([
        { ror_id: '04p491231', name: 'Pennsylvania State University' }
      ])
    })

    await connectController()

    const input = document.getElementById('work_version_funder')
    input.value = 'Penn'
    input.dispatchEvent(new Event('input'))

    jest.advanceTimersByTime(250)
    await Promise.resolve()
    await Promise.resolve()

    document.querySelector('[role="option"]')
      .dispatchEvent(new MouseEvent('mousedown', { bubbles: true, cancelable: true }))

    expect(document.querySelectorAll('.funder-autocomplete__selected-item')).toHaveLength(1)

    document.querySelector('.funder-autocomplete__remove').click()

    expect(document.querySelectorAll('.funder-autocomplete__selected-item')).toHaveLength(0)
    expect(document.activeElement).toBe(input)
    expect(document.getElementById('work_version_funder_status').textContent).toBe('Removed Pennsylvania State University')
  })

  test('updates aria-activedescendant during keyboard navigation and selects on Enter', async () => {
    globalThis.fetch.mockResolvedValue({
      ok: true,
      json: () => Promise.resolve([
        { ror_id: '04p491231', name: 'Pennsylvania State University' },
        { ror_id: '021nxhr62', name: 'National Science Foundation' }
      ])
    })

    await connectController()

    const input = document.getElementById('work_version_funder')
    input.value = 'Pen'
    input.dispatchEvent(new Event('input'))

    jest.advanceTimersByTime(250)
    await Promise.resolve()
    await Promise.resolve()

    input.dispatchEvent(new KeyboardEvent('keydown', { key: 'ArrowDown', bubbles: true, cancelable: true }))
    expect(input.getAttribute('aria-activedescendant')).toBe('work_version_funder_option_0')

    input.dispatchEvent(new KeyboardEvent('keydown', { key: 'Enter', bubbles: true, cancelable: true }))
    expect(input.getAttribute('aria-activedescendant')).toBeNull()
    expect(document.querySelectorAll('.funder-autocomplete__selected-item')).toHaveLength(1)
    expect(document.getElementById('work_version_funder_status').textContent).toBe('Added Pennsylvania State University')
  })

  test('shows error message gracefully when the search endpoint fails', async () => {
    globalThis.fetch.mockResolvedValue({
      ok: false,
      status: 503
    })

    await connectController()

    const input = document.getElementById('work_version_funder')
    input.value = 'Penn'
    input.dispatchEvent(new Event('input'))

    jest.advanceTimersByTime(250)
    await Promise.resolve()
    await Promise.resolve()

    const message = document.getElementById('work_version_funder_message')
    expect(message.classList.contains('d-none')).toBe(false)
    expect(message.textContent).toContain('Unable to search funders')
    expect(document.getElementById('work_version_funder_status').textContent).toContain('Unable to search funders')
  })

  test('shows empty message when no funders match', async () => {
    globalThis.fetch.mockResolvedValue({
      ok: true,
      json: () => Promise.resolve([])
    })

    await connectController()

    const input = document.getElementById('work_version_funder')
    input.value = 'zzz'
    input.dispatchEvent(new Event('input'))

    jest.advanceTimersByTime(250)
    await Promise.resolve()
    await Promise.resolve()

    const message = document.getElementById('work_version_funder_message')
    expect(message.classList.contains('d-none')).toBe(false)
    expect(message.textContent).toContain('No matching funders found')
    expect(document.getElementById('work_version_funder_status').textContent).toContain('No matching funders found')
  })
})
