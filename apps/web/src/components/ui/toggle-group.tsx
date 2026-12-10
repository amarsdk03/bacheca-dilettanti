"use client"

import type {ComponentProps} from "react"
import {ToggleGroup as SharedToggleGroup, ToggleGroupItem} from "@bacheca/ui/primitives/toggle-group"
import {useDisabledFieldset} from "@/components/ui/disabled-fieldset"

function ToggleGroup(props: ComponentProps<typeof SharedToggleGroup>) {
  const disabled = useDisabledFieldset(props.disabled)
  return <SharedToggleGroup {...props} disabled={disabled} />
}

export {ToggleGroup, ToggleGroupItem}
