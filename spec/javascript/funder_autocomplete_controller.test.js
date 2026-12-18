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
        <input type="hidden" id="work_version_funder_ror_id" data-target="funder-autocomplete.rorId">
        <input type="hidden" id="work_version_funder_name" data-target="funder-autocomplete.funderName">
        <ul id="work_version_funder_results" class="d-none" role="listbox" data-target="funder-autocomplete.results" data-action="mousedown->funder-autocomplete#select"></ul>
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

  test('sets hidden ROR ID and funder name when an option is selected', async () => {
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

    const option = document.querySelector('[role="option"]')
    option.dispatchEvent(new MouseEvent('mousedown', { bubbles: true, cancelable: true }))

    expect(input.value).toBe('Pennsylvania State University')
    expect(document.getElementById('work_version_funder_ror_id').value).toBe('04p491231')
    expect(document.getElementById('work_version_funder_name').value).toBe('Pennsylvania State University')
    expect(document.getElementById('work_version_funder_results').classList.contains('d-none')).toBe(true)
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

    const results = document.getElementById('work_version_funder_results')
    expect(results.classList.contains('d-none')).toBe(false)
    expect(results.textContent).toContain('Unable to search funders')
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

    const results = document.getElementById('work_version_funder_results')
    expect(results.classList.contains('d-none')).toBe(false)
    expect(results.textContent).toContain('No matching funders found')
  })

  test('clears hidden ROR ID when the input is modified after selection', async () => {
    await connectController()

    const input = document.getElementById('work_version_funder')
    const rorId = document.getElementById('work_version_funder_ror_id')
    const funderName = document.getElementById('work_version_funder_name')

    rorId.value = '04p491231'
    funderName.value = 'Pennsylvania State University'

    input.value = ''
    input.dispatchEvent(new Event('input'))

    expect(rorId.value).toBe('')
    expect(funderName.value).toBe('')
  })
})
