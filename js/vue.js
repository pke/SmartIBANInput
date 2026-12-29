import {h, onMounted, onBeforeUnmount, ref} from 'vue'
import {bind} from './dom.js'

export const IbanInput = {
  emits:['state'],
  setup(_, {emit}) {
    const input = ref(null)
    let stop
    onMounted(() => { stop = bind(input.value, s => emit('state',s)) })
    onBeforeUnmount(() => stop?.())
    return () => h('input',{ref:input,name:'iban','aria-label':'IBAN'})
  }
}
