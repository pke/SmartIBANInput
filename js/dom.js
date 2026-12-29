// Generated from dom.ts
import { analyze } from './core.js';
import { regroup, moveSelection } from './editor.js';
function createDigitRow(input) {
    const doc = input.ownerDocument;
    const row = doc.createElement('div');
    row.setAttribute('data-iban-row', '');
    row.setAttribute('role', 'group');
    row.setAttribute('aria-label', 'Ziffern');
    for (const digit of '1234567890') {
        const button = doc.createElement('button');
        button.type = 'button';
        button.textContent = digit;
        button.onpointerdown = event => event.preventDefault();
        button.onclick = () => {
            if (row.hidden || input.matches(':disabled') || input.readOnly)
                return;
            input.focus({ preventScroll: true });
            const Input = doc.defaultView.InputEvent;
            const data = { inputType: 'insertText', data: digit, bubbles: true };
            if (!input.dispatchEvent(new Input('beforeinput', { ...data, cancelable: true })))
                return;
            input.setRangeText(digit, input.selectionStart, input.selectionEnd, 'end');
            input.dispatchEvent(new Input('input', data));
        };
        row.append(button);
    }
    return row;
}
export function bind(input, onState = () => { }) {
    const hint = input.ownerDocument.createElement('span');
    hint.setAttribute('role', 'status');
    // Only the compact value participates in submission.
    const compact = input.ownerDocument.createElement('input');
    compact.type = 'hidden';
    compact.name = input.name;
    if (input.hasAttribute('form'))
        compact.setAttribute('form', input.getAttribute('form'));
    input.after(hint, compact);
    const row = input.closest('[data-iban-digits]') ? createDigitRow(input) : null;
    if (row)
        compact.after(row);
    const form = input.form;
    const defaults = { autocomplete: 'off', autocorrect: 'off', autocapitalize: 'characters', spellcheck: 'false' };
    const attributes = [...Object.keys(defaults), 'inputmode', 'aria-invalid', 'name', 'data-iban-status', 'data-iban-keyboard']
        .map(name => [name, input.getAttribute(name)]);
    input.removeAttribute('name');
    for (const [key, value] of Object.entries(defaults))
        input.setAttribute(key, value);
    function applyKeyboard(state) {
        input.inputMode = state.keyboard === 'numeric' ? 'numeric' : 'text';
        input.dataset.ibanKeyboard = state.keyboard ?? 'none';
        if (row)
            row.hidden = state.keyboard !== 'alphanumeric';
    }
    let previous = analyze(''), active = true;
    let before;
    const selection = () => ({ start: input.selectionStart ?? input.value.length,
        end: input.selectionEnd ?? input.value.length });
    function update(type) {
        const { state, selection: next } = regroup(previous, input.value, selection(), before, type);
        before = undefined;
        if (input.value !== state.formatted) {
            input.value = state.formatted;
            if (input.selectionStart != null)
                input.setSelectionRange(next.start, next.end);
        }
        previous = state;
        compact.value = state.value;
        compact.disabled = input.disabled;
        applyKeyboard(state);
        input.dataset.ibanStatus = state.status;
        const error = state.status === 'checksum';
        input.setCustomValidity(state.valid ? '' : error ? 'Die Prüfsumme stimmt nicht.' : 'Bitte die IBAN vervollständigen.');
        input.setAttribute('aria-invalid', String(error));
        hint.textContent = state.value.length === 1 ? state.countries.join(' · ')
            : error ? input.validationMessage : '';
        onState(state);
    }
    const move = () => {
        if (input.value !== previous.formatted)
            return;
        const state = moveSelection(previous, selection().start);
        if (state.allowed === previous.allowed && state.keyboard === previous.keyboard)
            return;
        previous = state;
        applyKeyboard(state);
        onState(state);
    };
    const movement = ['selectionchange', 'select', 'click', 'keyup', 'focus'];
    for (const event of movement)
        input.addEventListener(event, move);
    const remember = () => { before = selection(); };
    const change = (event) => update(event.inputType);
    const reset = () => queueMicrotask(() => {
        if (active) {
            previous = analyze('');
            before = undefined;
            update();
        }
    });
    input.addEventListener('beforeinput', remember, true);
    input.addEventListener('input', change, true);
    form?.addEventListener('reset', reset);
    update();
    return () => {
        active = false;
        for (const event of movement)
            input.removeEventListener(event, move);
        input.removeEventListener('beforeinput', remember, true);
        input.removeEventListener('input', change, true);
        form?.removeEventListener('reset', reset);
        hint.remove();
        compact.remove();
        row?.remove();
        input.value = previous.value;
        input.setCustomValidity('');
        for (const [name, value] of attributes) {
            if (value == null)
                input.removeAttribute(name);
            else
                input.setAttribute(name, value);
        }
    };
}
