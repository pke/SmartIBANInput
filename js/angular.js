// Generated from angular.ts
var __decorate = (this && this.__decorate) || function (decorators, target, key, desc) {
    var c = arguments.length, r = c < 3 ? target : desc === null ? desc = Object.getOwnPropertyDescriptor(target, key) : desc, d;
    if (typeof Reflect === "object" && typeof Reflect.decorate === "function") r = Reflect.decorate(decorators, target, key, desc);
    else for (var i = decorators.length - 1; i >= 0; i--) if (d = decorators[i]) r = (c < 3 ? d(r) : c > 3 ? d(target, key, r) : d(target, key)) || r;
    return c > 3 && r && Object.defineProperty(target, key, r), r;
};
import { Component, ElementRef, EventEmitter, Input, Output, inject } from '@angular/core';
import { bind } from './dom.js';
let IbanInput = class IbanInput {
    host = inject((ElementRef));
    stop;
    name = 'iban';
    state = new EventEmitter();
    ngAfterViewInit() {
        this.stop = bind(this.host.nativeElement.querySelector('input'), (s) => this.state.emit(s));
    }
    ngOnDestroy() { this.stop?.(); }
};
__decorate([
    Input()
], IbanInput.prototype, "name", void 0);
__decorate([
    Output()
], IbanInput.prototype, "state", void 0);
IbanInput = __decorate([
    Component({
        selector: 'smart-iban-input',
        standalone: true,
        template: '<input aria-label="IBAN" [name]="name">'
    })
], IbanInput);
export { IbanInput };
