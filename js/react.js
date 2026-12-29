// Generated from react.ts
import { createElement, useLayoutEffect, useRef } from 'react';
import { bind } from './dom.js';
export function IbanInput({ onState, ...props }) {
    const input = useRef(null);
    const notify = useRef(onState);
    useLayoutEffect(() => { notify.current = onState; }, [onState]);
    useLayoutEffect(() => bind(input.current, s => notify.current?.(s)), []);
    return createElement('input', { 'aria-label': 'IBAN', name: 'iban', ...props, type: 'text', ref: input });
}
