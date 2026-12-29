import {createElement as h, useRef, useState} from 'react'
import {View, Text, TextInput} from 'react-native'
import {analyze} from './core.js'
import {nativeEdit,moveSelection} from './editor.js'

import type {TextInputProps} from 'react-native'
import type {IbanState} from './core.js'
type IbanProps = Omit<TextInputProps, 'value' | 'selection' | 'onChangeText'> & {onState?: (state: IbanState) => void}
export function IbanInput({onState, defaultValue='', onSelectionChange, ...props}: IbanProps) {
  const [field,setField] = useState<{state: IbanState, selection?: {start:number,end:number}}>(() => ({state:analyze(defaultValue)}))
  const {state,selection} = field
  const cursor = useRef({start:state.formatted.length,end:state.formatted.length})
  function change(text: string) {
    const before = cursor.current
    const result = nativeEdit(state,text,before)
    cursor.current = result.selection
    setField(result)
    if (result.state !== state) onState?.(result.state)
  }
  return h(View,null,
    h(TextInput,{accessibilityLabel:'IBAN', ...props, value:state.formatted, selection, autoComplete:'off', autoCorrect:false, spellCheck:false,
      autoCapitalize:'characters', inputMode:state.keyboard === 'numeric' ? 'numeric' : 'text',
      onSelectionChange:event => {
        const range = event.nativeEvent.selection
        cursor.current = range
        const next = moveSelection(state,range.start)
        if (state.keyboard !== next.keyboard || state.allowed !== next.allowed) {
          setField({state:next, selection:range})
          onState?.(next)
        }
        onSelectionChange?.(event)
      },
      onChangeText:change}),
    h(Text,{accessibilityLiveRegion:'polite'},state.value.length === 1 ? state.countries.join(' · ')
      : state.status === 'checksum' ? 'Prüfsumme falsch' : ''))
}
