import {AfterViewInit, Component, ElementRef, EventEmitter, Input, OnDestroy, Output, inject} from '@angular/core'
import {bind} from './dom.js'
import {analyze} from './core.js'

@Component({
  selector: 'smart-iban-input',
  standalone: true,
  template: '<input aria-label="IBAN" [name]="name">'
})
export class IbanInput implements AfterViewInit, OnDestroy {
  private host = inject(ElementRef<HTMLElement>)
  private stop?: () => void
  @Input() name = 'iban'
  @Output() state = new EventEmitter<ReturnType<typeof analyze>>()

  ngAfterViewInit() {
    this.stop = bind(this.host.nativeElement.querySelector('input')!, (s: ReturnType<typeof analyze>) => this.state.emit(s))
  }
  ngOnDestroy() { this.stop?.() }
}
