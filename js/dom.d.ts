import type {IbanState} from './core.js'
export function bind(input: HTMLInputElement, onState?: (state: IbanState) => void): () => void
