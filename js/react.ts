import {createElement, useLayoutEffect, useRef} from 'react'
import {bind} from './dom.js'

import type {InputHTMLAttributes} from 'react'
import type {IbanState} from './core.js'
type IbanProps = Omit<InputHTMLAttributes<HTMLInputElement>, 'value'> & {onState?: (state: IbanState) => void}
export function IbanInput({onState, ...props}: IbanProps) {
  const input = useRef<HTMLInputElement>(null)
  const notify = useRef(onState)
  useLayoutEffect(() => { notify.current = onState },[onState])
  useLayoutEffect(() => bind(input.current!, s => notify.current?.(s)),[])
  return createElement('input',{'aria-label':'IBAN', name:'iban', ...props, type:'text', ref:input})
}
