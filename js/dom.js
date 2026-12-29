// Generated from dom.ts
import { analyze } from './core.js';
import { regroup, moveSelection } from './editor.js';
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
    const form = input.form;
    const attributes = ['inputmode', 'aria-invalid', 'autocapitalize', 'spellcheck', 'name']
        .map(name => [name, input.getAttribute(name)]);
    input.removeAttribute('name');
    input.autocapitalize = 'characters';
    input.spellcheck = false;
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
        input.inputMode = state.keyboard === 'numeric' ? 'numeric' : 'text';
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
        input.inputMode = state.keyboard === 'numeric' ? 'numeric' : 'text';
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
